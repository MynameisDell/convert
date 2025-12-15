//
//  BinaryPatcher.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import "BinaryPatcher.h"
#import "ToolResolver.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation BinaryPatcher

// Helper: Check if file is Mach-O binary
+ (BOOL)isMachOBinary:(NSString *)filePath {
    NSString *fileToolPath = [ToolResolver findTool:@"file"];
    if (!fileToolPath) {
        return NO;
    }
    
    NSString *output = [TaskHelper executeCommand:fileToolPath 
                                        arguments:@[@"-ib", filePath] 
                                            error:nil];
    
    return [output rangeOfString:@"x-mach-binary"].location != NSNotFound;
}

// Helper: Execute tool and return output
+ (NSString *)executeTask:(NSString *)toolPath 
                arguments:(NSArray<NSString *> *)arguments 
                    error:(NSError **)error {
    return [TaskHelper executeCommand:toolPath arguments:arguments error:error];
}

// Helper: Execute tool silently (ignore errors)
+ (BOOL)executeTaskSilently:(NSString *)toolPath arguments:(NSArray<NSString *> *)arguments {
    return [TaskHelper executeCommandSilently:toolPath arguments:arguments];
}

+ (BOOL)patchMachOBinary:(NSString *)filePath 
              sourceType:(ConversionType)sourceType
              targetType:(ConversionType)targetType
                   error:(NSError **)error {
    // Verify it's a Mach-O binary
    if (![self isMachOBinary:filePath]) {
        return YES; // Not a Mach-O, skip silently
    }
    
    NSString *otoolPath = [ToolResolver findTool:@"otool"];
    NSString *installNameToolPath = [ToolResolver findTool:@"install_name_tool"];
    
    if (!otoolPath || !installNameToolPath) {
        // Tools not available, skip with warning
        NSLog(@"Warning: otool or install_name_tool not found, skipping Mach-O patching for %@", filePath.lastPathComponent);
        return YES;
    }
    
    // Step 1: Extract and modify install name
    NSString *installNameOutput = [self executeTask:otoolPath 
                                          arguments:@[@"-D", filePath] 
                                              error:error];
    if (installNameOutput) {
        NSArray *lines = [installNameOutput componentsSeparatedByString:@"\n"];
        for (NSString *line in lines) {
            NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            // Skip lines ending with ":" or starting with "Archive"
            if ([trimmed hasSuffix:@":"] || [trimmed hasPrefix:@"Archive"]) {
                continue;
            }
            if (trimmed.length > 0 && [trimmed hasPrefix:@"/"]) {
                // Found install name, change to @rpath/basename
                NSString *basename = [trimmed lastPathComponent];
                NSString *newInstallName = [NSString stringWithFormat:@"@rpath/%@", basename];
                [self executeTaskSilently:installNameToolPath 
                                arguments:@[@"-id", newInstallName, filePath]];
                break;
            }
        }
    }
    
    // Step 2: Extract linked libraries and modify them
    NSString *linkedLibsOutput = [self executeTask:otoolPath 
                                         arguments:@[@"-L", filePath] 
                                             error:error];
    if (linkedLibsOutput) {
        NSArray *lines = [linkedLibsOutput componentsSeparatedByString:@"\n"];
        for (NSString *line in lines) {
            NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            // Skip header line
            if ([trimmed hasSuffix:@":"]) {
                continue;
            }
            
            // Extract library path (before first space or tab)
            NSArray *components = [trimmed componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (components.count > 0) {
                NSString *libPath = components[0];
                
                // Check for CydiaSubstrate
                if ([libPath containsString:@"CydiaSubstrate"]) {
                    [self executeTaskSilently:installNameToolPath 
                                    arguments:@[@"-change", 
                                               libPath, 
                                               @"@rpath/libsubstrate.dylib", 
                                               filePath]];
                }
                // Check for system libraries in /Library
                else if ([libPath hasPrefix:@"/System"] && 
                         [libPath containsString:@"/Library/"] && 
                         [libPath hasSuffix:@".dylib"]) {
                    NSString *basename = [libPath lastPathComponent];
                    NSString *newPath = [NSString stringWithFormat:@"@rpath/%@", basename];
                    [self executeTaskSilently:installNameToolPath 
                                    arguments:@[@"-change", libPath, newPath, filePath]];
                }
            }
        }
    }
    
    // Step 3: Handle target-specific patching
    if (targetType == ConversionTypeRoothide) {
        // Roothide: Implement exact logic from roothidepatch.sh
        
        // Change library paths from /usr/lib/ and /Library/Frameworks/ to @rpath/
        NSString *libsOutput = [self executeTask:otoolPath 
                                       arguments:@[@"-L", filePath] 
                                           error:error];
        if (libsOutput) {
            NSArray *lines = [libsOutput componentsSeparatedByString:@"\n"];
            for (NSString *line in lines) {
                NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                if ([trimmed hasSuffix:@":"]) continue;
                
                NSArray *components = [trimmed componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                if (components.count > 0) {
                    NSString *libPath = components[0];
                    
                    // Change /usr/lib/* to @rpath/*
                    if ([libPath hasPrefix:@"/usr/lib/"]) {
                        NSString *basename = [libPath lastPathComponent];
                        NSString *newLibPath = [NSString stringWithFormat:@"@rpath/%@", basename];
                        [self executeTaskSilently:installNameToolPath 
                                        arguments:@[@"-change", libPath, newLibPath, filePath]];
                    }
                    // Change /Library/Frameworks/* to @rpath/*
                    else if ([libPath hasPrefix:@"/Library/Frameworks/"]) {
                        NSString *basename = [libPath lastPathComponent];
                        NSString *newLibPath = [NSString stringWithFormat:@"@rpath/%@", basename];
                        [self executeTaskSilently:installNameToolPath 
                                        arguments:@[@"-change", libPath, newLibPath, filePath]];
                    }
                }
            }
        }
        
        // Change rpaths from /var/jb/ to @loader_path/.jbroot/
        NSString *rpathOutput = [self executeTask:otoolPath 
                                        arguments:@[@"-l", filePath] 
                                            error:error];
        if (rpathOutput) {
            NSArray *lines = [rpathOutput componentsSeparatedByString:@"\n"];
            BOOL inRpathSection = NO;
            for (NSString *line in lines) {
                NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                if ([trimmed hasPrefix:@"cmd LC_RPATH"]) {
                    inRpathSection = YES;
                } else if (inRpathSection && [trimmed hasPrefix:@"path "]) {
                    NSRange pathRange = [trimmed rangeOfString:@"path "];
                    if (pathRange.location != NSNotFound) {
                        NSString *rpath = [trimmed substringFromIndex:pathRange.location + pathRange.length];
                        NSRange offsetRange = [rpath rangeOfString:@" (offset"];
                        if (offsetRange.location != NSNotFound) {
                            rpath = [rpath substringToIndex:offsetRange.location];
                        }
                        rpath = [rpath stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                        
                        if ([rpath hasPrefix:@"/var/jb/"]) {
                            NSString *newRpath = [rpath stringByReplacingOccurrencesOfString:@"/var/jb/" 
                                                                                   withString:@"@loader_path/.jbroot/"];
                            [self executeTaskSilently:installNameToolPath 
                                            arguments:@[@"-rpath", rpath, newRpath, filePath]];
                        }
                    }
                    inRpathSection = NO;
                }
            }
        }
        
        // Add roothide-specific rpaths in exact order from roothidepatch.sh
        [self executeTaskSilently:installNameToolPath 
                        arguments:@[@"-add_rpath", @"/usr/lib", filePath]];
        [self executeTaskSilently:installNameToolPath 
                        arguments:@[@"-add_rpath", @"@loader_path/.jbroot/usr/lib", filePath]];
        [self executeTaskSilently:installNameToolPath 
                        arguments:@[@"-add_rpath", @"/Library/Frameworks", filePath]];
        [self executeTaskSilently:installNameToolPath 
                        arguments:@[@"-add_rpath", @"@loader_path/.jbroot/Library/Frameworks", filePath]];
        
    } else if (targetType == ConversionTypeRootless) {
        // Rootless: Add /var/jb/ rpaths
        [self executeTaskSilently:installNameToolPath 
                        arguments:@[@"-add_rpath", @"/var/jb/Library/Frameworks", filePath]];
        [self executeTaskSilently:installNameToolPath 
                        arguments:@[@"-add_rpath", @"/var/jb/usr/lib", filePath]];
    }
    // Rootfull doesn't need special rpath handling
    
    // Step 4: Binary string patching (hardcoded paths) - skip for roothide
    if (targetType != ConversionTypeRoothide) {
        [self patchBinaryStrings:filePath sourceType:sourceType targetType:targetType error:error];
    }
    
    // Step 5: Re-sign with ldid
    [self resignBinaryWithLdid:filePath];
    
    return YES;
}

// Helper: Re-sign binary with ldid
+ (BOOL)resignBinaryWithLdid:(NSString *)filePath {
    NSString *ldidPath = [ToolResolver findTool:@"ldid"];
    if (!ldidPath) {
        // ldid not available, log warning but continue
        NSLog(@"Warning: ldid not found, skipping code signing for %@", filePath.lastPathComponent);
        return YES;
    }
    
    // Execute ldid -S (ad-hoc signing)
    BOOL success = [self executeTaskSilently:ldidPath arguments:@[@"-S", filePath]];
    
    if (!success) {
        // Log warning but don't fail - this is non-critical
        NSLog(@"Warning: ldid signing failed for %@, continuing anyway", filePath.lastPathComponent);
    }
    
    return YES;
}

// Helper: Patch binary strings in Mach-O file
+ (BOOL)patchBinaryStrings:(NSString *)filePath 
                sourceType:(ConversionType)sourceType
                targetType:(ConversionType)targetType
                     error:(NSError **)error {
    // Open file for reading and writing
    int fd = open(filePath.UTF8String, O_RDWR);
    if (fd < 0) {
        return NO;
    }
    
    // Get file size
    struct stat st;
    if (fstat(fd, &st) != 0) {
        close(fd);
        return NO;
    }
    
    size_t fileSize = (size_t)st.st_size;
    if (fileSize == 0) {
        close(fd);
        return YES;
    }
    
    // Memory map the file
    void *fileData = mmap(NULL, fileSize, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (fileData == MAP_FAILED) {
        close(fd);
        return NO;
    }
    
    // Generate conversion mappings from source to target
    NSArray *conversionMappings = generateConversionMappings(sourceType, targetType);
    
    // Apply path replacements for binary strings (null-prefixed)
    for (NSDictionary *mapping in conversionMappings) {
        NSString *sourcePathStr = mapping[@"source"];
        NSString *targetPathStr = mapping[@"target"];
        
        // Add null prefix for binary strings
        NSString *sourceBinary = [@"\x00" stringByAppendingString:sourcePathStr];
        NSString *targetBinary = [@"\x00" stringByAppendingString:targetPathStr];
        
        const char *sourceBytes = [sourceBinary UTF8String];
        const char *targetBytes = [targetBinary UTF8String];
        
        size_t sourceLen = strlen(sourceBytes);
        size_t targetLen = strlen(targetBytes);
        
        // Search for source string in binary
        for (size_t pos = 0; pos <= fileSize - sourceLen; pos++) {
            if (memcmp((char *)fileData + pos, sourceBytes, sourceLen) == 0) {
                // Found match - check if replacement fits
                if (targetLen <= sourceLen) {
                    memcpy((char *)fileData + pos, targetBytes, targetLen);
                    // Pad with nulls if target is shorter
                    if (targetLen < sourceLen) {
                        memset((char *)fileData + pos + targetLen, 0, sourceLen - targetLen);
                    }
                } else {
                    // Target is longer - log warning but continue
                    NSLog(@"Warning: Cannot replace '%@' with '%@' in %@ - target too long", 
                          sourcePathStr, targetPathStr, filePath.lastPathComponent);
                }
            }
        }
    }
    
    // Always ensure system libraries use system paths (no jailbreak prefix)
    for (int i = 0; systemLibraryOriginals[i] != NULL; i++) {
        const char *systemLib = systemLibraryOriginals[i];
        size_t systemLen = strlen(systemLib);
        
        // Skip if systemLib is too short (need at least null byte + 1 char)
        if (systemLen < 2) {
            continue;
        }
        
        // Build all possible jailbreak-prefixed versions
        // systemLib format: "\x00/usr/lib/..."
        // We want to create: "\x00/var/jb/usr/lib/..." and "\x00/var/jb/var/mobile/.jbroot/usr/lib/..."
        
        const char *jbPrefixes[] = {
            "/var/jb",
            "/var/jb/var/mobile/.jbroot"
        };
        
        for (int j = 0; j < 2; j++) {
            const char *jbPrefix = jbPrefixes[j];
            size_t jbPrefixLen = strlen(jbPrefix);
            
            // Calculate jailbreak version length: null byte + jbPrefix + systemLib (without null byte)
            size_t jbLen = 1 + jbPrefixLen + (systemLen - 1);
            
            // Allocate buffer for jailbreak version
            char *jbVersion = (char *)malloc(jbLen + 1);
            if (!jbVersion) continue;
            
            // Build jailbreak version: "\x00/var/jb/usr/lib/..."
            jbVersion[0] = '\0';  // null byte
            memcpy(jbVersion + 1, jbPrefix, jbPrefixLen);  // jb prefix
            memcpy(jbVersion + 1 + jbPrefixLen, systemLib + 1, systemLen - 1);  // system path without null
            jbVersion[jbLen] = '\0';  // null terminator
            
            // Search and replace jailbreak version with system version
            for (size_t pos = 0; pos <= fileSize - jbLen; pos++) {
                if (memcmp((char *)fileData + pos, jbVersion, jbLen) == 0) {
                    if (systemLen <= jbLen) {
                        memcpy((char *)fileData + pos, systemLib, systemLen);
                        if (systemLen < jbLen) {
                            memset((char *)fileData + pos + systemLen, 0, jbLen - systemLen);
                        }
                    }
                }
            }
            
            free(jbVersion);
        }
    }
    
    // Sync changes to disk
    msync(fileData, fileSize, MS_SYNC);
    
    // Unmap and close
    munmap(fileData, fileSize);
    close(fd);
    
    return YES;
}

+ (BOOL)patchPlistFile:(NSString *)filePath 
            sourceType:(ConversionType)sourceType
            targetType:(ConversionType)targetType
                 error:(NSError **)error {
    // Check if file is a plist
    if (![filePath.pathExtension isEqualToString:@"plist"]) {
        return YES; // Not a plist, skip
    }
    
    // Read plist file as string
    NSError *readError = nil;
    NSString *plistContent = [NSString stringWithContentsOfFile:filePath 
                                                       encoding:NSUTF8StringEncoding 
                                                          error:&readError];
    if (!plistContent) {
        // Try reading as data (might be binary plist)
        NSData *plistData = [NSData dataWithContentsOfFile:filePath];
        if (!plistData) {
            return YES; // Can't read, skip
        }
        
        // Try to convert binary plist to XML
        NSPropertyListFormat format;
        id plist = [NSPropertyListSerialization propertyListWithData:plistData
                                                             options:NSPropertyListMutableContainersAndLeaves
                                                              format:&format
                                                               error:&readError];
        if (!plist) {
            return YES; // Can't parse, skip
        }
        
        // Convert to XML format
        NSData *xmlData = [NSPropertyListSerialization dataWithPropertyList:plist
                                                                     format:NSPropertyListXMLFormat_v1_0
                                                                    options:0
                                                                      error:&readError];
        if (!xmlData) {
            return YES; // Can't convert, skip
        }
        
        plistContent = [[NSString alloc] initWithData:xmlData encoding:NSUTF8StringEncoding];
        if (!plistContent) {
            return YES; // Can't convert to string, skip
        }
    }
    
    // Get file attributes to preserve permissions
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:filePath error:nil];
    
    // Generate conversion mappings from source to target
    NSArray *conversionMappings = generateConversionMappings(sourceType, targetType);
    
    // Apply path replacements (with ">" prefix for plist XML tags)
    NSMutableString *modifiedContent = [plistContent mutableCopy];
    BOOL modified = NO;
    
    for (NSDictionary *mapping in conversionMappings) {
        NSString *sourcePath = mapping[@"source"];
        NSString *targetPath = mapping[@"target"];
        
        // Add ">" prefix for plist XML tags
        NSString *sourceTag = [@">" stringByAppendingString:sourcePath];
        NSString *targetTag = [@">" stringByAppendingString:targetPath];
        
        NSUInteger replacementCount = [modifiedContent replaceOccurrencesOfString:sourceTag
                                                                        withString:targetTag
                                                                           options:0
                                                                             range:NSMakeRange(0, modifiedContent.length)];
        if (replacementCount > 0) {
            modified = YES;
        }
    }
    
    // Only write back if modified
    if (modified) {
        BOOL writeSuccess = [modifiedContent writeToFile:filePath 
                                              atomically:YES 
                                                encoding:NSUTF8StringEncoding 
                                                   error:error];
        if (!writeSuccess) {
            return NO;
        }
        
        // Restore file permissions
        if (attributes) {
            [[NSFileManager defaultManager] setAttributes:attributes ofItemAtPath:filePath error:nil];
        }
    }
    
    return YES;
}

+ (BOOL)patchMaintainerScript:(NSString *)filePath 
                    sourceType:(ConversionType)sourceType
                    targetType:(ConversionType)targetType
                        error:(NSError **)error {
    // Check if file is a maintainer script
    NSString *filename = filePath.lastPathComponent;
    if (![filename isEqualToString:@"preinst"] &&
        ![filename isEqualToString:@"postinst"] &&
        ![filename isEqualToString:@"prerm"] &&
        ![filename isEqualToString:@"postrm"]) {
        return YES; // Not a maintainer script, skip
    }
    
    // Read script content
    NSError *readError = nil;
    NSString *scriptContent = [NSString stringWithContentsOfFile:filePath 
                                                        encoding:NSUTF8StringEncoding 
                                                           error:&readError];
    if (!scriptContent) {
        // Can't read, skip
        return YES;
    }
    
    // Get file attributes to preserve permissions
    NSDictionary *attributes = [[NSFileManager defaultManager] attributesOfItemAtPath:filePath error:nil];
    
    // Generate conversion mappings from source to target
    NSArray *conversionMappings = generateConversionMappings(sourceType, targetType);
    
    // Apply path replacements (with space prefix for shell scripts)
    NSMutableString *modifiedContent = [scriptContent mutableCopy];
    BOOL modified = NO;
    
    for (NSDictionary *mapping in conversionMappings) {
        NSString *sourcePath = mapping[@"source"];
        NSString *targetPath = mapping[@"target"];
        
        // Add space prefix for shell script arguments
        NSString *sourceArg = [@" " stringByAppendingString:sourcePath];
        NSString *targetArg = [@" " stringByAppendingString:targetPath];
        
        NSUInteger replacementCount = [modifiedContent replaceOccurrencesOfString:sourceArg
                                                                        withString:targetArg
                                                                           options:0
                                                                             range:NSMakeRange(0, modifiedContent.length)];
        if (replacementCount > 0) {
            modified = YES;
        }
    }
    
    // Only write back if modified
    if (modified) {
        BOOL writeSuccess = [modifiedContent writeToFile:filePath 
                                              atomically:YES 
                                                encoding:NSUTF8StringEncoding 
                                                   error:error];
        if (!writeSuccess) {
            return NO;
        }
        
        // Restore file permissions (especially executable bit)
        if (attributes) {
            [[NSFileManager defaultManager] setAttributes:attributes ofItemAtPath:filePath error:nil];
        }
    }
    
    return YES;
}

+ (BOOL)patchAllFilesInDirectory:(NSString *)directory 
                      sourceType:(ConversionType)sourceType
                      targetType:(ConversionType)targetType
                           error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSMutableArray *processedFiles = [NSMutableArray array];
    NSUInteger patchedCount = 0;
    
    // Recursively enumerate all files
    NSDirectoryEnumerator *enumerator = [fm enumeratorAtPath:directory];
    NSString *relativePath;
    
    while ((relativePath = [enumerator nextObject]) != nil) {
        NSString *fullPath = [directory stringByAppendingPathComponent:relativePath];
        
        // Check if it's a file (not directory)
        BOOL isDirectory = NO;
        if (![fm fileExistsAtPath:fullPath isDirectory:&isDirectory] || isDirectory) {
            continue;
        }
        
        // Skip DEBIAN/control file (already processed)
        if ([relativePath hasPrefix:@"DEBIAN/control"]) {
            continue;
        }
        
        // Determine file type and route to appropriate patcher
        BOOL patched = NO;
        NSError *patchError = nil;
        
        // Check if it's in DEBIAN directory (maintainer scripts)
        if ([relativePath hasPrefix:@"DEBIAN/"]) {
            LogDebug("Patching maintainer script: %@", relativePath);
            patched = [self patchMaintainerScript:fullPath sourceType:sourceType targetType:targetType error:&patchError];
            if (patched && !patchError) {
                patchedCount++;
                [processedFiles addObject:relativePath];
                LogFile("✓ %@", relativePath);
            }
        }
        // Check if it's a plist file
        else if ([fullPath.pathExtension isEqualToString:@"plist"]) {
            LogDebug("Patching plist: %@", relativePath);
            patched = [self patchPlistFile:fullPath sourceType:sourceType targetType:targetType error:&patchError];
            if (patched && !patchError) {
                patchedCount++;
                [processedFiles addObject:relativePath];
                LogFile("✓ %@", relativePath);
            }
        }
        // Check if it's a Mach-O binary
        else if ([self isMachOBinary:fullPath]) {
            LogDebug("Patching binary: %@", relativePath);
            patched = [self patchMachOBinary:fullPath sourceType:sourceType targetType:targetType error:&patchError];
            if (patched && !patchError) {
                patchedCount++;
                [processedFiles addObject:relativePath];
                LogFile("✓ %@", relativePath);
            }
        }
        
        // Log errors but continue processing other files
        if (patchError) {
            LogWarning("Failed to patch %@: %@", relativePath, patchError.localizedDescription);
        }
    }
    
    LogSuccess("Patched %lu files", (unsigned long)patchedCount);
    
    return YES;
}

@end
