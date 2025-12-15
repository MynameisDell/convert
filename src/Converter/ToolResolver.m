//
//  ToolResolver.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright Â© 2025 Dell. All rights reserved.
//

#import "ToolResolver.h"
#import "src/Utilities/TaskHelper.h"
#import <sys/stat.h>
#import <glob.h>
#import <unistd.h>
#import <sys/mman.h>

@implementation ToolResolver

static NSMutableDictionary<NSString *, NSString *> *toolPaths = nil;

+ (void)initialize {
    if (self == [ToolResolver class]) {
        toolPaths = [NSMutableDictionary dictionary];
    }
}

+ (NSString *)findTool:(NSString *)toolName {
    // Check cache first
    if (toolPaths[toolName]) {
        return toolPaths[toolName];
    }
    
    // PRIORITY 1: Check bundled tools in project directory
    NSString *toolPath = [self findBundledTool:toolName];
    if (toolPath) {
        toolPaths[toolName] = toolPath;
        NSLog(@"Using bundled tool: %@", toolPath);
        return toolPath;
    }
    
    // PRIORITY 2: Try to find in standard PATH
    toolPath = [self findToolInPath:toolName];
    if (toolPath) {
        toolPaths[toolName] = toolPath;
        return toolPath;
    }
    
    // PRIORITY 3: Search Dopamine directories
    toolPath = [self searchDopamineForTool:toolName];
    if (toolPath) {
        toolPaths[toolName] = toolPath;
        return toolPath;
    }
    
    return nil;
}

+ (NSString *)findBundledTool:(NSString *)toolName {
    NSFileManager *fm = [NSFileManager defaultManager];
    
    // Get executable path
    NSString *executablePath = [[NSBundle mainBundle] executablePath];
    if (!executablePath) {
        // Fallback: use current process path
        NSArray *arguments = [[NSProcessInfo processInfo] arguments];
        if (arguments.count > 0) {
            executablePath = arguments[0];
        }
    }
    
    // Get directory containing the executable
    NSString *executableDir = [executablePath stringByDeletingLastPathComponent];
    
    // Search locations for bundled tools (in priority order):
    NSArray *searchPaths = @[
        // 1. tools/ subdirectory next to executable
        [executableDir stringByAppendingPathComponent:@"tools"],
        
        // 2. Same directory as executable
        executableDir,
        
        // 3. ../tools/ (one level up)
        [[executableDir stringByDeletingLastPathComponent] stringByAppendingPathComponent:@"tools"],
        
        // 4. Resources directory (if running from bundle)
        [[NSBundle mainBundle] resourcePath],
    ];
    
    for (NSString *searchPath in searchPaths) {
        if (!searchPath || searchPath.length == 0) continue;
        
        NSString *toolPath = [searchPath stringByAppendingPathComponent:toolName];
        
        // Check if file exists and is executable
        if ([fm fileExistsAtPath:toolPath]) {
            if (access(toolPath.UTF8String, X_OK) == 0) {
                return toolPath;
            } else {
                // File exists but not executable - try to make it executable
                chmod(toolPath.UTF8String, 0755);
                if (access(toolPath.UTF8String, X_OK) == 0) {
                    return toolPath;
                }
            }
        }
    }
    
    return nil;
}

+ (NSString *)findToolInPath:(NSString *)toolName {
    // Get PATH environment variable
    NSString *pathEnv = [[[NSProcessInfo processInfo] environment] objectForKey:@"PATH"];
    if (!pathEnv) {
        pathEnv = @"/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin";
    }
    
    NSArray *pathComponents = [pathEnv componentsSeparatedByString:@":"];
    NSFileManager *fm = [NSFileManager defaultManager];
    
    for (NSString *pathDir in pathComponents) {
        NSString *fullPath = [pathDir stringByAppendingPathComponent:toolName];
        
        // Check if file exists and is executable
        if ([fm fileExistsAtPath:fullPath]) {
            if (access(fullPath.UTF8String, X_OK) == 0) {
                return fullPath;
            }
        }
    }
    
    return nil;
}

