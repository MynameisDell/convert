//
//  DependencyValidator.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@class DependencyClause;

@interface DependencyValidator : NSObject
+ (BOOL)validateDependencySyntax:(NSString *)dependsField error:(NSError **)error;
+ (BOOL)hasEmptyClauses:(NSArray<NSArray<DependencyClause *> *> *)dependencies;
+ (BOOL)hasDuplicates:(NSArray<NSArray<DependencyClause *> *> *)dependencies;
+ (BOOL)validateVersionConstraint:(NSString *)constraint;
@end
