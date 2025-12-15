//
//  PackageMappingDatabase.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface PackageMappingDatabase : NSObject
+ (NSString *)mapPackage:(NSString *)packageName 
              fromFormat:(ConversionType)sourceType
                toFormat:(ConversionType)targetType;
+ (BOOL)packageExists:(NSString *)packageName 
             inFormat:(ConversionType)targetType;
+ (BOOL)isObsolete:(NSString *)packageName;
+ (BOOL)isCritical:(NSString *)packageName;
+ (NSDictionary *)allMappings;
@end
