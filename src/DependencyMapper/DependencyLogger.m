//
//  DependencyLogger.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "DependencyLogger.h"
#import "../Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation DependencyLogger

+ (void)logOriginalDependencies:(NSString *)dependsField {
    LogInfo("Original Dependencies:");
    LogDetail("%@", dependsField ?: @"(none)");
}

+ (void)logMappedDependencies:(NSString *)dependsField {
    LogSuccess("Mapped Dependencies:");
    LogDetail("%@", dependsField ?: @"(none)");
}

+ (void)logMapping:(NSString *)oldPackage to:(NSString *)newPackage reason:(NSString *)reason {
    LogFile("%@ â†’ %@ (%@)", oldPackage, newPackage, reason);
}

+ (void)logRemoval:(NSString *)packageName reason:(NSString *)reason {
    LogWarning("Removed: %@ (%@)", packageName, reason);
}

+ (void)logUnmappedCritical:(NSString *)packageName {
    LogWarning("Critical dependency not in mapping database: %@", packageName);
}

+ (void)logSummary:(NSInteger)mapped removed:(NSInteger)removed preserved:(NSInteger)preserved {
    LogPerf("Dependency mapping summary: %ld mapped, %ld removed, %ld preserved", 
            (long)mapped, (long)removed, (long)preserved);
}

@end

// ============================================================================
// MARK: - DependencyMapper Implementation
// ============================================================================
