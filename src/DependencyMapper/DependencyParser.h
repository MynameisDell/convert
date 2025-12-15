//
//  DependencyParser.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@class DependencyClause;

@interface DependencyParser : NSObject
+ (NSArray<NSArray<DependencyClause *> *> *)parseDependencies:(NSString *)dependsField;
+ (NSString *)serializeDependencies:(NSArray<NSArray<DependencyClause *> *> *)dependencies;
+ (DependencyClause *)parseClause:(NSString *)clause;
@end
