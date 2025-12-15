//
//  DependencyParser.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "DependencyParser.h"
#import "DependencyClause.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation DependencyParser

+ (NSArray<NSArray<DependencyClause *> *> *)parseDependencies:(NSString *)dependsField {
    if (!dependsField || dependsField.length == 0) {
        return @[];
    }
    
    NSMutableArray<NSArray<DependencyClause *> *> *result = [NSMutableArray array];
    
    // Split by comma to get dependency groups
    NSArray *groups = [dependsField componentsSeparatedByString:@","];
    
    for (NSString *group in groups) {
        NSString *trimmedGroup = [group stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        
        if (trimmedGroup.length == 0) {
            continue;  // Skip empty groups
        }
        
        // Split by pipe to get alternatives
        NSArray *alternatives = [trimmedGroup componentsSeparatedByString:@"|"];
        NSMutableArray<DependencyClause *> *alternativesClauses = [NSMutableArray array];
        
        for (NSString *alternative in alternatives) {
            NSString *trimmedAlternative = [alternative stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            
            if (trimmedAlternative.length == 0) {
                continue;  // Skip empty alternatives
            }
            
            DependencyClause *clause = [self parseClause:trimmedAlternative];
            if (clause) {
                [alternativesClauses addObject:clause];
            }
        }
        
        if (alternativesClauses.count > 0) {
            [result addObject:alternativesClauses];
        }
    }
    
    return result;
}

+ (NSString *)serializeDependencies:(NSArray<NSArray<DependencyClause *> *> *)dependencies {
    if (!dependencies || dependencies.count == 0) {
        return @"";
    }
    
    NSMutableArray *groups = [NSMutableArray array];
    
    for (NSArray<DependencyClause *> *alternatives in dependencies) {
        if (alternatives.count == 0) {
            continue;  // Skip empty groups
        }
        
        if (alternatives.count == 1) {
            // Single dependency, no alternatives
            [groups addObject:[alternatives[0] toString]];
        } else {
            // Multiple alternatives, join with pipe
            NSMutableArray *alternativeStrings = [NSMutableArray array];
            for (DependencyClause *clause in alternatives) {
                [alternativeStrings addObject:[clause toString]];
            }
            [groups addObject:[alternativeStrings componentsJoinedByString:@" | "]];
        }
    }
    
    return [groups componentsJoinedByString:@", "];
}

+ (DependencyClause *)parseClause:(NSString *)clause {
    if (!clause || clause.length == 0) {
        return nil;
    }
    
    NSString *trimmed = [clause stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    
    // Parse format: package[:architecture] [(version_constraint)]
    
    NSString *packageName = nil;
    NSString *architecture = nil;
    NSString *versionConstraint = nil;
    
    // Check for version constraint (in parentheses)
    NSRange versionStart = [trimmed rangeOfString:@"("];
    NSRange versionEnd = [trimmed rangeOfString:@")"];
    
    if (versionStart.location != NSNotFound && versionEnd.location != NSNotFound && 
        versionEnd.location > versionStart.location) {
        // Extract version constraint
        NSRange versionRange = NSMakeRange(versionStart.location + 1, 
                                          versionEnd.location - versionStart.location - 1);
        versionConstraint = [trimmed substringWithRange:versionRange];
        versionConstraint = [versionConstraint stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        
        // Remove version constraint from string
        trimmed = [[trimmed substringToIndex:versionStart.location] 
                   stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    }
    
    // Check for architecture (after colon)
    NSRange colonRange = [trimmed rangeOfString:@":"];
    if (colonRange.location != NSNotFound) {
        // Extract architecture
        architecture = [trimmed substringFromIndex:colonRange.location + 1];
        architecture = [architecture stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        
        // Extract package name (before colon)
        packageName = [trimmed substringToIndex:colonRange.location];
        packageName = [packageName stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    } else {
        // No architecture, entire string is package name
        packageName = trimmed;
    }
    
    if (!packageName || packageName.length == 0) {
        return nil;
    }
    
    // Create dependency clause
    DependencyClause *dependencyClause = [[DependencyClause alloc] initWithPackageName:packageName];
    dependencyClause.architecture = architecture;
    dependencyClause.versionConstraint = versionConstraint;
    
    return dependencyClause;
}

@end

// ============================================================================
// MARK: - DependencyTranslator Implementation
// ============================================================================
