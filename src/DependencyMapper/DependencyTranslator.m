//
//  DependencyTranslator.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "DependencyTranslator.h"
#import "DependencyClause.h"
#import "PackageMappingDatabase.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation DependencyTranslator

+ (NSArray<NSArray<DependencyClause *> *> *)translateDependencies:(NSArray<NSArray<DependencyClause *> *> *)dependencies
                                                       fromFormat:(ConversionType)sourceType
                                                         toFormat:(ConversionType)targetType {
    if (!dependencies || dependencies.count == 0) {
        return @[];
    }
    
    NSMutableArray<NSArray<DependencyClause *> *> *result = [NSMutableArray array];
    
    for (NSArray<DependencyClause *> *alternatives in dependencies) {
        NSMutableArray<DependencyClause *> *translatedAlternatives = [NSMutableArray array];
        
        for (DependencyClause *clause in alternatives) {
            // Translate each alternative
            DependencyClause *translated = [self translateClause:clause 
                                                      fromFormat:sourceType 
                                                        toFormat:targetType];
            
            if (translated) {
                [translatedAlternatives addObject:translated];
            }
        }
        
        // Only add group if at least one alternative remains
        if (translatedAlternatives.count > 0) {
            [result addObject:translatedAlternatives];
        }
    }
    
    return result;
}

+ (DependencyClause *)translateClause:(DependencyClause *)clause
                           fromFormat:(ConversionType)sourceType
                             toFormat:(ConversionType)targetType {
    if (!clause || !clause.packageName) {
        return nil;
    }
    
    // Check if dependency should be removed
    if ([self shouldRemoveDependency:clause inFormat:targetType]) {
        return nil;
    }
    
    // Check if package is obsolete
    if ([PackageMappingDatabase isObsolete:clause.packageName]) {
        LogDebug("Removing obsolete dependency: %@", clause.packageName);
        return nil;
    }
    
    // Try to map package name
    NSString *mappedName = [PackageMappingDatabase mapPackage:clause.packageName 
                                                   fromFormat:sourceType 
                                                     toFormat:targetType];
    
    if (mappedName) {
        // Package found in mapping database and exists in target format
        DependencyClause *translated = [[DependencyClause alloc] initWithPackageName:mappedName];
        translated.versionConstraint = clause.versionConstraint;  // Preserve version
        
        // Update architecture if present
        if (clause.architecture && clause.architecture.length > 0) {
            translated.architecture = [self updateArchitecture:clause.architecture toFormat:targetType];
        }
        
        LogDebug("Mapped dependency: %@ â†’ %@", clause.packageName, mappedName);
        return translated;
    }
    
    // mappedName is nil - package doesn't exist in target format
    // Check if it's critical - if so, preserve it with warning
    if ([PackageMappingDatabase isCritical:clause.packageName]) {
        LogWarning("Critical dependency not available in target format, preserving: %@", clause.packageName);
        
        // Preserve but update architecture
        DependencyClause *preserved = [[DependencyClause alloc] initWithPackageName:clause.packageName];
        preserved.versionConstraint = clause.versionConstraint;
        
        if (clause.architecture && clause.architecture.length > 0) {
            preserved.architecture = [self updateArchitecture:clause.architecture toFormat:targetType];
        }
        
        return preserved;
    }
    
    // Non-critical package that doesn't exist in target format - remove it
    LogDebug("Removing dependency not available in target format: %@", clause.packageName);
    return nil;
}

+ (NSString *)updateArchitecture:(NSString *)packageName
                        toFormat:(ConversionType)targetType {
    if (!packageName || packageName.length == 0) {
        return packageName;
    }
    
    // Architecture patterns to replace
    NSArray *archPatterns = @[
        @"iphoneos-arm",
        @"iphoneos-arm64",
        @"iphoneos-arm64e",
        @"arm",
        @"arm64",
        @"arm64e"
    ];
    
    NSString *targetArch = getArchitecture(targetType);
    
    // Check if package name contains any architecture pattern
    for (NSString *pattern in archPatterns) {
        if ([packageName rangeOfString:pattern options:NSCaseInsensitiveSearch].location != NSNotFound) {
            // Replace with target architecture
            NSString *updated = [packageName stringByReplacingOccurrencesOfString:pattern 
                                                                       withString:targetArch 
                                                                          options:NSCaseInsensitiveSearch 
                                                                            range:NSMakeRange(0, packageName.length)];
            
            if (![updated isEqualToString:packageName]) {
                LogDebug("Updated architecture in package: %@ â†’ %@", packageName, updated);
                return updated;
            }
        }
    }
    
    // No architecture found, return as-is
    return packageName;
}

+ (BOOL)shouldRemoveDependency:(DependencyClause *)clause
                      inFormat:(ConversionType)targetType {
    if (!clause || !clause.packageName) {
        return YES;
    }
    
    // Check if package exists in target format
    NSString *mappedName = [PackageMappingDatabase mapPackage:clause.packageName 
                                                   fromFormat:ConversionTypeRootfull  // Try from any format
                                                     toFormat:targetType];
    
    // If mapping returns nil, package doesn't exist in target format
    if (!mappedName) {
        // But don't remove if it's critical
        if ([PackageMappingDatabase isCritical:clause.packageName]) {
            return NO;
        }
        
        // Check if it's obsolete
        if ([PackageMappingDatabase isObsolete:clause.packageName]) {
            return YES;
        }
    }
    
    return NO;
}

@end

// ============================================================================
// MARK: - DependencyValidator Implementation
// ============================================================================
