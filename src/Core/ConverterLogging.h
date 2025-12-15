//
//  ConverterLogging.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>

// ============================================================================
// MARK: - ANSI Color Codes
// ============================================================================

#define COLOR_RESET       "\033[0m"
#define COLOR_RED         "\033[31m"
#define COLOR_GREEN       "\033[32m"
#define COLOR_YELLOW      "\033[33m"
#define COLOR_BLUE        "\033[34m"
#define COLOR_MAGENTA     "\033[35m"
#define COLOR_CYAN        "\033[36m"
#define COLOR_WHITE       "\033[37m"
#define COLOR_BOLD        "\033[1m"
#define COLOR_DIM         "\033[2m"
#define COLOR_BRIGHT_RED  "\033[91m"
#define COLOR_BRIGHT_GREEN "\033[92m"
#define COLOR_BRIGHT_YELLOW "\033[93m"
#define COLOR_BRIGHT_BLUE "\033[94m"
#define COLOR_BRIGHT_MAGENTA "\033[95m"
#define COLOR_BRIGHT_CYAN "\033[96m"
#define COLOR_ORANGE      "\033[38;5;208m"
#define COLOR_PURPLE      "\033[38;5;141m"

// ============================================================================
// MARK: - Logging Macros
// ============================================================================

#define LogInfo(fmt, ...)       NSLog(@"%s" fmt "%s", COLOR_CYAN, ##__VA_ARGS__, COLOR_RESET)
#define LogSuccess(fmt, ...)    NSLog(@"%s✓ " fmt "%s", COLOR_BRIGHT_GREEN, ##__VA_ARGS__, COLOR_RESET)
#define LogWarning(fmt, ...)    NSLog(@"%s⚠ " fmt "%s", COLOR_YELLOW, ##__VA_ARGS__, COLOR_RESET)
#define LogError(fmt, ...)      NSLog(@"%s✗ " fmt "%s", COLOR_BRIGHT_RED, ##__VA_ARGS__, COLOR_RESET)
#define LogStep(fmt, ...)       NSLog(@"%s▸ " fmt "%s", COLOR_BRIGHT_BLUE, ##__VA_ARGS__, COLOR_RESET)
#define LogDebug(fmt, ...)      NSLog(@"%s⋯ " fmt "%s", COLOR_DIM, ##__VA_ARGS__, COLOR_RESET)
#define LogProgress(fmt, ...)   NSLog(@"%s◆ " fmt "%s", COLOR_BRIGHT_CYAN, ##__VA_ARGS__, COLOR_RESET)
#define LogDetail(fmt, ...)     NSLog(@"%s  → " fmt "%s", COLOR_MAGENTA, ##__VA_ARGS__, COLOR_RESET)
#define LogFile(fmt, ...)       NSLog(@"%s  📄 " fmt "%s", COLOR_PURPLE, ##__VA_ARGS__, COLOR_RESET)
#define LogPerf(fmt, ...)       NSLog(@"%s⚡ " fmt "%s", COLOR_ORANGE, ##__VA_ARGS__, COLOR_RESET)
