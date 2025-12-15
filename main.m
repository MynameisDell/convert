//
//  main.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>
#import <sys/time.h>
#import "src/Core/ConverterTypes.h"
#import "src/Core/ConverterLogging.h"
#import "src/Core/ConversionContext.h"
#import "src/Converter/ToolResolver.h"
#import "src/Converter/PackageExtractor.h"
#import "src/Converter/PackageRestructurer.h"
#import "src/Converter/BinaryPatcher.h"
#import "src/Converter/PackageRebuilder.h"

// ============================================================================
// MARK: - Usage Information
// ============================================================================

static void showUsage(const char *programName) {
    printf("\n");
    printf("%s╔═══════════════════════════════════════════════════════════╗%s\n", COLOR_CYAN, COLOR_RESET);
    printf("%s║          Debian Package Converter - 6-Way Support           ║%s\n", COLOR_CYAN, COLOR_RESET);
    printf("%s║                    Created by Dell                           ║%s\n", COLOR_CYAN, COLOR_RESET);
    printf("%s╚═══════════════════════════════════════════════════════════╝%s\n", COLOR_CYAN, COLOR_RESET);
    printf("\n");
    printf("%sUSAGE:%s\n", COLOR_BOLD, COLOR_RESET);
    printf("  %s <package.deb> [source] <target>%s\n", programName, COLOR_RESET);
    printf("  %s -h | --help%s\n", programName, COLOR_RESET);
    printf("\n");
    printf("%sARGUMENTS:%s\n", COLOR_BOLD, COLOR_RESET);
    printf("  %s<package.deb>%s    .deb file to convert\n", COLOR_GREEN, COLOR_RESET);
    printf("  %s[source]%s         Source format (optional, auto-detected):\n", COLOR_YELLOW, COLOR_RESET);
    printf("                   %srootfull%s  Traditional jailbreak\n", COLOR_MAGENTA, COLOR_RESET);
    printf("                   %srootless%s  Dopamine format\n", COLOR_MAGENTA, COLOR_RESET);
    printf("                   %sroothide%s  Roothide format\n", COLOR_MAGENTA, COLOR_RESET);
    printf("  %s<target>%s         Target format (required)\n", COLOR_GREEN, COLOR_RESET);
    printf("\n");
    printf("%sSUPPORTED CONVERSIONS:%s\n", COLOR_BOLD, COLOR_RESET);
    printf("  %srootfull%s → %srootless%s    %srootfull%s → %sroothide%s\n", 
           COLOR_MAGENTA, COLOR_RESET, COLOR_MAGENTA, COLOR_RESET,
           COLOR_MAGENTA, COLOR_RESET, COLOR_MAGENTA, COLOR_RESET);
    printf("  %srootless%s → %srootfull%s    %srootless%s → %sroothide%s\n", 
           COLOR_MAGENTA, COLOR_RESET, COLOR_MAGENTA, COLOR_RESET,
           COLOR_MAGENTA, COLOR_RESET, COLOR_MAGENTA, COLOR_RESET);
    printf("  %sroothide%s → %srootfull%s    %sroothide%s → %srootless%s\n", 
           COLOR_MAGENTA, COLOR_RESET, COLOR_MAGENTA, COLOR_RESET,
           COLOR_MAGENTA, COLOR_RESET, COLOR_MAGENTA, COLOR_RESET);
    printf("\n");
    printf("%sEXAMPLES:%s\n", COLOR_BOLD, COLOR_RESET);
    printf("  %s package.deb rootless%s\n", programName, COLOR_RESET);
    printf("  %s package.deb rootfull roothide%s\n", programName, COLOR_RESET);
    printf("  %s package.deb rootless rootfull%s\n", programName, COLOR_RESET);
    printf("\n");
    printf("%sOUTPUT:%s\n", COLOR_BOLD, COLOR_RESET);
    printf("  Converted .deb will be in the same directory as input\n");
    printf("\n");
}

// ============================================================================
// MARK: - Main Entry Point
// ============================================================================


