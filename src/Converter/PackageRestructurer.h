//
//  PackageRestructurer.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface PackageRestructurer : NSObject
+ (BOOL)createLayout:(NSString *)oldPath 
            newPath:(NSString *)newPath 
          sourceType:(ConversionType)sourceType
          targetType:(ConversionType)targetType
              error:(NSError **)error;
+ (BOOL)updateControlFile:(NSString *)controlPath 
              sourceType:(ConversionType)sourceType
               targetType:(ConversionType)targetType
                    error:(NSError **)error;
@end
