//
//  DependencyMapper.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface DependencyMapper : NSObject
+ (BOOL)mapDependenciesInControlFile:(NSString *)controlPath
                          fromFormat:(ConversionType)sourceType
                            toFormat:(ConversionType)targetType
                               error:(NSError **)error;
+ (NSString *)mapDependencyField:(NSString *)fieldValue
                      fromFormat:(ConversionType)sourceType
                        toFormat:(ConversionType)targetType;
@end
