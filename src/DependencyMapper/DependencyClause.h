//
//  DependencyClause.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import "../Core/ConverterTypes.h"
#import "../Core/ConverterLogging.h"

@interface DependencyClause : NSObject
@property (nonatomic, strong) NSString *packageName;
@property (nonatomic, strong) NSString *versionConstraint;  // e.g., ">= 1.0"
@property (nonatomic, strong) NSString *architecture;       // e.g., "arm64"

- (instancetype)initWithPackageName:(NSString *)packageName;
- (NSString *)toString;
@end
