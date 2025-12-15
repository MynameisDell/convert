//
//  PackageRestructurer.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "PackageRestructurer.h"
#import "src/DependencyMapper/DependencyMapper.h"
#import "src/Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation PackageRestructurer

+ (BOOL)createLayout:(NSString *)oldPath 
            newPath:(NSString *)newPath 
          sourceType:(ConversionType)sourceType
          targetType:(ConversionType)targetType
              error:(NSError **)error {
    NSFileManager *fm = [NSFileManager defaultManager];
    
    // CRITICAL: DEBIAN directory must ALWAYS be at root level of package
    // It should NEVER be inside /var/jb or any jailbreak prefix
    
    // Step 1: Find and copy DEBIAN directory (always at oldPath root)
    NSString *oldDebianPath = [oldPath stringByAppendingPathComponent:@"DEBIAN"];
    NSString *newDebianPath = [newPath stringByAppendingPathComponent:@"DEBIAN"];
    
    if ([fm fileExistsAtPath:oldDebianPath]) {
        if (![fm copyItemAtPath:oldDebianPath toPath:newDebianPath error:error]) {
            return NO;
        }
    } else {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorFileSystem
                                     userInfo:@{NSLocalizedDescriptionKey: @"DEBIAN directory not found in extracted package"}];
        }
        return NO;
    }
    
    // Step 2: Determine where source DATA files are located (excluding DEBIAN)
    NSString *sourceFilesPath;
    if (sourceType == ConversionTypeRootfull || sourceType == ConversionTypeRoothide) {
        // Rootfull & Roothide: data files are at root level (same as oldPath)
        sourceFilesPath = oldPath;
    } else {
        // Rootless: data files are in /var/jb
        sourceFilesPath = [oldPath stringByAppendingPathComponent:@"var/jb"];
    }
    
    // Step 3: Determine where to place DATA files in new package (excluding DEBIAN)
    NSString *targetFilesPath;
    if (targetType == ConversionTypeRootfull || targetType == ConversionTypeRoothide) {
        // Rootfull & Roothide: data files go to root level
        // Roothide uses direct layout, runtime will handle .jbroot symlink
        targetFilesPath = newPath;
    } else {
        // Rootless: data files go to /var/jb
        targetFilesPath = [newPath stringByAppendingPathComponent:@"var/jb"];
    }
    
    // Create target directory structure for data files
    if (![fm createDirectoryAtPath:targetFilesPath withIntermediateDirectories:YES attributes:nil error:error]) {
        return NO;
    }
    
    // Step 4: Get all DATA items in source files path (MUST exclude DEBIAN)
    NSArray *items = [fm contentsOfDirectoryAtPath:sourceFilesPath error:error];
    if (!items) {
        return NO;
    }
    
    // Copy/Move all DATA items from source to target (skip DEBIAN)
    for (NSString *item in items) {
        // CRITICAL: Skip DEBIAN directory - it's already been copied to root level
        if ([item isEqualToString:@"DEBIAN"]) {
            continue;
        }
        
        NSString *sourcePath = [sourceFilesPath stringByAppendingPathComponent:item];
        NSString *destPath = [targetFilesPath stringByAppendingPathComponent:item];
        
        // Skip if destination already exists (avoid conflicts)
        if ([fm fileExistsAtPath:destPath]) {
            LogWarning("Skipping '%@' - already exists at destination", item);
            continue;
        }
        
        // Check if source and target are in the same parent directory
        // If so, we need to copy first then delete, not move directly
        NSString *sourceParent = [sourceFilesPath stringByDeletingLastPathComponent];
        NSString *targetParent = [targetFilesPath stringByDeletingLastPathComponent];
        
        if ([sourceParent isEqualToString:targetParent] || 
            ([sourceFilesPath isEqualToString:oldPath] && [targetFilesPath isEqualToString:newPath])) {
            // Same parent or potential conflict - use copy then delete
            if (![fm copyItemAtPath:sourcePath toPath:destPath error:error]) {
                return NO;
            }
        } else {
            // Different parents - safe to move
            if (![fm moveItemAtPath:sourcePath toPath:destPath error:error]) {
                return NO;
            }
        }
    }
    
    // Update control file
    NSString *controlPath = [newDebianPath stringByAppendingPathComponent:@"control"];
    if (![self updateControlFile:controlPath sourceType:sourceType targetType:targetType error:error]) {
        return NO;
    }
    
    return YES;
}

