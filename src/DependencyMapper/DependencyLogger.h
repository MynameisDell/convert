//
//  DependencyLogger.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface DependencyLogger : NSObject
+ (void)logOriginalDependencies:(NSString *)dependsField;
+ (void)logMappedDependencies:(NSString *)dependsField;
+ (void)logMapping:(NSString *)oldPackage to:(NSString *)newPackage reason:(NSString *)reason;
+ (void)logRemoval:(NSString *)packageName reason:(NSString *)reason;
+ (void)logUnmappedCritical:(NSString *)packageName;
+ (void)logSummary:(NSInteger)mapped removed:(NSInteger)removed preserved:(NSInteger)preserved;
@end
