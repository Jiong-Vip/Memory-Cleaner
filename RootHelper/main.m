// gunhelper: kill the given PIDs as root. Nothing else.
#import <Foundation/Foundation.h>
#import <signal.h>
int main(int argc, char *argv[]) {
    if (argc < 3 || strcmp(argv[1], "kill") != 0) return 2;
    int killed = 0;
    for (int i = 2; i < argc; i++) {
        int pid = atoi(argv[i]);
        if (pid > 1 && kill(pid, SIGTERM) == 0) killed++;
    }
    return killed > 0 ? 0 : 1;
}
