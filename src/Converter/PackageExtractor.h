//
//  PackageExtractor.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface PackageExtractor : NSObject
+ (BOOL)extractDebAtPath:(NSString *)debPath 
             toDirectory:(NSString *)tempDir 
                   error:(NSError **)error;
+ (ConversionType)detectPackageType:(NSString *)extractedPath;
+ (unsigned long long)availableDiskSpaceAtPath:(NSString *)path;
+ (unsigned long long)fileSizeAtPath:(NSString *)path;
@end
