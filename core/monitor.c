#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/inotify.h>
#include <unistd.h>

#define DECOY_DIR   "./decoy/files"
#define ALERT_LOG   "./logs/alerts.log"
#define THRESHOLD   3
#define TIME_WINDOW 5

int change_count = 0;
time_t first_change_time = 0;

void write_alert(const char *filename) {
    FILE *log = fopen(ALERT_LOG, "a");
    if (!log) return;
    time_t now = time(NULL);
    char *ts = ctime(&now);
    ts[strlen(ts)-1] = '\0';
    fprintf(log, "ALERT|%s|%s\n", ts, filename);
    fflush(log);
    fclose(log);
    printf("[ALERT] RANSOMWARE DETECTED! File: %s\n", filename);
}

void write_event(const char *filename) {
    FILE *log = fopen(ALERT_LOG, "a");
    if (!log) return;
    time_t now = time(NULL);
    char *ts = ctime(&now);
    ts[strlen(ts)-1] = '\0';
    fprintf(log, "EVENT|%s|%s\n", ts, filename);
    fflush(log);
    fclose(log);
}

int main() {
    printf("[MONITOR] Starting ransomware detector...\n");
    printf("[MONITOR] Watching: %s\n", DECOY_DIR);

    FILE *log = fopen(ALERT_LOG, "w");
    if (log) { fprintf(log, "START|Monitor started\n"); fclose(log); }

    int fd = inotify_init();
    if (fd < 0) { perror("inotify_init failed"); return 1; }

    int wd = inotify_add_watch(fd, DECOY_DIR,
             IN_MODIFY | IN_CREATE | IN_CLOSE_WRITE);
    if (wd < 0) {
        perror("inotify_add_watch failed");
        printf("Make sure %s exists!\n", DECOY_DIR);
        return 1;
    }

    printf("[MONITOR] Watching for suspicious activity...\n");

    char buffer[4096];
    while (1) {
        int length = read(fd, buffer, sizeof(buffer));
        if (length < 0) break;

        int i = 0;
        while (i < length) {
            struct inotify_event *event =
                (struct inotify_event *)&buffer[i];

            if (event->len > 0) {
                printf("[EVENT] File changed: %s\n", event->name);
                write_event(event->name);

                time_t now = time(NULL);
                if (change_count == 0) first_change_time = now;

                if (difftime(now, first_change_time) <= TIME_WINDOW) {
                    change_count++;
                    printf("[MONITOR] Count: %d/%d\n",
                           change_count, THRESHOLD);
                    if (change_count >= THRESHOLD) {
                        write_alert(event->name);
                        change_count = 0;
                        first_change_time = 0;
                    }
                } else {
                    change_count = 1;
                    first_change_time = now;
                }
            }
            i += sizeof(struct inotify_event) + event->len;
        }
    }

    inotify_rm_watch(fd, wd);
    close(fd);
    return 0;
}
