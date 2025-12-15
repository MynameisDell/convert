//
//  BinaryPatcher.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface BinaryPatcher : NSObject
+ (BOOL)patchMachOBinary:(NSString *)filePath 
              sourceType:(ConversionType)sourceType
              targetType:(ConversionType)targetType
                   error:(NSError **)error;
+ (BOOL)patchPlistFile:(NSString *)filePath 
            sourceType:(ConversionType)sourceType
            targetType:(ConversionType)targetType
                 error:(NSError **)error;
+ (BOOL)patchMaintainerScript:(NSString *)filePath 
                    sourceType:(ConversionType)sourceType
                    targetType:(ConversionType)targetType
                        error:(NSError **)error;
+ (BOOL)patchAllFilesInDirectory:(NSString *)directory 
                      sourceType:(ConversionType)sourceType
                      targetType:(ConversionType)targetType
                           error:(NSError **)error;
@end
