//
//  DependencyMapper.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "DependencyMapper.h"
#import "DependencyParser.h"
#import "DependencyTranslator.h"
#import "DependencyValidator.h"
#import "DependencyLogger.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation DependencyMapper

+ (BOOL)mapDependenciesInControlFile:(NSString *)controlPath
                          fromFormat:(ConversionType)sourceType
                            toFormat:(ConversionType)targetType
                               error:(NSError **)error {
    // Read control file
    NSString *controlContent = [NSString stringWithContentsOfFile:controlPath 
                                                         encoding:NSUTF8StringEncoding 
                                                            error:error];
    if (!controlContent) {
        return NO;
    }
    
    // Parse control file line by line
    NSArray *lines = [controlContent componentsSeparatedByString:@"\n"];
    NSMutableArray *modifiedLines = [NSMutableArray array];
    
    BOOL modified = NO;
    NSInteger totalMapped = 0;
    NSInteger totalRemoved = 0;
    NSInteger totalPreserved = 0;
    
    for (NSString *line in lines) {
        // Check if this is a Depends field
        if ([line hasPrefix:@"Depends:"]) {
            NSString *dependsValue = [[line substringFromIndex:8] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            if (dependsValue.length > 0) {
                LogStep("Processing Dependencies field...");
                [DependencyLogger logOriginalDependencies:dependsValue];
                
                // Map dependencies
                NSString *mappedValue = [self mapDependencyField:dependsValue 
                                                      fromFormat:sourceType 
                                                        toFormat:targetType];
                
                [DependencyLogger logMappedDependencies:mappedValue];
                
                // Count changes (simplified)
                NSArray *originalPkgs = [dependsValue componentsSeparatedByString:@","];
                NSArray *mappedPkgs = [mappedValue componentsSeparatedByString:@","];
                totalMapped = mappedPkgs.count;
                totalRemoved = originalPkgs.count - mappedPkgs.count;
                totalPreserved = mappedPkgs.count;
                
                [DependencyLogger logSummary:totalMapped removed:totalRemoved preserved:totalPreserved];
                
                [modifiedLines addObject:[NSString stringWithFormat:@"Depends: %@", mappedValue]];
                modified = YES;
            } else {
                [modifiedLines addObject:line];
            }
        }
        // Check for Conflicts field
        else if ([line hasPrefix:@"Conflicts:"]) {
            NSString *conflictsValue = [[line substringFromIndex:10] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            if (conflictsValue.length > 0) {
                NSString *mappedValue = [self mapDependencyField:conflictsValue 
                                                      fromFormat:sourceType 
                                                        toFormat:targetType];
                [modifiedLines addObject:[NSString stringWithFormat:@"Conflicts: %@", mappedValue]];
                modified = YES;
            } else {
                [modifiedLines addObject:line];
            }
        }
        // Check for Breaks field
        else if ([line hasPrefix:@"Breaks:"]) {
            NSString *breaksValue = [[line substringFromIndex:7] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            if (breaksValue.length > 0) {
                NSString *mappedValue = [self mapDependencyField:breaksValue 
                                                      fromFormat:sourceType 
                                                        toFormat:targetType];
                [modifiedLines addObject:[NSString stringWithFormat:@"Breaks: %@", mappedValue]];
                modified = YES;
            } else {
                [modifiedLines addObject:line];
            }
        }
        // Check for Provides field
        else if ([line hasPrefix:@"Provides:"]) {
            NSString *providesValue = [[line substringFromIndex:9] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            if (providesValue.length > 0) {
                NSString *mappedValue = [self mapDependencyField:providesValue 
                                                      fromFormat:sourceType 
                                                        toFormat:targetType];
                [modifiedLines addObject:[NSString stringWithFormat:@"Provides: %@", mappedValue]];
                modified = YES;
            } else {
                [modifiedLines addObject:line];
            }
        }
        // Check for Replaces field
        else if ([line hasPrefix:@"Replaces:"]) {
            NSString *replacesValue = [[line substringFromIndex:9] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            
            if (replacesValue.length > 0) {
                NSString *mappedValue = [self mapDependencyField:replacesValue 
                                                      fromFormat:sourceType 
                                                        toFormat:targetType];
                [modifiedLines addObject:[NSString stringWithFormat:@"Replaces: %@", mappedValue]];
                modified = YES;
            } else {
                [modifiedLines addObject:line];
            }
        }
        else {
            // Keep line as-is
            [modifiedLines addObject:line];
        }
    }
    
    // Write back if modified
    if (modified) {
        NSString *modifiedContent = [modifiedLines componentsJoinedByString:@"\n"];
        
        BOOL writeSuccess = [modifiedContent writeToFile:controlPath 
                                              atomically:YES 
                                                encoding:NSUTF8StringEncoding 
                                                   error:error];
        if (!writeSuccess) {
            return NO;
        }
        
        LogSuccess("Control file updated with mapped dependencies");
    }
    
    return YES;
}

+ (NSString *)mapDependencyField:(NSString *)fieldValue
                      fromFormat:(ConversionType)sourceType
                        toFormat:(ConversionType)targetType {
    if (!fieldValue || fieldValue.length == 0) {
        return @"";
    }
    
    // Parse dependencies
    NSArray<NSArray<DependencyClause *> *> *parsed = [DependencyParser parseDependencies:fieldValue];
    
    // Translate dependencies
    NSArray<NSArray<DependencyClause *> *> *translated = [DependencyTranslator translateDependencies:parsed 
                                                                                          fromFormat:sourceType 
                                                                                            toFormat:targetType];
    
    // Serialize back to string
    NSString *result = [DependencyParser serializeDependencies:translated];
    
    return result;
}

@end

// ============================================================================
// MARK: - PackageRebuilder Implementation (Stub)
// ============================================================================