+ (BOOL)updateControlFile:(NSString *)controlPath 
              sourceType:(ConversionType)sourceType
               targetType:(ConversionType)targetType
                    error:(NSError **)error {
    // STEP 1: Map dependencies using DependencyMapper
    LogStep("Mapping package dependencies...");
    if (![DependencyMapper mapDependenciesInControlFile:controlPath 
                                             fromFormat:sourceType 
                                               toFormat:targetType 
                                                  error:error]) {
        LogWarning("Dependency mapping failed, continuing with other updates...");
        // Don't fail completely, just log warning and continue
    }
    printf("\n");
    
    // STEP 2: Update Name and Architecture fields
    // Read control file
    NSString *controlContent = [NSString stringWithContentsOfFile:controlPath 
                                                         encoding:NSUTF8StringEncoding 
                                                            error:error];
    if (!controlContent) {
        return NO;
    }
    
    // Determine suffix based on target type
    NSString *suffix = [NSString stringWithFormat:@"(%@)", getTypeName(targetType)];
    NSString *targetArch = getArchitecture(targetType);
    
    // Split into lines
    NSMutableArray *lines = [[controlContent componentsSeparatedByString:@"\n"] mutableCopy];
    BOOL nameUpdated = NO;
    BOOL archUpdated = NO;
    
    for (NSInteger i = 0; i < lines.count; i++) {
        NSString *line = lines[i];
        
        // Update Name field - append suffix
        if ([line hasPrefix:@"Name:"]) {
            NSString *currentName = [line substringFromIndex:5]; // Skip "Name:"
            currentName = [currentName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            // Remove existing suffixes first
            currentName = [currentName stringByReplacingOccurrencesOfString:@"(Rootfull)" withString:@""];
            currentName = [currentName stringByReplacingOccurrencesOfString:@"(Rootless)" withString:@""];
            currentName = [currentName stringByReplacingOccurrencesOfString:@"(Roothide)" withString:@""];
            currentName = [currentName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            lines[i] = [NSString stringWithFormat:@"Name: %@ %@", currentName, suffix];
            nameUpdated = YES;
        }
        
        // Update Architecture field based on target type
        if ([line hasPrefix:@"Architecture:"]) {
            lines[i] = [NSString stringWithFormat:@"Architecture: %@", targetArch];
            archUpdated = YES;
        }
    }
    
    // If Name field wasn't found, add it
    if (!nameUpdated) {
        // Try to get Package name and use it
        for (NSString *line in lines) {
            if ([line hasPrefix:@"Package:"]) {
                NSString *packageName = [line substringFromIndex:8];
                packageName = [packageName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                [lines insertObject:[NSString stringWithFormat:@"Name: %@ %@", packageName, suffix] atIndex:0];
                break;
            }
        }
    }
    
    // If Architecture wasn't found, add it based on target type
    if (!archUpdated) {
        [lines addObject:[NSString stringWithFormat:@"Architecture: %@", targetArch]];
    }
    
    // Join lines back together
    NSString *updatedContent = [lines componentsJoinedByString:@"\n"];
    
    // Write back to file
    return [updatedContent writeToFile:controlPath 
                            atomically:YES 
                              encoding:NSUTF8StringEncoding 
                                 error:error];
}

@end

// ============================================================================
// MARK: - BinaryPatcher Implementation
// ============================================================================
