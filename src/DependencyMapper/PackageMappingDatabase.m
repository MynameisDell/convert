//
//  PackageMappingDatabase.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import "PackageMappingDatabase.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

// ============================================================================
// MARK: - Helper Functions & Data Structures
// ============================================================================

// Critical packages that MUST be preserved (exist on all formats)
static NSArray *getCriticalPackages() {
    static NSArray *critical = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        critical = @[
            // Firmware
            @"firmware",
            @"org.swift.libswift",
            
            // Core system
            @"dpkg",
            @"apt",
            
            // Essential utilities (exist on all formats)
            @"bash",
            @"coreutils",
            @"sed",
            @"grep",
            @"gzip",
            @"bzip2",
            @"xz-utils",
            @"tar",
        ];
    });
    return critical;
}

// Common packages that exist on all formats (safe to keep)
static NSArray *getCommonPackages() {
    static NSArray *common = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        common = @[
            // Compression
            @"gzip", @"bzip2", @"xz-utils", @"xz", @"zstd", @"tar", @"zip", @"unzip",
            @"unrar", @"p7zip",
            
            // Core utilities
            @"bash", @"coreutils", @"coreutils-bin", @"sed", @"grep", @"awk", @"gawk",
            @"findutils", @"diffutils",
            
            // Network
            @"curl", @"wget", @"openssh", @"rsync",
            
            // Package management
            @"apt", @"dpkg", @"apt-key",
            
            // Development
            @"odcctools", @"ldid", @"make", @"clang", @"gcc",
            
            // JSON/XML
            @"jq", @"libplist", @"libplist3", @"com.bingner.plutil",
            
            // System libraries
            @"libssl", @"libcrypto", @"libsqlite3", @"libxml2", @"libz",
            
            // Firmware
            @"firmware", @"org.swift.libswift", @"com.apple.springboard",
            
            // Common tweak frameworks (exist on all formats)
            @"preferenceloader", @"com.opa334.ccsupport",
            @"com.rpetrich.rocketbootstrap", @"com.opa334.libsandy", @"com.opa334.libroot",
            @"applist", @"com.opa334.altlist", @"ws.hbang.common",
            @"libcolorpicker", @"libsparkapplist", @"libsparkcolourpicker",
        ];
    });
    return common;
}

// Obsolete packages (should always be removed)
static NSArray *getObsoletePackages() {
    static NSArray *obsolete = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        obsolete = @[
            @"cydia",
            @"cydia-lproj",
        ];
    });
    return obsolete;
}

// ============================================================================
// MARK: - PackageMappingDatabase Implementation
// ============================================================================

@implementation PackageMappingDatabase

/*
 * SIMPLE PACKAGE PRESERVATION ALGORITHM
 * 
 * This algorithm PRESERVES all dependencies as-is:
 * 1. Check if package is obsolete (cydia) → Remove only obsolete
 * 2. Otherwise → KEEP AS-IS (preserve ALL dependencies unchanged)
 * 
 * NO automatic mapping or translation is performed.
 * Dependencies remain exactly as specified in the original package.
 */

+ (NSString *)mapPackage:(NSString *)packageName 
              fromFormat:(ConversionType)sourceType
                toFormat:(ConversionType)targetType {
    if (!packageName || packageName.length == 0) {
        return nil;
    }
    
    // Step 1: Check if package is obsolete (should be removed)
    if ([getObsoletePackages() containsObject:packageName]) {
        // Only remove truly obsolete packages like cydia
        return nil;
    }
    
    // Step 2: PRESERVE ALL OTHER PACKAGES AS-IS
    // No mapping, no translation, no modification
    // Keep dependencies exactly as they are
    return packageName;
}

+ (BOOL)packageExists:(NSString *)packageName 
             inFormat:(ConversionType)targetType {
    // A package exists if mapPackage returns non-nil
    NSString *mapped = [self mapPackage:packageName fromFormat:ConversionTypeRootfull toFormat:targetType];
    return (mapped != nil);
}

+ (BOOL)isObsolete:(NSString *)packageName {
    if (!packageName || packageName.length == 0) {
        return NO;
    }
    
    return [getObsoletePackages() containsObject:packageName];
}

+ (BOOL)isCritical:(NSString *)packageName {
    if (!packageName || packageName.length == 0) {
        return NO;
    }
    
    return [getCriticalPackages() containsObject:packageName];
}

+ (NSDictionary *)allMappings {
    // Return summary of smart mapping system
    return @{
        @"type": @"Smart Pattern Matching",
        @"critical_packages": getCriticalPackages(),
        @"common_packages": getCommonPackages(),
        @"obsolete_packages": getObsoletePackages(),
        @"philosophy": @"Conservative removal - better to remove than keep non-existent dependency"
    };
}

@end
