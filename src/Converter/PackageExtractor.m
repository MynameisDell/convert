//
//  PackageExtractor.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "PackageExtractor.h"
#import "src/Converter/ToolResolver.h"
#import "src/Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation PackageExtractor

// Helper: Check available disk space
+ (unsigned long long)availableDiskSpaceAtPath:(NSString *)path {
    NSError *error = nil;
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfFileSystemForPath:path error:&error];
    if (error) {
        return 0;
    }
    return [attributes[NSFileSystemFreeSize] unsignedLongLongValue];
}

// Helper: Get file size
+ (unsigned long long)fileSizeAtPath:(NSString *)path {
    NSError *error = nil;
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:&error];
    if (error) {
        return 0;
    }
    return [attributes[NSFileSize] unsignedLongLongValue];
}

// Helper: Extract using ar and tar (for non-root environment)
+ (BOOL)extractDebManually:(NSString *)debPath 
               toDirectory:(NSString *)tempDir 
                     error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    
    // Create a temporary directory for ar extraction
    NSString *arTempDir = [tempDir stringByAppendingPathComponent:@"_ar_temp"];
    if (![fm createDirectoryAtPath:arTempDir withIntermediateDirectories:YES attributes:nil error:error]) {
        return NO;
    }
    
    // Find ar command
    NSString *arPath = [ToolResolver findTool:@"ar"];
    if (!arPath) {
        // Try system paths
        arPath = @"/usr/bin/ar";
        if (![fm fileExistsAtPath:arPath]) {
            if (error) {
                *error = [NSError errorWithDomain:kConverterErrorDomain
                                             code:ConverterErrorValidation
                                         userInfo:@{NSLocalizedDescriptionKey: @"ar tool not found"}];
            }
            return NO;
        }
    }
    
    // Find tar command
    NSString *tarPath = [ToolResolver findTool:@"tar"];
    if (!tarPath) {
        tarPath = @"/usr/bin/tar";
        if (![fm fileExistsAtPath:tarPath]) {
            if (error) {
                *error = [NSError errorWithDomain:kConverterErrorDomain
                                             code:ConverterErrorValidation
                                         userInfo:@{NSLocalizedDescriptionKey: @"tar tool not found"}];
            }
            return NO;
        }
    }
    
    NSLog(@"Using manual extraction (ar + tar) for non-root environment");
    
    // Copy .deb to ar temp directory (ar extracts in current directory)
    NSString *tempDebPath = [arTempDir stringByAppendingPathComponent:@"package.deb"];
    if (![fm copyItemAtPath:debPath toPath:tempDebPath error:error]) {
        return NO;
    }
    
    // Step 1: Extract .deb with ar (change to arTempDir first)
    NSString *output = nil;
    NSString *errorOutput = nil;
    
    // Save current directory
    NSString *originalDir = [fm currentDirectoryPath];
    
    // Change to ar temp directory
    [fm changeCurrentDirectoryPath:arTempDir];
    
    // Extract with ar
    int exitCode = [TaskHelper executeCommand:arPath 
                                    arguments:@[@"x", @"package.deb"] 
                                       output:&output 
                                        error:&errorOutput];
    
    // Restore original directory
    [fm changeCurrentDirectoryPath:originalDir];
    
    if (exitCode != 0) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorExtraction
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"ar extraction failed: %@", errorOutput]}];
        }
        return NO;
    }
    
    // Step 2: Find and extract data.tar.*
    NSArray *arContents = [fm contentsOfDirectoryAtPath:arTempDir error:error];
    if (!arContents) {
        return NO;
    }
    
    NSString *dataTar = nil;
    for (NSString *file in arContents) {
        if ([file hasPrefix:@"data.tar"]) {
            dataTar = [arTempDir stringByAppendingPathComponent:file];
            break;
        }
    }
    
    if (!dataTar) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorExtraction
                                     userInfo:@{NSLocalizedDescriptionKey: @"data.tar not found in .deb"}];
        }
        return NO;
    }
    
    // Extract data.tar to tempDir
    exitCode = [TaskHelper executeCommand:tarPath 
                                arguments:@[@"-xf", dataTar, @"-C", tempDir] 
                                   output:&output 
                                    error:&errorOutput];
    
    if (exitCode != 0) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorExtraction
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"data.tar extraction failed: %@", errorOutput]}];
        }
        return NO;
    }
    
    // Step 3: Find and extract control.tar.*
    NSString *controlTar = nil;
    for (NSString *file in arContents) {
        if ([file hasPrefix:@"control.tar"]) {
            controlTar = [arTempDir stringByAppendingPathComponent:file];
            break;
        }
    }
    
    if (!controlTar) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorExtraction
                                     userInfo:@{NSLocalizedDescriptionKey: @"control.tar not found in .deb"}];
        }
        return NO;
    }
    
    // Create DEBIAN directory
    NSString *debianDir = [tempDir stringByAppendingPathComponent:@"DEBIAN"];
    if (![fm createDirectoryAtPath:debianDir withIntermediateDirectories:YES attributes:nil error:error]) {
        return NO;
    }
    
    // Extract control.tar to DEBIAN directory
    exitCode = [TaskHelper executeCommand:tarPath 
                                arguments:@[@"-xf", controlTar, @"-C", debianDir] 
                                   output:&output 
                                    error:&errorOutput];
    
    if (exitCode != 0) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorExtraction
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"control.tar extraction failed: %@", errorOutput]}];
        }
        return NO;
    }
    
    // Cleanup ar temp directory
    [fm removeItemAtPath:arTempDir error:nil];
    
    return YES;
}

