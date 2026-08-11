#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int command_id(const char *json) {
    const char *id = strstr(json, "\"id\":");
    return id ? atoi(id + 5) : 0;
}

static void reply(const char *json) {
    write(4, json, strlen(json));
    write(4, "\0", 1);
}

int main(void) {
    char message[262144];
    size_t length = 0;
    char byte;
    while (read(3, &byte, 1) == 1) {
        if (byte != '\0' && length + 1 < sizeof(message)) {
            message[length++] = byte;
            continue;
        }
        message[length] = '\0';
        int id = command_id(message);
        char response[2048];
        if (strstr(message, "Target.getTargets")) {
            snprintf(response, sizeof(response),
                "{\"id\":%d,\"result\":{\"targetInfos\":[{\"targetId\":\"test-page\",\"type\":\"page\",\"url\":\"app://-/index.html\"},{\"targetId\":\"aux-page\",\"type\":\"page\",\"url\":\"app://-/aux.html\"},{\"targetId\":\"untrusted-browser-tab\",\"type\":\"page\",\"url\":\"https://example.test\"}]}}", id);
        } else if (strstr(message, "Target.attachToTarget")) {
            snprintf(response, sizeof(response),
                "{\"id\":%d,\"result\":{\"sessionId\":\"%s\"}}", id,
                strstr(message, "aux-page") ? "aux-session" : "test-session");
        } else if (strstr(message, "document.readyState")) {
            snprintf(response, sizeof(response),
                "{\"id\":%d,\"result\":{\"result\":{\"type\":\"object\",\"value\":{\"ready\":true,\"documentComplete\":true,\"visible\":true,\"sized\":true,\"hasInterface\":true,\"loadingCount\":0,\"geometricPlaceholderCount\":0}}}}", id);
        } else {
            snprintf(response, sizeof(response), "{\"id\":%d,\"result\":{}}", id);
        }
        reply(response);
        length = 0;
    }
    return 0;
}
