// 滚 (Gun): tap icon -> full-screen image -> clean background apps ->
// show result in-app -> exit. No notification.
#import <UIKit/UIKit.h>
#import <sys/sysctl.h>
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

// All app bundle paths except self and TrollStore itself.
static NSArray<NSString *> *targetBundlePaths(void) {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    Class wsClass = NSClassFromString(@"LSApplicationWorkspace");
    id ws = [wsClass performSelector:@selector(defaultWorkspace)];
    NSArray *apps = [ws performSelector:@selector(allApplications)];
    NSString *ownID = [NSBundle mainBundle].bundleIdentifier;
    for (id proxy in apps) {
        NSString *bundleID = [proxy performSelector:@selector(bundleIdentifier)];
        if ([bundleID isEqualToString:ownID] ||
            [bundleID hasPrefix:@"com.opa334."]) continue;
        NSURL *url = [proxy performSelector:@selector(bundleURL)];
        if (url.path) [paths addObject:url.path];
    }
    [paths sortUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        return [@(b.length) compare:@(a.length)];
    }];
    return paths;
}

// pid -> bundle path for processes belonging to target apps.
static NSDictionary<NSNumber *, NSString *> *targetProcesses(NSArray<NSString *> *bundles,
                                                             uint64_t *residentOut) {
    NSMutableDictionary<NSNumber *, NSString *> *result = [NSMutableDictionary dictionary];
    uint64_t resident = 0;
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0};
    size_t size = 0;
    if (sysctl(mib, 4, NULL, &size, NULL, 0) != 0 || size == 0) {
        if (residentOut) *residentOut = 0;
        return result;
    }
    size += size / 8;
    struct kinfo_proc *procs = malloc(size);
    if (!procs) { if (residentOut) *residentOut = 0; return result; }
    if (sysctl(mib, 4, procs, &size, NULL, 0) != 0) {
        free(procs);
        if (residentOut) *residentOut = 0;
        return result;
    }
    pid_t selfPid = getpid();
    size_t count = size / sizeof(struct kinfo_proc);
    for (size_t i = 0; i < count; i++) {
        pid_t pid = procs[i].kp_proc.p_pid;
        if (pid <= 1 || pid == selfPid) continue;
        char pathBuf[4096] = {0};
        if (proc_pidpath(pid, pathBuf, sizeof(pathBuf)) <= 0) continue;
        NSString *path = [NSString stringWithUTF8String:pathBuf];
        for (NSString *bundle in bundles) {
            if ([path hasPrefix:bundle]) {
                result[@(pid)] = bundle;
                struct proc_taskinfo info;
                if (proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &info, sizeof(info)) == sizeof(info)) {
                    resident += info.pti_resident_size;
                }
                break;
            }
        }
    }
    free(procs);
    if (residentOut) *residentOut = resident;
    return result;
}

// Returns @[appCount, processCount, freedBytes]
static NSArray<NSNumber *> *cleanBackgroundApps(void) {
    NSArray<NSString *> *bundles = targetBundlePaths();
    uint64_t resident = 0;
    NSDictionary<NSNumber *, NSString *> *targets = targetProcesses(bundles, &resident);
    if (targets.count == 0) return @[@0, @0, @0];
    NSSet<NSString *> *hitApps = [NSSet setWithArray:targets.allValues];
    for (NSNumber *pid in targets) kill(pid.intValue, SIGTERM);
    usleep(450000);
    // Recheck: SIGKILL survivors.
    NSDictionary<NSNumber *, NSString *> *survivors = targetProcesses(bundles, NULL);
    for (NSNumber *pid in survivors) {
        if (targets[pid]) kill(pid.intValue, SIGKILL);
    }
    return @[@(hitApps.count), @(targets.count), @(resident)];
}

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation AppDelegate
- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.backgroundColor = [UIColor blackColor];
    UIViewController *vc = [UIViewController new];
    vc.view.backgroundColor = [UIColor blackColor];

    UIImageView *bg = [[UIImageView alloc] initWithFrame:vc.view.bounds];
    bg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    bg.contentMode = UIViewContentModeScaleAspectFill;
    bg.clipsToBounds = YES;
    NSString *bgPath = [[NSBundle mainBundle] pathForResource:@"background" ofType:@"jpg"];
    if (bgPath) bg.image = [UIImage imageWithContentsOfFile:bgPath];
    [vc.view addSubview:bg];

    CGFloat w = vc.view.bounds.size.width;
    CGFloat h = vc.view.bounds.size.height;
    UIView *shade = [[UIView alloc] initWithFrame:CGRectMake(0, h - 220, w, 220)];
    shade.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    CAGradientLayer *grad = [CAGradientLayer layer];
    grad.frame = shade.bounds;
    grad.colors = @[(id)[UIColor clearColor].CGColor,
                    (id)[UIColor colorWithWhite:0 alpha:0.75].CGColor];
    [shade.layer addSublayer:grad];
    [vc.view addSubview:shade];

    self.spinner = [[UIActivityIndicatorView alloc]
        initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.color = [UIColor whiteColor];
    self.spinner.center = CGPointMake(w / 2, h - 150);
    self.spinner.autoresizingMask = UIViewAutoresizingFlexibleTopMargin |
        UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [self.spinner startAnimating];
    [vc.view addSubview:self.spinner];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, h - 130, w - 48, 60)];
    self.statusLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth |
        UIViewAutoresizingFlexibleTopMargin;
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.textColor = [UIColor whiteColor];
    self.statusLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightMedium];
    self.statusLabel.numberOfLines = 2;
    self.statusLabel.text = @"清理中…";
    [vc.view addSubview:self.statusLabel];

    self.window.rootViewController = vc;
    [self.window makeKeyAndVisible];

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSArray<NSNumber *> *result = cleanBackgroundApps();
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.spinner stopAnimating];
            NSUInteger apps = result[0].unsignedIntegerValue;
            NSUInteger procs = result[1].unsignedIntegerValue;
            double mb = result[2].doubleValue / 1048576.0;
            self.statusLabel.text = apps > 0
                ? [NSString stringWithFormat:@"已清理 %lu 个应用 · %lu 个进程\n释放约 %.0f MB",
                   (unsigned long)apps, (unsigned long)procs, mb]
                : @"后台很干净，无需清理";
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ exit(0); });
        });
    });
    return YES;
}
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AppDelegate class]));
    }
}
