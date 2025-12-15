//
//  PackageRebuilder.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import "PackageRebuilder.h"
#import "ToolResolver.h"
#import "src/Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation PackageRebuilder

+ (NSString *)buildDebFromDirectory:(NSString *)directory 
                         outputPath:(NSString *)outputPath 
                              error:(NSError **)error {
    // Parse DEBIAN/control to extract package info
    NSString *controlPath = [directory stringByAppendingPathComponent:@"DEBIAN/control"];
    NSString *controlContent = [NSString stringWithContentsOfFile:controlPath 
                                                         encoding:NSUTF8StringEncoding 
                                                            error:error];
    if (!controlContent) {
        if (error && !*error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorRebuild
                                     userInfo:@{NSLocalizedDescriptionKey: @"Failed to read DEBIAN/control file"}];
        }
        return nil;
    }
    
    // Extract Package, Version, Architecture
    NSString *packageName = nil;
    NSString *version = nil;
    NSString *architecture = nil;
    
    NSArray *lines = [controlContent componentsSeparatedByString:@"\n"];
    for (NSString *line in lines) {
        if ([line hasPrefix:@"Package:"]) {
            packageName = [[line substringFromIndex:8] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        } else if ([line hasPrefix:@"Version:"]) {
            version = [[line substringFromIndex:8] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        } else if ([line hasPrefix:@"Architecture:"]) {
            architecture = [[line substringFromIndex:13] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        }
    }
    
    if (!packageName || !version || !architecture) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorRebuild
                                     userInfo:@{NSLocalizedDescriptionKey: @"Missing Package, Version, or Architecture in control file"}];
        }
        return nil;
    }
    
    // Construct output filename
    NSString *outputFilename = [NSString stringWithFormat:@"%@_%@_%@.deb", packageName, version, architecture];
    NSString *finalOutputPath = [outputPath stringByAppendingPathComponent:outputFilename];
    
    // Get dpkg-deb path
    NSString *dpkgDebPath = [ToolResolver findTool:@"dpkg-deb"];
    if (!dpkgDebPath) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorRebuild
                                     userInfo:@{NSLocalizedDescriptionKey: @"dpkg-deb tool not found"}];
        }
        return nil;
    }
    
    NSFileManager *fm = [NSFileManager defaultManager];
    
    // IMPORTANT: Build .deb in temporary directory first to avoid permission issues
    // Then move to final destination
    NSString *tempDir = [directory stringByDeletingLastPathComponent];
    NSString *tempDebPath = [tempDir stringByAppendingPathComponent:outputFilename];
    
    // Remove temp deb if it already exists
    if ([fm fileExistsAtPath:tempDebPath]) {
        [fm removeItemAtPath:tempDebPath error:nil];
    }
    
    // Build .deb package with SAME compression as original
    // This preserves file size and maintains compatibility
    LogProgress("Building .deb package...");
    LogDetail("Output: %@", outputFilename);
    
    NSString *output = nil;
    NSString *errorOutput = nil;
    
    // Use default dpkg-deb behavior (no compression flags)
    // This will use the system default which is usually compatible
    // and produces similar file sizes to the original
    int exitCode = [TaskHelper executeCommand:dpkgDebPath 
                                    arguments:@[@"-b", directory, tempDebPath] 
                                       output:&output 
                                        error:&errorOutput];
    
    if (exitCode != 0) {
        if (error) {
            NSString *errorMessage = [NSString stringWithFormat:
                @"Failed to build .deb package (exit code %d)\n%@", 
                exitCode, 
                errorOutput ?: @""];
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorRebuild
                                     userInfo:@{NSLocalizedDescriptionKey: errorMessage}];
        }
        return nil;
    }
    
    LogPerf("Package built successfully");
    
    // Verify temp output file exists
    if (![fm fileExistsAtPath:tempDebPath]) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorRebuild
                                     userInfo:@{NSLocalizedDescriptionKey: @"Output .deb file was not created"}];
        }
        return nil;
    }
    
    // Remove existing file at final destination if it exists
    if ([fm fileExistsAtPath:finalOutputPath]) {
        NSError *removeError = nil;
        if (![fm removeItemAtPath:finalOutputPath error:&removeError]) {
            LogWarning("Could not remove existing file at %@: %@", finalOutputPath, removeError.localizedDescription);
        }
    }
    
    // Move .deb from temp to final destination
    NSError *moveError = nil;
    if (![fm moveItemAtPath:tempDebPath toPath:finalOutputPath error:&moveError]) {
        // If move fails, try copy instead
        if (![fm copyItemAtPath:tempDebPath toPath:finalOutputPath error:&moveError]) {
            if (error) {
                NSString *errorMessage = [NSString stringWithFormat:
                    @"Failed to move .deb to destination: %@", 
                    moveError.localizedDescription];
                *error = [NSError errorWithDomain:kConverterErrorDomain
                                             code:ConverterErrorRebuild
                                         userInfo:@{NSLocalizedDescriptionKey: errorMessage}];
            }
            // Clean up temp file
            [fm removeItemAtPath:tempDebPath error:nil];
            return nil;
        }
        // Copy succeeded, remove temp file
        [fm removeItemAtPath:tempDebPath error:nil];
    }
    
    // Verify final output file exists
    if (![fm fileExistsAtPath:finalOutputPath]) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorRebuild
                                     userInfo:@{NSLocalizedDescriptionKey: @"Final output .deb file was not created"}];
        }
        return nil;
    }
    
    return finalOutputPath;
}

+ (void)rebuildTrustcache {
    // Check if jbctl exists and is executable
    NSString *jbctlPath = @"/var/jb/basebin/jbctl";
    
    if (![[NSFileManager defaultManager] fileExistsAtPath:jbctlPath]) {
        // jbctl not found, skip silently (not all jailbreaks have it)
        return;
    }
    
    // Check if executable
    if (access(jbctlPath.UTF8String, X_OK) != 0) {
        NSLog(@"Warning: jbctl found but not executable, skipping trustcache rebuild");
        return;
    }
    
    // Execute jbctl rebuild_trustcache
    int exitCode = [TaskHelper executeCommand:jbctlPath 
                                    arguments:@[@"rebuild_trustcache"] 
                                       output:NULL 
                                        error:NULL];
    
    if (exitCode == 0) {
        LogSuccess("Trustcache rebuilt successfully");
    } else {
        NSLog(@"Warning: jbctl rebuild_trustcache failed with exit code %d, but conversion succeeded", exitCode);
    }
}

+ (void)cleanupDirectories:(NSArray<NSString *> *)directories {
    NSFileManager *fm = [NSFileManager defaultManager];
    
    for (NSString *directory in directories) {
        if ([fm fileExistsAtPath:directory]) {
            NSError *error = nil;
            if (![fm removeItemAtPath:directory error:&error]) {
                NSLog(@"Warning: Failed to cleanup directory %@: %@", directory, error.localizedDescription);
            }
        }
    }
}

@end
