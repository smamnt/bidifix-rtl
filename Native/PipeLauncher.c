#include "PipeLauncher.h"

#include <errno.h>
#include <fcntl.h>
#include <spawn.h>
#include <stdlib.h>
#include <unistd.h>

extern char **environ;

static int duplicate_above_stdio(int fd) {
    return fcntl(fd, F_DUPFD_CLOEXEC, 10);
}

int32_t bidifix_spawn_chatgpt(
    const char *executable_path,
    pid_t *child_pid,
    int32_t *parent_write_fd,
    int32_t *parent_read_fd
) {
    if (!executable_path || !child_pid || !parent_write_fd || !parent_read_fd) {
        return EINVAL;
    }

    int command_pipe[2] = {-1, -1};
    int response_pipe[2] = {-1, -1};
    int command_read = -1;
    int command_write = -1;
    int response_read = -1;
    int response_write = -1;
    posix_spawn_file_actions_t actions;
    int actions_initialized = 0;
    int result = 0;

    if (pipe(command_pipe) != 0 || pipe(response_pipe) != 0) {
        result = errno;
        goto cleanup;
    }

    command_read = duplicate_above_stdio(command_pipe[0]);
    command_write = duplicate_above_stdio(command_pipe[1]);
    response_read = duplicate_above_stdio(response_pipe[0]);
    response_write = duplicate_above_stdio(response_pipe[1]);
    if (command_read < 0 || command_write < 0 || response_read < 0 || response_write < 0) {
        result = errno;
        goto cleanup;
    }

    close(command_pipe[0]); command_pipe[0] = -1;
    close(command_pipe[1]); command_pipe[1] = -1;
    close(response_pipe[0]); response_pipe[0] = -1;
    close(response_pipe[1]); response_pipe[1] = -1;

    result = posix_spawn_file_actions_init(&actions);
    if (result != 0) goto cleanup;
    actions_initialized = 1;

    // Chromium's POSIX pipe protocol is intentionally fixed to fd 3 and fd 4.
    if ((result = posix_spawn_file_actions_adddup2(&actions, command_read, 3)) != 0 ||
        (result = posix_spawn_file_actions_adddup2(&actions, response_write, 4)) != 0 ||
        (result = posix_spawn_file_actions_addclose(&actions, command_read)) != 0 ||
        (result = posix_spawn_file_actions_addclose(&actions, command_write)) != 0 ||
        (result = posix_spawn_file_actions_addclose(&actions, response_read)) != 0 ||
        (result = posix_spawn_file_actions_addclose(&actions, response_write)) != 0) {
        goto cleanup;
    }

    char *const arguments[] = {
        (char *)executable_path,
        (char *)"--remote-debugging-pipe",
        NULL
    };

    result = posix_spawn(child_pid, executable_path, &actions, NULL, arguments, environ);
    if (result == 0) {
        *parent_write_fd = command_write;
        *parent_read_fd = response_read;
        command_write = -1;
        response_read = -1;
    }

cleanup:
    if (actions_initialized) posix_spawn_file_actions_destroy(&actions);
    if (command_pipe[0] >= 0) close(command_pipe[0]);
    if (command_pipe[1] >= 0) close(command_pipe[1]);
    if (response_pipe[0] >= 0) close(response_pipe[0]);
    if (response_pipe[1] >= 0) close(response_pipe[1]);
    if (command_read >= 0) close(command_read);
    if (command_write >= 0) close(command_write);
    if (response_read >= 0) close(response_read);
    if (response_write >= 0) close(response_write);
    return (int32_t)result;
}
