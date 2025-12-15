//
//  ConverterTypes.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>

// ============================================================================
// MARK: - Error Domain
// ============================================================================

extern NSString *const kConverterErrorDomain;

// ============================================================================
// MARK: - Error Codes
// ============================================================================

typedef NS_ENUM(NSInteger, ConverterErrorCode) {
    ConverterErrorValidation = 1,
    ConverterErrorFileSystem = 2,
    ConverterErrorExtraction = 3,
    ConverterErrorPatching = 4,
    ConverterErrorRebuild = 5
};

// ============================================================================
// MARK: - Conversion Types
// ============================================================================

typedef NS_ENUM(NSInteger, ConversionType) {
    ConversionTypeRootfull = 0,  // Traditional: /usr/*, /Library/*, etc.
    ConversionTypeRootless = 1,  // Dopamine: /var/jb/*
    ConversionTypeRoothide = 2   // Roothide: Direct layout with .jbroot
};

// ============================================================================
// MARK: - Path Mapping Structure
// ============================================================================

typedef struct {
    const char *original;
    const char *replacement;
} PathMapping;

// ============================================================================
// MARK: - System Library Exceptions
// ============================================================================

extern const char *systemLibraryOriginals[];

// ============================================================================
// MARK: - Helper Functions
// ============================================================================

/**
 * Get base path for conversion type
 * @param type The conversion type
 * @return Base path string (empty for rootfull/roothide, /var/jb for rootless)
 */
NSString *getBasePath(ConversionType type);

/**
 * Get architecture string for conversion type
 * @param type The conversion type
 * @return Architecture string (iphoneos-arm, iphoneos-arm64, iphoneos-arm64e)
 */
NSString *getArchitecture(ConversionType type);

/**
 * Get type name string
 * @param type The conversion type
 * @return Human-readable type name
 */
NSString *getTypeName(ConversionType type);

/**
 * Generate conversion mappings from source to target type
 * @param sourceType Source conversion type
 * @param targetType Target conversion type
 * @return Array of mapping dictionaries with @"source" and @"target" keys
 */
NSArray<NSDictionary *> *generateConversionMappings(ConversionType sourceType, ConversionType targetType);
