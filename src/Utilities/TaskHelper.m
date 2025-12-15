//
//  TaskHelper.m
//  Rootless Debian Package Converter
//
//  Created by Dell on 2025-12-13.
//  Copyright © 2025 Dell. All rights reserved.
//

#import "TaskHelper.h"
#import <spawn.h>
#import <sys/wait.h>

extern char **environ;

@implementation TaskHelper

+ (NSString *)executeCommand:(NSString *)command 
                   arguments:(NSArray<NSString *> *)arguments 
                       error:(NSError **)error {
    NSString *output = nil;
    NSString *errorOutput = nil;
    
    int exitCode = [self executeCommand:command 
                              arguments:arguments 
                                 output:&output 
                                  error:&errorOutput];
    
    if (exitCode != 0 && error) {
        *error = [NSError errorWithDomain:@"TaskHelperError" 
                                     code:exitCode 
                                 userInfo:@{NSLocalizedDescriptionKey: errorOutput ?: @"Command failed"}];
    }
    
    return output;
}

+ (BOOL)executeCommandSilently:(NSString *)command 
                     arguments:(NSArray<NSString *> *)arguments {
    int exitCode = [self executeCommand:command arguments:arguments output:nil error:nil];
    return exitCode == 0;
}

+ (int)executeCommand:(NSString *)command 
            arguments:(NSArray<NSString *> *)arguments 
               output:(NSString **)output 
                error:(NSString **)errorOutput {
    
    // Create pipes for stdout and stderr
    int outPipe[2];
    int errPipe[2];
    
    if (pipe(outPipe) != 0 || pipe(errPipe) != 0) {
        return -1;
    }
    
    // Build argv array
    NSMutableArray *allArgs = [NSMutableArray arrayWithObject:command.lastPathComponent];
    if (arguments) {
        [allArgs addObjectsFromArray:arguments];
    }
    
    char **argv = malloc(sizeof(char *) * (allArgs.count + 1));
    for (NSUInteger i = 0; i < allArgs.count; i++) {
        argv[i] = strdup([allArgs[i] UTF8String]);
    }
    argv[allArgs.count] = NULL;
    
    // Setup file actions
    posix_spawn_file_actions_t actions;
    posix_spawn_file_actions_init(&actions);
    posix_spawn_file_actions_adddup2(&actions, outPipe[1], STDOUT_FILENO);
    posix_spawn_file_actions_adddup2(&actions, errPipe[1], STDERR_FILENO);
    posix_spawn_file_actions_addclose(&actions, outPipe[0]);
    posix_spawn_file_actions_addclose(&actions, errPipe[0]);
    
    // Spawn process
    pid_t pid;
    int status = posix_spawn(&pid, command.UTF8String, &actions, NULL, argv, environ);
    
    // Close write ends
    close(outPipe[1]);
    close(errPipe[1]);
    
    if (status == 0) {
        // Read output
        if (output) {
            NSMutableData *outData = [NSMutableData data];
            char buffer[4096];
            ssize_t bytesRead;
            while ((bytesRead = read(outPipe[0], buffer, sizeof(buffer))) > 0) {
                [outData appendBytes:buffer length:bytesRead];
            }
            *output = [[NSString alloc] initWithData:outData encoding:NSUTF8StringEncoding];
        }
        
        // Read error
        if (errorOutput) {
            NSMutableData *errData = [NSMutableData data];
            char buffer[4096];
            ssize_t bytesRead;
            while ((bytesRead = read(errPipe[0], buffer, sizeof(buffer))) > 0) {
                [errData appendBytes:buffer length:bytesRead];
            }
            *errorOutput = [[NSString alloc] initWithData:errData encoding:NSUTF8StringEncoding];
        }
        
        // Wait for process
        waitpid(pid, &status, 0);
    }
    
    // Cleanup
    close(outPipe[0]);
    close(errPipe[0]);
    posix_spawn_file_actions_destroy(&actions);
    
    for (NSUInteger i = 0; i < allArgs.count; i++) {
        free(argv[i]);
    }
    free(argv);
    
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

@end