+ (BOOL)extractDebAtPath:(NSString *)debPath 
             toDirectory:(NSString *)tempDir 
                   error:(NSError **)error {
    // Check file size
    unsigned long long debSize = [self fileSizeAtPath:debPath];
    LogDetail("Package size: %.2f MB", debSize / 1024.0 / 1024.0);
    
    // Check available disk space (need at least 3x the deb size for extraction + conversion)
    unsigned long long availableSpace = [self availableDiskSpaceAtPath:tempDir];
    unsigned long long requiredSpace = debSize * 3;
    
    LogDetail("Available space: %.2f MB, Required: %.2f MB", 
              availableSpace / 1024.0 / 1024.0,
              requiredSpace / 1024.0 / 1024.0);
    
    if (availableSpace < requiredSpace) {
        if (error) {
            NSString *errorMessage = [NSString stringWithFormat:
                @"Insufficient disk space. Required: %.2f MB, Available: %.2f MB",
                requiredSpace / 1024.0 / 1024.0,
                availableSpace / 1024.0 / 1024.0];
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorFileSystem
                                     userInfo:@{NSLocalizedDescriptionKey: errorMessage}];
        }
        return NO;
    }
    
    NSFileManager *fm = [NSFileManager defaultManager];
    
    // Ensure temp directory exists
    if (![fm createDirectoryAtPath:tempDir 
       withIntermediateDirectories:YES 
                        attributes:nil 
                             error:error]) {
        return NO;
    }
    
    LogProgress("Extracting package (this may take a while for large packages)...");
    
    // Detect if running in root environment
    BOOL isRoot = (geteuid() == 0);
    LogDebug("Running in %@ mode", isRoot ? @"root" : @"non-root");
    
    // Try dpkg-deb first (works well in root environment)
    if (isRoot) {
        NSString *dpkgDebPath = [ToolResolver findTool:@"dpkg-deb"];
        if (dpkgDebPath) {
            LogDebug("Using dpkg-deb for extraction: %@", dpkgDebPath);
            
            // Set umask to allow full permissions for extracted files
            mode_t oldMask = umask(0);
            
            // Extract data files (dpkg-deb -x)
            LogProgress("Extracting data files...");
            NSString *output = nil;
            NSString *errorOutput = nil;
            int exitCode = [TaskHelper executeCommand:dpkgDebPath 
                                            arguments:@[@"-x", debPath, tempDir] 
                                               output:&output 
                                                error:&errorOutput];
            
            if (exitCode == 0) {
                LogProgress("Extracting control files...");
                // Extract control files (dpkg-deb -e)
                NSString *debianDir = [tempDir stringByAppendingPathComponent:@"DEBIAN"];
                exitCode = [TaskHelper executeCommand:dpkgDebPath 
                                            arguments:@[@"-e", debPath, debianDir] 
                                               output:&output 
                                                error:&errorOutput];
                
                umask(oldMask);
                
                if (exitCode == 0) {
                    LogPerf("Extraction completed successfully (dpkg-deb)");
                    return YES;
                }
            }
            
            umask(oldMask);
            LogWarning("dpkg-deb extraction failed, trying manual extraction...");
        }
    }
    
    // Fallback to manual extraction (ar + tar) for non-root or if dpkg-deb failed
    BOOL success = [self extractDebManually:debPath toDirectory:tempDir error:error];
    
    if (!success) {
        return NO;
    }
    
    // Verify extraction succeeded
    NSString *debianDir = [tempDir stringByAppendingPathComponent:@"DEBIAN"];
    NSString *controlFile = [debianDir stringByAppendingPathComponent:@"control"];
    if (![fm fileExistsAtPath:controlFile]) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorExtraction
                                     userInfo:@{NSLocalizedDescriptionKey: @"Extraction failed: control file not found"}];
        }
        return NO;
    }
    
    NSLog(@"Extraction completed successfully");
    return YES;
}

