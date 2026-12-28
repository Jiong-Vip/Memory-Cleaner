// 滚 (Gun): tap icon -> kill background user-app processes -> notify -> exit.
// No UI beyond a black launch screen; designed to feel invisible.
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#import <spawn.h>
#import <sys/sysctl.h>
#import <sys/wait.h>
#import <signal.h>
#import <errno.h>

#define PROC_PIDTASKINFO 4
struct proc_taskinfo {
    uint64_t pti_virtual_size;
    uint64_t pti_resident_size;
    uint64_t pti_total_user;
    uint64_t pti_total_system;
    uint64_t pti_threads_user;
    uint64_t pti_threads_system;
    int32_t pti_policy;
    int32_t pti_faults;
    int32_t pti_pageins;
    int32_t pti_cow_faults;
    int32_t pti_messages_sent;
    int32_t pti_messages_received;
    int32_t pti_messages_mach;
    int32_t pti_csw;
    int32_t pti_threadnum;
    int32_t pti_numrunning;
    int32_t pti_priority;
};
extern int proc_pidinfo(int pid, int flavor, uint64_t arg, void *buffer, int buffersize);
extern int proc_pidpath(int pid, void *buffer, uint32_t buffersize);

#define POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE 1
extern int posix_spawnattr_set_persona_np(const posix_spawnattr_t *attr, uid_t personaId, uint32_t flags);
extern int posix_spawnattr_set_persona_uid_np(const posix_spawnattr_t *attr, uid_t uid);
extern int posix_spawnattr_set_persona_gid_np(const posix_spawnattr_t *attr, uid_t gid);

static int spawnHelperKill(NSArray<NSNumber *> *pids) {
    NSString *helperPath = [[NSBundle mainBundle].bundlePath
        stringByAppendingPathComponent:@"gunhelper"];
    NSMutableArray<NSString *> *args = [NSMutableArray arrayWithObjects:@"gunhelper", @"kill", nil];
    for (NSNumber *pid in pids) [args addObject:pid.stringValue];
    char **argv = calloc(args.count + 1, sizeof(char *));
    for (NSUInteger i = 0; i < args.count; i++) argv[i] = strdup(args[i].UTF8String);
    posix_spawnattr_t attr;
    posix_spawnattr_init(&attr);
    posix_spawnattr_set_persona_np(&attr, 99, POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE);
    posix_spawnattr_set_persona_uid_np(&attr, 0);
    posix_spawnattr_set_persona_gid_np(&attr, 0);
    pid_t pid = 0;
    int err = posix_spawn(&pid, helperPath.UTF8String, NULL, &attr, argv, NULL);
    posix_spawnattr_destroy(&attr);
    for (NSUInteger i = 0; i < args.count; i++) free(argv[i]);
    free(argv);
    if (err != 0 || pid <= 0) return -1;
    int status = 0;
    while (waitpid(pid, &status, 0) == -1 && errno == EINTR) {}
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

// Returns @[appCount, freedBytes]
static NSArray<NSNumber *> *cleanBackgroundApps(void) {
    // User app bundle paths via LSApplicationWorkspace (dynamic, private).
    NSMutableArray<NSString *> *bundlePaths = [NSMutableArray array];
    Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
    id ws = [wsClass performSelector:@selector(defaultWorkspace)];
    NSArray *apps = [ws performSelector:@selector(allApplications)];
    NSString *ownID = [NSBundle mainBundle].bundleIdentifier;
    for (id proxy in apps) {
        NSString *type = [proxy performSelector:@selector(applicationType)];
        NSString *bundleID = [proxy performSelector:@selector(bundleIdentifier)];
        if (![type isEqualToString:@"User"] || [bundleID isEqualToString:ownID]) continue;
        NSURL *url = [proxy performSelector:@selector(bundleURL)];
        if (url.path) [bundlePaths addObject:url.path];
    }
    [bundlePaths sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        return [@(b.length) compare:@(a.length)];
    }];

    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0};
    size_t size = 0;
    if (sysctl(mib, 4, NULL, &size, NULL, 0) != 0 || size == 0) return @[@0, @0];
    size += size / 8;
    struct kinfo_proc *procs = malloc(size);
    if (!procs) return @[@0, @0];
    if (sysctl(mib, 4, procs, &size, NULL, 0) != 0) { free(procs); return @[@0, @0]; }

    NSMutableArray<NSNumber *> *pids = [NSMutableArray array];
    NSMutableSet<NSString *> *hitApps = [NSMutableSet set];
    uint64_t freed = 0;
    pid_t selfPid = getpid();
    size_t count = size / sizeof(struct kinfo_proc);
    for (size_t i = 0; i < count; i++) {
        pid_t pid = procs[i].kp_proc.p_pid;
        if (pid <= 1 || pid == selfPid) continue;
        char pathBuf[4096] = {0};
        if (proc_pidpath(pid, pathBuf, sizeof(pathBuf)) <= 0) continue;
        NSString *path = [NSString stringWithUTF8String:pathBuf];
        for (NSString *bundle in bundlePaths) {
            if ([path hasPrefix:bundle]) {
                [pids addObject:@(pid)];
                [hitApps addObject:bundle];
                struct proc_taskinfo info;
                if (proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, sizeof(info)) == sizeof(info)) {
                    freed += info.pti_resident_size;
                }
                break;
            }
        }
    }
    free(procs);
    if (pids.count == 0) return @[@0, @0];
    if (spawnHelperKill(pids) < 0) {
        for (NSNumber *pid in pids) kill(pid.intValue, SIGTERM);
    }
    return @[@(hitApps.count), @(freed)];
}

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation AppDelegate
- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.backgroundColor = [UIColor blackColor];
    self.window.rootViewController = [UIViewController new];
    self.window.rootViewController.view.backgroundColor = [UIColor blackColor];
    [self.window makeKeyAndVisible];

    UNUserNotificationCenter *center = [UNUserNotificationCenter currentNotificationCenter];
    [center getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *settings) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (settings.authorizationStatus == UNAuthorizationStatusNotDetermined) {
                [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert
                                      completionHandler:^(BOOL granted, NSError *error) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        [self runAndExitNotify:granted];
                    });
                }];
            } else {
                [self runAndExitNotify:settings.authorizationStatus == UNAuthorizationStatusAuthorized];
            }
        });
    }];
    return YES;
}

- (void)runAndExitNotify:(BOOL)notify {
    NSArray<NSNumber *> *result = cleanBackgroundApps();
    if (!notify) exit(0);
    NSUInteger appCount = result[0].unsignedIntegerValue;
    double mb = result[1].doubleValue / 1048576.0;
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = @"滚";
    content.body = appCount > 0
        ? [NSString stringWithFormat:@"已清理 %lu 个后台应用 · 释放约 %.0f MB",
           (unsigned long)appCount, mb]
        : @"后台很干净，无需清理";
    UNNotificationRequest *request = [UNNotificationRequest
        requestWithIdentifier:@"gun-clean"
                      content:content
                      trigger:[UNTimeIntervalNotificationTrigger
                               triggerWithTimeInterval:0.1 repeats:NO]];
    [[UNUserNotificationCenter currentNotificationCenter]
        addNotificationRequest:request
         withCompletionHandler:^(NSError *error) {
             dispatch_async(dispatch_get_main_queue(), ^{ exit(0); });
         }];
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
