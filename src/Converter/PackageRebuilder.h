//
//  PackageRebuilder.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface PackageRebuilder : NSObject
+ (NSString *)buildDebFromDirectory:(NSString *)directory 
                         outputPath:(NSString *)outputPath 
                              error:(NSError **)error;
+ (void)rebuildTrustcache;
+ (void)cleanupDirectories:(NSArray<NSString *> *)directories;
@end