+ (ConversionType)detectPackageType:(NSString *)extractedPath {
    NSFileManager *fm = [NSFileManager defaultManager];
    BOOL isDir = NO;
    
    // Check for Rootless: /var/jb/* directory structure
    NSString *rootlessPath = [extractedPath stringByAppendingPathComponent:@"var/jb"];
    if ([fm fileExistsAtPath:rootlessPath isDirectory:&isDir] && isDir) {
        // Check if it has typical jailbreak directories
        NSArray *jbDirs = @[@"usr", @"Library", @"bin", @"etc"];
        for (NSString *dir in jbDirs) {
            NSString *checkPath = [rootlessPath stringByAppendingPathComponent:dir];
            if ([fm fileExistsAtPath:checkPath isDirectory:&isDir] && isDir) {
                return ConversionTypeRootless;
            }
        }
    }
    
    // Check architecture in control file for Rootfull vs Roothide
    NSString *controlPath = [extractedPath stringByAppendingPathComponent:@"DEBIAN/control"];
    if ([fm fileExistsAtPath:controlPath]) {
        NSString *controlContent = [NSString stringWithContentsOfFile:controlPath 
                                                             encoding:NSUTF8StringEncoding 
                                                                error:nil];
        if (controlContent) {
            NSArray *lines = [controlContent componentsSeparatedByString:@"\n"];
            for (NSString *line in lines) {
                if ([line hasPrefix:@"Architecture:"]) {
                    NSString *arch = [[line substringFromIndex:13] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                    if ([arch isEqualToString:@"iphoneos-arm64e"]) {
                        return ConversionTypeRoothide;
                    } else if ([arch isEqualToString:@"iphoneos-arm"]) {
                        return ConversionTypeRootfull;
                    }
                    break;
                }
            }
        }
    }
    
    // Check for typical jailbreak directories at root level
    NSArray *jbIndicators = @[@"usr", @"Library", @"bin", @"etc"];
    for (NSString *indicator in jbIndicators) {
        NSString *path = [extractedPath stringByAppendingPathComponent:indicator];
        if ([fm fileExistsAtPath:path isDirectory:&isDir] && isDir) {
            // Has jailbreak dirs at root - default to rootfull
            return ConversionTypeRootfull;
        }
    }
    
    // Default to rootfull if can't determine
    return ConversionTypeRootfull;
}

@end

// ============================================================================
// MARK: - PackageRestructurer Implementation
// ============================================================================
