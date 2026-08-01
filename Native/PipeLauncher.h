#ifndef BIDIFIX_PIPE_LAUNCHER_H
#define BIDIFIX_PIPE_LAUNCHER_H

#include <stdint.h>
#include <sys/types.h>

/// Launches ChatGPT with Chromium's private DevTools pipe.
/// The child reads commands from fd 3 and writes replies to fd 4.
/// Returns 0 on success or an errno/posix_spawn error code on failure.
int32_t bidifix_spawn_chatgpt(
    const char *executable_path,
    pid_t *child_pid,
    int32_t *parent_write_fd,
    int32_t *parent_read_fd
);

#endif
