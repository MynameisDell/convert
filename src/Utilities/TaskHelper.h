//
//  TaskHelper.h
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import <Foundation/Foundation.h>

@interface TaskHelper : NSObject

// Execute command and return output
+ (NSString *)executeCommand:(NSString *)command 
                   arguments:(NSArray<NSString *> *)arguments 
                       error:(NSError **)error;

// Execute command silently (return success/failure)
+ (BOOL)executeCommandSilently:(NSString *)command 
                     arguments:(NSArray<NSString *> *)arguments;

// Execute command and get exit code
+ (int)executeCommand:(NSString *)command 
            arguments:(NSArray<NSString *> *)arguments 
               output:(NSString **)output 
                error:(NSString **)errorOutput;

@end
