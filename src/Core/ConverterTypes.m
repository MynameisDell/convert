//
//  ConverterTypes.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import "ConverterTypes.h"

// ============================================================================
// MARK: - Error Domain
// ============================================================================

NSString *const kConverterErrorDomain = @"com.dell.convert.error";

// ============================================================================
// MARK: - System Library Exceptions
// ============================================================================

const char *systemLibraryOriginals[] = {
    "\x00/usr/lib/libobjc.A.dylib",
    "\x00/usr/lib/libc++.1.dylib",
    "\x00/usr/lib/libSystem.B.dylib",
    "\x00/usr/lib/libstdc++.6.dylib",
    "\x00/usr/lib/libMobileGestalt.dylib",
    NULL
};

// ============================================================================
// MARK: - Helper Functions Implementation
// ============================================================================

NSString *getBasePath(ConversionType type) {
    switch (type) {
        case ConversionTypeRootfull:
            return @"";  // No prefix for traditional
        case ConversionTypeRootless:
            return @"/var/jb";
        case ConversionTypeRoothide:
            return @"";  // Roothide uses direct layout like rootfull, no prefix
        default:
            return @"";
    }
}

NSString *getArchitecture(ConversionType type) {
    switch (type) {
        case ConversionTypeRootfull:
            return @"iphoneos-arm";  // 32-bit traditional
        case ConversionTypeRootless:
            return @"iphoneos-arm64";
        case ConversionTypeRoothide:
            return @"iphoneos-arm64e";
        default:
            return @"iphoneos-arm64";
    }
}

NSString *getTypeName(ConversionType type) {
    switch (type) {
        case ConversionTypeRootfull:
            return @"Rootfull";
        case ConversionTypeRootless:
            return @"Rootless";
        case ConversionTypeRoothide:
            return @"Roothide";
        default:
            return @"Unknown";
    }
}

NSArray<NSDictionary *> *generateConversionMappings(ConversionType sourceType, ConversionType targetType) {
    NSMutableArray *mappings = [NSMutableArray array];
    
    // Define base paths for each type
    NSString *sourceBase = getBasePath(sourceType);
    NSString *targetBase = getBasePath(targetType);
    
    // Common path patterns to convert
    NSArray *pathPatterns = @[
        @"/usr/lib",
        @"/usr/bin",
        @"/usr/sbin",
        @"/usr/libexec",
        @"/usr/share",
        @"/usr/",
        @"/Library/MobileSubstrate",
        @"/Library/Substrate",
        @"/Library/Themes",
        @"/Library/Application Support",
        @"/Library/LaunchDaemons",
        @"/Library/PreferenceBundles",
        @"/Library/PreferenceLoader",
        @"/Library/Frameworks",
        @"/Library/",
        @"/bin/sh",
        @"/bin/",
        @"/etc/",
        @"/Applications/"
    ];
    
    // Generate mappings for each pattern
    for (NSString *pattern in pathPatterns) {
        NSString *sourcePath = [sourceBase stringByAppendingString:pattern];
        NSString *targetPath = [targetBase stringByAppendingString:pattern];
        
        // For rootfull source, the path is just the pattern itself
        if (sourceType == ConversionTypeRootfull) {
            sourcePath = pattern;
        }
        
        // For rootfull target, the path is just the pattern itself
        if (targetType == ConversionTypeRootfull) {
            targetPath = pattern;
        }
        
        [mappings addObject:@{
            @"source": sourcePath,
            @"target": targetPath
        }];
    }
    
    return mappings;
}
