//
//  ConversionContext.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "ConverterTypes.h"

/**
 * Context object that tracks the state of a conversion operation
 */
@interface ConversionContext : NSObject

@property (nonatomic, strong) NSString *inputDebPath;
@property (nonatomic, strong) NSString *outputDebPath;
@property (nonatomic, strong) NSString *oldTempDir;
@property (nonatomic, strong) NSString *restructuredTempDir;
@property (nonatomic, strong) NSMutableArray<NSString *> *processedFiles;
@property (nonatomic, assign) NSUInteger filesPatched;
@property (nonatomic, assign) ConversionType sourceType;      // Detected source type
@property (nonatomic, assign) ConversionType targetType;      // Target conversion type

@end
