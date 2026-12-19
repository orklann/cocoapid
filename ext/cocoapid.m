#import <AppKit/AppKit.h>

static NSURL *canonical_file_url(NSURL *url) {
    if (!url) {
        return nil;
    }
    NSURL *standardized = [url URLByStandardizingPath];
    NSURL *resolved = [standardized URLByResolvingSymlinksInPath];
    return resolved ?: standardized;
}

NSArray<NSNumber *> *running_pids_for_app_path(NSString *app_path) {
    if (app_path.length == 0) {
        return @[];
    }

    NSURL *target_url = canonical_file_url([NSURL fileURLWithPath:app_path]);
    if (!target_url) {
        return @[];
    }

    NSArray<NSRunningApplication *> *running_apps = [NSWorkspace sharedWorkspace].runningApplications;
    NSMutableArray<NSNumber *> *matched_pids = [NSMutableArray array];

    for (NSRunningApplication *app in running_apps) {
        NSURL *app_bundle_url = canonical_file_url(app.bundleURL);
        if (app_bundle_url && [app_bundle_url isEqual:target_url]) {
            [matched_pids addObject:@(app.processIdentifier)];
        }
    }

    if (matched_pids.count > 0) {
        return [matched_pids copy];
    }

    // Fallback: match by bundle identifier if bundleURL wasn't reported or differed
    NSBundle *bundle = [NSBundle bundleWithURL:target_url];
    NSString *bundle_id = bundle.bundleIdentifier;
    if (bundle_id.length == 0) {
        return @[];
    }

    NSArray<NSRunningApplication *> *by_id =
        [NSRunningApplication runningApplicationsWithBundleIdentifier:bundle_id];
    NSMutableArray<NSNumber *> *fallback_pids = [NSMutableArray arrayWithCapacity:by_id.count];

    for (NSRunningApplication *app in by_id) {
        [fallback_pids addObject:@(app.processIdentifier)];
    }

    return [fallback_pids copy];
}

pid_t *running_pids_app_path(const char *app_path, size_t *out_count) {
    if (out_count) {
        *out_count = 0;
    }
    if (!app_path || app_path[0] == '\0' || !out_count) {
        return NULL;
    }

    @autoreleasepool {
        NSString *ns_path = [NSString stringWithUTF8String:app_path];
        if (!ns_path) {
            return NULL;
        }

        NSArray<NSNumber *> *pids = running_pids_for_app_path(ns_path);
        NSUInteger count = pids.count;
        if (count == 0) {
            return NULL;
        }

        pid_t *buffer = (pid_t *)malloc(count * sizeof(pid_t));
        if (!buffer) {
            return NULL;
        }

        for (NSUInteger i = 0; i < count; i++) {
            buffer[i] = (pid_t)[pids[i] intValue];
        }

        *out_count = (size_t)count;
        return buffer;
    }
}

void running_pids_free(pid_t *pids) {
    free(pids);
}
