//
//  DependencyClause.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "DependencyClause.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation DependencyClause

- (instancetype)initWithPackageName:(NSString *)packageName {
    self = [super init];
    if (self) {
        _packageName = packageName;
        _versionConstraint = nil;
        _architecture = nil;
    }
    return self;
}

- (NSString *)toString {
    NSMutableString *result = [NSMutableString stringWithString:self.packageName];
    
    // Add architecture if present
    if (self.architecture && self.architecture.length > 0) {
        [result appendFormat:@":%@", self.architecture];
    }
    
    // Add version constraint if present
    if (self.versionConstraint && self.versionConstraint.length > 0) {
        [result appendFormat:@" (%@)", self.versionConstraint];
    }
    
    return result;
}

- (NSString *)description {
    return [self toString];
}

@end

// ============================================================================
// MARK: - DependencyParser Implementation
// ============================================================================
