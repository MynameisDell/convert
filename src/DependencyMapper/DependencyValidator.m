//
//  DependencyValidator.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "DependencyValidator.h"
#import "DependencyClause.h"
#import "DependencyParser.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation DependencyValidator

+ (BOOL)validateDependencySyntax:(NSString *)dependsField error:(NSError **)error {
    if (!dependsField || dependsField.length == 0) {
        return YES;  // Empty is valid
    }
    
    // Try to parse - if parsing succeeds, syntax is valid
    NSArray *parsed = [DependencyParser parseDependencies:dependsField];
    
    // Check for empty clauses
    if ([self hasEmptyClauses:parsed]) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorValidation
                                     userInfo:@{NSLocalizedDescriptionKey: @"Depends field contains empty clauses"}];
        }
        return NO;
    }
    
    // Check for duplicates
    if ([self hasDuplicates:parsed]) {
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorValidation
                                     userInfo:@{NSLocalizedDescriptionKey: @"Depends field contains duplicate packages"}];
        }
        return NO;
    }
    
    // Validate version constraints
    for (NSArray<DependencyClause *> *alternatives in parsed) {
        for (DependencyClause *clause in alternatives) {
            if (clause.versionConstraint && clause.versionConstraint.length > 0) {
                if (![self validateVersionConstraint:clause.versionConstraint]) {
                    if (error) {
                        NSString *msg = [NSString stringWithFormat:@"Invalid version constraint: %@", clause.versionConstraint];
                        *error = [NSError errorWithDomain:kConverterErrorDomain
                                                     code:ConverterErrorValidation
                                                 userInfo:@{NSLocalizedDescriptionKey: msg}];
                    }
                    return NO;
                }
            }
        }
    }
    
    return YES;
}

+ (BOOL)hasEmptyClauses:(NSArray<NSArray<DependencyClause *> *> *)dependencies {
    for (NSArray<DependencyClause *> *alternatives in dependencies) {
        if (alternatives.count == 0) {
            return YES;
        }
    }
    return NO;
}

+ (BOOL)hasDuplicates:(NSArray<NSArray<DependencyClause *> *> *)dependencies {
    NSMutableSet *seen = [NSMutableSet set];
    
    for (NSArray<DependencyClause *> *alternatives in dependencies) {
        for (DependencyClause *clause in alternatives) {
            if ([seen containsObject:clause.packageName]) {
                return YES;
            }
            [seen addObject:clause.packageName];
        }
    }
    
    return NO;
}

+ (BOOL)validateVersionConstraint:(NSString *)constraint {
    if (!constraint || constraint.length == 0) {
        return YES;
    }
    
    // Valid operators: >=, <=, =, >>, <<, ~
    NSArray *validOperators = @[@">=", @"<=", @">>", @"<<", @"=", @"~"];
    
    BOOL hasValidOperator = NO;
    for (NSString *op in validOperators) {
        if ([constraint hasPrefix:op]) {
            hasValidOperator = YES;
            break;
        }
    }
    
    if (!hasValidOperator) {
        return NO;
    }
    
    // Check that there's a version after the operator
    NSString *trimmed = [constraint stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (trimmed.length <= 2) {  // Just operator, no version
        return NO;
    }
    
    return YES;
}

@end

// ============================================================================
// MARK: - DependencyLogger Implementation
// ============================================================================
