//
//  ConversionContext.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import "ConversionContext.h"

@implementation ConversionContext

- (instancetype)init {
    self = [super init];
    if (self) {
        _processedFiles = [NSMutableArray array];
        _filesPatched = 0;
        _sourceType = ConversionTypeRootfull;  // Will be detected
        _targetType = ConversionTypeRootless;  // Default target
    }
    return self;
}

@end
