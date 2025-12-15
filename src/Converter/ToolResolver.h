//
//  ToolResolver.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface ToolResolver : NSObject
+ (NSString *)findTool:(NSString *)toolName;
+ (NSString *)findBundledTool:(NSString *)toolName;
+ (NSString *)searchDopamineForTool:(NSString *)toolName;
+ (BOOL)validateRequiredTools:(NSArray<NSString *> *)tools error:(NSError **)error;
+ (NSString *)pathForTool:(NSString *)toolName;
@end