int main(int argc, const char * argv[]) {
    @autoreleasepool {
        // Start timer
        struct timeval startTime, endTime;
        gettimeofday(&startTime, NULL);
        
        // Check for help flag
        if (argc == 2 && (strcmp(argv[1], "-h") == 0 || strcmp(argv[1], "--help") == 0)) {
            showUsage(argv[0]);
            return 0;
        }
        
        // Argument validation - support both 2 and 3 argument formats
        if (argc < 3 || argc > 4) {
            showUsage(argv[0]);
            return ConverterErrorValidation;
        }
        
        NSString *inputPath = [NSString stringWithUTF8String:argv[1]];
        ConversionType sourceType = ConversionTypeRootfull;  // Will be auto-detected
        ConversionType targetType;
        BOOL autoDetectSource = NO;
        
        // Parse arguments
        if (argc == 3) {
            // Format: convert <input> <target>
            // Auto-detect source type
            autoDetectSource = YES;
            NSString *targetTypeStr = [NSString stringWithUTF8String:argv[2]];
            
            if ([targetTypeStr isEqualToString:@"rootfull"]) {
                targetType = ConversionTypeRootfull;
            } else if ([targetTypeStr isEqualToString:@"rootless"]) {
                targetType = ConversionTypeRootless;
            } else if ([targetTypeStr isEqualToString:@"roothide"]) {
                targetType = ConversionTypeRoothide;
            } else {
                fprintf(stderr, "Error: Invalid target type '%s'. Must be 'rootfull', 'rootless', or 'roothide'\n", argv[2]);
                showUsage(argv[0]);
                return ConverterErrorValidation;
            }
        } else {
            // Format: convert <input> <source> <target>
            // Explicit source and target types
            NSString *sourceTypeStr = [NSString stringWithUTF8String:argv[2]];
            NSString *targetTypeStr = [NSString stringWithUTF8String:argv[3]];
            
            if ([sourceTypeStr isEqualToString:@"rootfull"]) {
                sourceType = ConversionTypeRootfull;
            } else if ([sourceTypeStr isEqualToString:@"rootless"]) {
                sourceType = ConversionTypeRootless;
            } else if ([sourceTypeStr isEqualToString:@"roothide"]) {
                sourceType = ConversionTypeRoothide;
            } else {
                fprintf(stderr, "Error: Invalid source type '%s'. Must be 'rootfull', 'rootless', or 'roothide'\n", argv[2]);
                showUsage(argv[0]);
                return ConverterErrorValidation;
            }
            
            if ([targetTypeStr isEqualToString:@"rootfull"]) {
                targetType = ConversionTypeRootfull;
            } else if ([targetTypeStr isEqualToString:@"rootless"]) {
                targetType = ConversionTypeRootless;
            } else if ([targetTypeStr isEqualToString:@"roothide"]) {
                targetType = ConversionTypeRoothide;
            } else {
                fprintf(stderr, "Error: Invalid target type '%s'. Must be 'rootfull', 'rootless', or 'roothide'\n", argv[3]);
                showUsage(argv[0]);
                return ConverterErrorValidation;
            }
        }
        
        // Verify input file exists
        if (![[NSFileManager defaultManager] fileExistsAtPath:inputPath]) {
            fprintf(stderr, "Error: Input file does not exist: %s\n", argv[1]);
            return ConverterErrorValidation;
        }
        
        // Verify input is a .deb file
        if (![inputPath.pathExtension isEqualToString:@"deb"]) {
            fprintf(stderr, "Error: Input file must have .deb extension\n");
            return ConverterErrorValidation;
        }
        
        printf("\n");
        printf("%s╔═══════════════════════════════════════════════════════════╗%s\n", COLOR_CYAN, COLOR_RESET);
        printf("%s║          Debian Package Converter - 6-Way Support           ║%s\n", COLOR_CYAN, COLOR_RESET);
        printf("%s╚═══════════════════════════════════════════════════════════╝%s\n", COLOR_CYAN, COLOR_RESET);
        printf("\n");
        
        LogInfo("Input: %@", inputPath);
        if (autoDetectSource) {
            LogInfo("Source Type: Auto-detect");
        } else {
            LogInfo("Source Type: %@", getTypeName(sourceType));
        }
        LogInfo("Target Type: %@", getTypeName(targetType));
        
        // Detect and log environment
        BOOL isRootEnvironment = (geteuid() == 0);
        LogInfo("Environment: %@", isRootEnvironment ? @"Root" : @"Non-root");
        printf("\n");
        
        // Create conversion context
        ConversionContext *context = [[ConversionContext alloc] init];
        context.inputDebPath = inputPath;
        context.sourceType = sourceType;  // Will be updated after extraction if auto-detect
        context.targetType = targetType;
        
        // Create temporary directories - smart selection based on environment
        NSFileManager *fm = [NSFileManager defaultManager];
        NSString *tempBase = nil;
        
        // Build candidate paths based on environment
        NSMutableArray *candidatePaths = [NSMutableArray array];
        
        if (isRootEnvironment) {
            // Root environment - prefer system locations with most space
            [candidatePaths addObject:@"/var/tmp"];
            [candidatePaths addObject:@"/private/var/tmp"];
            [candidatePaths addObject:NSTemporaryDirectory()];
        } else {
            // Non-root environment - prefer user-accessible locations
            // System temp (may work in some non-root setups)
            [candidatePaths addObject:NSTemporaryDirectory()];
            
            // Same directory as input file (last resort)
            NSString *inputDir = [inputPath stringByDeletingLastPathComponent];
            if (inputDir && inputDir.length > 0) {
                [candidatePaths addObject:inputDir];
            }
        }
        
        // Find first writable location with enough space
        unsigned long long debSize = [PackageExtractor fileSizeAtPath:inputPath];
        unsigned long long requiredSpace = debSize * 3;
        
        for (NSString *candidate in candidatePaths) {
            // Skip nil paths
            if (!candidate || candidate.length == 0) continue;
            
            // Check if path exists or can be created
            BOOL isDir = NO;
            if ([fm fileExistsAtPath:candidate isDirectory:&isDir]) {
                if (!isDir) continue; // Not a directory
            } else {
                // Try to create it
                NSError *createError = nil;
                if (![fm createDirectoryAtPath:candidate 
                   withIntermediateDirectories:YES 
                                    attributes:nil 
                                         error:&createError]) {
                    LogWarning("Cannot create directory %@: %@", candidate, createError.localizedDescription);
                    continue; // Can't create, try next
                }
            }
            
            // IMPORTANT: Test actual write permissions by creating test subdirectory and file
            // This simulates what dpkg-deb will do
            NSString *testDir = [candidate stringByAppendingPathComponent:[NSString stringWithFormat:@".test_%d", getpid()]];
            NSString *testSubDir = [testDir stringByAppendingPathComponent:@"subdir"];
            NSString *testFile = [testSubDir stringByAppendingPathComponent:@"testfile"];
            
            NSError *testError = nil;
            
            // Try to create subdirectory structure
            if (![fm createDirectoryAtPath:testSubDir 
               withIntermediateDirectories:YES 
                                attributes:nil 
                                     error:&testError]) {
                LogWarning("Cannot create subdirectory in %@: %@", candidate, testError.localizedDescription);
                [fm removeItemAtPath:testDir error:nil];
                continue;
            }
            
            // Try to write file in subdirectory
            BOOL canWrite = [@"test" writeToFile:testFile 
                                      atomically:YES 
                                        encoding:NSUTF8StringEncoding 
                                           error:&testError];
            
            // Clean up test directory
            [fm removeItemAtPath:testDir error:nil];
            
            if (!canWrite) {
                LogWarning("Cannot write files in %@: %@", candidate, testError.localizedDescription);
                continue;
            }
            
            // Check available space
            unsigned long long availableSpace = [PackageExtractor availableDiskSpaceAtPath:candidate];
            if (availableSpace < requiredSpace) {
                LogWarning("Skipping %@ - insufficient space (need %.2f MB, have %.2f MB)", 
                      candidate, 
                      requiredSpace / 1024.0 / 1024.0,
                      availableSpace / 1024.0 / 1024.0);
                continue;
            }
            
            // Found suitable location
            tempBase = candidate;
            LogStep("Selected temporary directory: %@", tempBase);
            break;
        }
        
        if (!tempBase) {
            fprintf(stderr, "Error: Could not find writable temporary directory with sufficient space\n");
            fprintf(stderr, "Required: %.2f MB for extraction and conversion\n", requiredSpace / 1024.0 / 1024.0);
            return ConverterErrorFileSystem;
        }
        
        // Create unique subdirectory for this conversion
        NSString *conversionDir = [tempBase stringByAppendingPathComponent:
                                  [NSString stringWithFormat:@"convert_%@", [[NSUUID UUID] UUIDString]]];
        
        context.oldTempDir = [conversionDir stringByAppendingPathComponent:@"extracted"];
        context.restructuredTempDir = [conversionDir stringByAppendingPathComponent:@"rootless"];
        
        NSError *error = nil;
        
        // Use appropriate permissions based on environment
        // Root: 0755 (standard), Non-root: 0700 (user only)
        mode_t permissions = isRootEnvironment ? 0755 : 0700;
        NSDictionary *attributes = @{NSFilePosixPermissions: @(permissions)};
        
        if (![fm createDirectoryAtPath:context.oldTempDir 
           withIntermediateDirectories:YES 
                            attributes:attributes 
                                 error:&error]) {
            fprintf(stderr, "Error: Failed to create extraction directory: %s\n", error.localizedDescription.UTF8String);
            return ConverterErrorFileSystem;
        }
        
        if (![fm createDirectoryAtPath:context.restructuredTempDir 
           withIntermediateDirectories:YES 
                            attributes:attributes 
                                 error:&error]) {
            fprintf(stderr, "Error: Failed to create rootless directory: %s\n", error.localizedDescription.UTF8String);
            [fm removeItemAtPath:conversionDir error:nil];
            return ConverterErrorFileSystem;
        }
        
        // Verify we can actually write to these directories
        NSString *testFile = [context.oldTempDir stringByAppendingPathComponent:@".write_test"];
        if (![@"test" writeToFile:testFile atomically:YES encoding:NSUTF8StringEncoding error:&error]) {
            fprintf(stderr, "Error: Cannot write to extraction directory: %s\n", error.localizedDescription.UTF8String);
            fprintf(stderr, "Directory: %s\n", context.oldTempDir.UTF8String);
            [fm removeItemAtPath:conversionDir error:nil];
            return ConverterErrorFileSystem;
        }
        [fm removeItemAtPath:testFile error:nil];
        
        NSLog(@"Using temporary directory: %@", conversionDir);
        
        // Setup cleanup block - remove entire conversion directory
        __block BOOL cleanupExecuted = NO;
        void (^cleanup)(void) = ^{
            if (cleanupExecuted) return;
            cleanupExecuted = YES;
            
            NSFileManager *fileManager = [NSFileManager defaultManager];
            // Remove parent conversion directory (contains both old and restructured)
            NSString *parentDir = [context.oldTempDir stringByDeletingLastPathComponent];
            if ([fileManager fileExistsAtPath:parentDir]) {
                LogStep("Cleaning up temporary files...");
                [fileManager removeItemAtPath:parentDir error:nil];
            }
        };
        
        // Register cleanup for exit
        atexit_b(cleanup);
        
        // Step 1: Validate required tools
        LogStep("Step 1/7: Validating required tools...");
        NSArray *requiredTools = @[@"dpkg-deb", @"file", @"otool", @"install_name_tool", @"ldid"];
        if (![ToolResolver validateRequiredTools:requiredTools error:&error]) {
            LogError("Tool validation failed: %s", error.localizedDescription.UTF8String);
            cleanup();
            return ConverterErrorValidation;
        }
        LogSuccess("All required tools found");
        printf("\n");
        
        // Step 2: Extract .deb package
        LogStep("Step 2/7: Extracting package...");
        if (![PackageExtractor extractDebAtPath:inputPath toDirectory:context.oldTempDir error:&error]) {
            LogError("Extraction failed: %s", error.localizedDescription.UTF8String);
            cleanup();
            return ConverterErrorExtraction;
        }
        LogSuccess("Package extracted successfully");
        printf("\n");
        
        // Step 3: Auto-detect source type if needed
        if (autoDetectSource) {
            LogStep("Step 3/7: Detecting source type...");
            context.sourceType = [PackageExtractor detectPackageType:context.oldTempDir];
            LogSuccess("Detected source type: %@", getTypeName(context.sourceType));
            printf("\n");
        }
        
        // Step 4: Check if source and target are the same
        if (context.sourceType == context.targetType) {
            LogWarning("Package is already in %@ format. No conversion needed.", getTypeName(context.targetType));
            cleanup();
            return 0;
        }
        
        // Step 5: Create layout (convert from source to target)
        LogStep("Step 4/7: Converting from %@ to %@ layout...", getTypeName(context.sourceType), getTypeName(context.targetType));
        if (![PackageRestructurer createLayout:context.oldTempDir 
                                       newPath:context.restructuredTempDir 
                                    sourceType:context.sourceType
                                    targetType:context.targetType
                                         error:&error]) {
            LogError("Layout creation failed: %s", error.localizedDescription.UTF8String);
            cleanup();
            return ConverterErrorFileSystem;
        }
        LogSuccess("%@ layout created successfully", getTypeName(context.targetType));
        printf("\n");
        
        // Step 6: Patch all files
        LogStep("Step 5/7: Patching files (%@ → %@)...", getTypeName(context.sourceType), getTypeName(context.targetType));
        if (![BinaryPatcher patchAllFilesInDirectory:context.restructuredTempDir 
                                          sourceType:context.sourceType
                                          targetType:context.targetType
                                               error:&error]) {
            LogError("Patching failed: %s", error.localizedDescription.UTF8String);
            cleanup();
            return ConverterErrorPatching;
        }
        printf("\n");
        
        // Step 7: Build output .deb
        LogStep("Step 6/7: Building output package...");
        NSString *outputDir = [inputPath stringByDeletingLastPathComponent];
        if (outputDir.length == 0) {
            outputDir = [[NSFileManager defaultManager] currentDirectoryPath];
        }
        
        NSString *outputPath = [PackageRebuilder buildDebFromDirectory:context.restructuredTempDir 
                                                            outputPath:outputDir 
                                                                 error:&error];
        if (!outputPath) {
            LogError("Package build failed: %s", error.localizedDescription.UTF8String);
            cleanup();
            return ConverterErrorRebuild;
        }
        
        context.outputDebPath = outputPath;
        LogSuccess("Output package created: %@", outputPath.lastPathComponent);
        printf("\n");
        
        // Step 8: Rebuild trustcache (only for rootless/roothide targets)
        if (context.targetType != ConversionTypeRootfull) {
            LogStep("Step 7/7: Rebuilding trustcache...");
            [PackageRebuilder rebuildTrustcache];
            printf("\n");
        }
        
        // Step 9: Cleanup
        cleanup();
        
        // Calculate elapsed time
        gettimeofday(&endTime, NULL);
        double elapsedSeconds = (endTime.tv_sec - startTime.tv_sec) + 
                               (endTime.tv_usec - startTime.tv_usec) / 1000000.0;
        
        // Get file sizes for comparison
        unsigned long long inputSize = [PackageExtractor fileSizeAtPath:inputPath];
        unsigned long long outputSize = [PackageExtractor fileSizeAtPath:outputPath];
        double inputSizeMB = inputSize / 1024.0 / 1024.0;
        double outputSizeMB = outputSize / 1024.0 / 1024.0;
        double sizeChangePercent = ((double)outputSize - (double)inputSize) / (double)inputSize * 100.0;
        
        // Success summary
        printf("\n");
        printf("%s╔═══════════════════════════════════════════════════════════╗%s\n", COLOR_GREEN, COLOR_RESET);
        printf("%s║                  Conversion Successful!                      ║%s\n", COLOR_GREEN, COLOR_RESET);
        printf("%s╚═══════════════════════════════════════════════════════════╝%s\n", COLOR_GREEN, COLOR_RESET);
        printf("\n");
        LogSuccess("Conversion: %@ → %@", getTypeName(context.sourceType), getTypeName(context.targetType));
        LogSuccess("Output: %@", outputPath.lastPathComponent);
        LogSuccess("Input Size: %.2f MB (%llu bytes)", inputSizeMB, inputSize);
        LogSuccess("Output Size: %.2f MB (%llu bytes)", outputSizeMB, outputSize);
        if (sizeChangePercent > 0) {
            LogInfo("Size Change: +%.1f%%", sizeChangePercent);
        } else if (sizeChangePercent < 0) {
            LogSuccess("Size Change: %.1f%%", sizeChangePercent);
        } else {
            LogSuccess("Size Change: 0%%");
        }
        LogSuccess("Time: %.2f seconds", elapsedSeconds);
        printf("\n");
        
        return 0;
    }
}