+ (NSString *)searchDopamineForTool:(NSString *)toolName {
    // Search pattern: /private/preboot/*/dopamine-*/procursus/usr/bin
    const char *pattern = "/private/preboot/*/dopamine-*/procursus/usr/bin";
    
    glob_t globbuf;
    int result = glob(pattern, GLOB_NOSORT, NULL, &globbuf);
    
    if (result != 0) {
        // No matches found or error
        return nil;
    }
    
    NSString *foundPath = nil;
    NSFileManager *fm = [NSFileManager defaultManager];
    
    // Iterate through all matching directories
    for (size_t i = 0; i < globbuf.gl_pathc; i++) {
        NSString *binDir = [NSString stringWithUTF8String:globbuf.gl_pathv[i]];
        NSString *toolPath = [binDir stringByAppendingPathComponent:toolName];
        
        // Check if tool exists and is executable
        if ([fm fileExistsAtPath:toolPath]) {
            if (access(toolPath.UTF8String, X_OK) == 0) {
                foundPath = toolPath;
                break;
            }
        }
    }
    
    globfree(&globbuf);
    return foundPath;
}

+ (BOOL)validateRequiredTools:(NSArray<NSString *> *)tools error:(NSError **)error {
    NSMutableArray *missingTools = [NSMutableArray array];
    
    for (NSString *toolName in tools) {
        NSString *toolPath = [self findTool:toolName];
        if (!toolPath) {
            [missingTools addObject:toolName];
        }
    }
    
    if (missingTools.count > 0) {
        // Get executable directory for bundled tools path
        NSString *executablePath = [[NSBundle mainBundle] executablePath];
        if (!executablePath) {
            NSArray *arguments = [[NSProcessInfo processInfo] arguments];
            if (arguments.count > 0) {
                executablePath = arguments[0];
            }
        }
        NSString *executableDir = [executablePath stringByDeletingLastPathComponent];
        NSString *toolsDir = [executableDir stringByAppendingPathComponent:@"tools"];
        
        NSString *errorMessage = [NSString stringWithFormat:
            @"Missing required tools: %@\n\n"
            @"OPTION 1 - Use Bundled Tools (Recommended):\n"
            @"  Place the tools in: %@/\n"
            @"  Required files:\n"
            @"    - otool\n"
            @"    - install_name_tool\n"
            @"    - ldid (optional)\n"
            @"  The converter will automatically use bundled tools.\n\n"
            @"OPTION 2 - Install System-wide:\n"
            @"  - dpkg-deb: Part of dpkg package\n"
            @"  - file: Install from Bingner or Procursus\n"
            @"  - otool: Part of odcctools package\n"
            @"  - install_name_tool: Part of odcctools package\n"
            @"  - ldid: Install ldid with -H option support",
            [missingTools componentsJoinedByString:@", "],
            toolsDir];
        
        if (error) {
            *error = [NSError errorWithDomain:kConverterErrorDomain
                                         code:ConverterErrorValidation
                                     userInfo:@{NSLocalizedDescriptionKey: errorMessage}];
        }
        return NO;
    }
    
    // Special validation for ldid - check if it supports SHA256 (-H option)
    if ([tools containsObject:@"ldid"]) {
        NSString *ldidPath = [self findTool:@"ldid"];
        if (ldidPath) {
            if (![self validateLdidSupportsHashOption:ldidPath]) {
                NSString *errorMessage = @"ldid does not support -H option (SHA256 signing).\n"
                                        @"Please install a newer version of ldid with -H option support.";
                if (error) {
                    *error = [NSError errorWithDomain:kConverterErrorDomain
                                                 code:ConverterErrorValidation
                                             userInfo:@{NSLocalizedDescriptionKey: errorMessage}];
                }
                return NO;
            }
        }
    }
    
    return YES;
}

+ (BOOL)validateLdidSupportsHashOption:(NSString *)ldidPath {
    // Run ldid without arguments and check if output mentions sha1/sha2
    NSString *output = nil;
    NSString *errorOutput = nil;
    
    [TaskHelper executeCommand:ldidPath arguments:@[] output:&output error:&errorOutput];
    
    NSString *combinedOutput = [NSString stringWithFormat:@"%@%@", output ?: @"", errorOutput ?: @""];
    
    // Check if output contains sha1 or sha2 (indicates -H option support)
    return [combinedOutput rangeOfString:@"sha1" options:NSCaseInsensitiveSearch].location != NSNotFound ||
           [combinedOutput rangeOfString:@"sha2" options:NSCaseInsensitiveSearch].location != NSNotFound;
}

+ (NSString *)pathForTool:(NSString *)toolName {
    return [self findTool:toolName];
}

@end

// ============================================================================
// MARK: - PackageExtractor Implementation
// ============================================================================
