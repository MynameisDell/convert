//
//  DependencyTranslator.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@class DependencyClause;

@interface DependencyTranslator : NSObject
+ (NSArray<NSArray<DependencyClause *> *> *)translateDependencies:(NSArray<NSArray<DependencyClause *> *> *)dependencies
                                                       fromFormat:(ConversionType)sourceType
                                                         toFormat:(ConversionType)targetType;
+ (DependencyClause *)translateClause:(DependencyClause *)clause
                           fromFormat:(ConversionType)sourceType
                             toFormat:(ConversionType)targetType;
+ (NSString *)updateArchitecture:(NSString *)packageName
                        toFormat:(ConversionType)targetType;
+ (BOOL)shouldRemoveDependency:(DependencyClause *)clause
                      inFormat:(ConversionType)targetType;
@end
