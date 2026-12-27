// The multireddits picked for the Duo feed sidebar: ApolloDuoFeedRailMultiStore
// against real NSUserDefaults, with the account and icons stubbed.
#import <UIKit/UIKit.h>
#import "ApolloDuoFeedRailMultiStore.h"
#import "ApolloMultiredditEdit.h"
#import "UserDefaultConstants.h"

@implementation UIImage
@end

NSString *const ApolloMultiredditEntryPath = @"path";
NSString *const ApolloMultiredditEntryTitle = @"title";
NSString *const ApolloMultiredditEntrySubreddit = @"subreddit";
NSString *const ApolloMultiredditEntryIcon = @"icon";

static NSString *sUser = @"Jane";
NSString *ApolloActiveAccountUsername(void) { return sUser; }
UIImage *ApolloMultiEditCustomIconForPath(NSString *path);
UIImage *ApolloMultiEditCustomIconForPath(__unused NSString *path) { return nil; }

@interface TestMulti : NSObject
@property (nonatomic, copy) NSString *path, *displayName;
@property (nonatomic, copy) NSArray *subreddits;
@end
@implementation TestMulti
@end

static int sChecks, sFailures;
#define CHECK(cond) do { sChecks++; if (!(cond)) { sFailures++; fprintf(stderr, "FAIL line %d: %s\n", __LINE__, #cond); } } while (0)

static NSString *Path(NSString *owner, NSString *name) { return [NSString stringWithFormat:@"/user/%@/m/%@", owner, name]; }
static NSArray *Entries(NSString *owner, NSArray<NSString *> *names) {
    NSMutableArray *entries = [NSMutableArray array];
    for (NSString *name in names) [entries addObject:@{ApolloMultiredditEntryPath: Path(owner, name), ApolloMultiredditEntryTitle: name}];
    return entries;
}
static NSString *Shown(NSArray *entries) {
    return [[[ApolloDuoFeedRailMultiStore shownEntriesFromEntries:entries] valueForKey:ApolloMultiredditEntryTitle] componentsJoinedByString:@","];
}
static void Add(NSString *owner, NSString *name) {
    [ApolloDuoFeedRailMultiStore addPath:Path(owner, name) title:name iconSubreddit:nil];
}
static TestMulti *Multi(NSString *owner, NSString *name, NSString *title) {
    TestMulti *multi = [TestMulti new];
    multi.path = Path(owner, name);
    multi.displayName = title;
    multi.subreddits = @[@"pics"];
    return multi;
}

int main(void) {
    @autoreleasepool {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults removeObjectForKey:UDKeyDuoFeedRailMultireddits];
        __block int changes = 0;
        [NSNotificationCenter.defaultCenter addObserverForName:ApolloDuoFeedRailMultisChangedNotification object:nil queue:nil
                                                    usingBlock:^(__unused NSNotification *note) { changes++; }];
        NSArray *all = Entries(@"Jane", @[@"a", @"b", @"c"]);

        // Nothing picked: the sidebar lists none, loaded or not.
        CHECK([Shown(all) isEqual:@""]);
        CHECK([Shown(@[]) isEqual:@""]);

        // Picks show in the order they were added, once each.
        Add(@"Jane", @"c");
        CHECK([Shown(all) isEqual:@"c"]);
        Add(@"Jane", @"a");
        CHECK([Shown(all) isEqual:@"c,a"]);
        CHECK(changes == 2);
        [ApolloDuoFeedRailMultiStore addPath:@"/user/jane/m/A/" title:@"a" iconSubreddit:nil];
        CHECK([Shown(all) isEqual:@"c,a"] && changes == 2);
        CHECK([ApolloDuoFeedRailMultiStore containsPath:@"/user/JANE/m/a/"]);
        CHECK(![ApolloDuoFeedRailMultiStore containsPath:Path(@"Jane", @"b")]);
        // Before the list loads the saved picks stand in.
        CHECK([Shown(@[]) isEqual:@"c,a"]);

        // Another account has its own, and the first keeps its picks.
        sUser = @"Bob";
        NSArray *bobs = Entries(@"Bob", @[@"x", @"y"]);
        CHECK([Shown(bobs) isEqual:@""]);
        Add(@"Bob", @"y");
        CHECK([Shown(bobs) isEqual:@"y"]);
        sUser = nil;
        CHECK([Shown(@[]) isEqual:@""]);
        sUser = @"Jane";
        CHECK([Shown(all) isEqual:@"c,a"]);

        // A drag's new order.
        [ApolloDuoFeedRailMultiStore setActivePicksFromEntries:Entries(@"Jane", @[@"a", @"c"])];
        CHECK([Shown(all) isEqual:@"a,c"]);
        [ApolloDuoFeedRailMultiStore movePath:Path(@"Jane", @"c") toActiveIndex:0];
        CHECK([Shown(all) isEqual:@"c,a"]);

        // A reload renames picks and drops deleted ones, for that owner only.
        [ApolloDuoFeedRailMultiStore reconcileWithMultireddits:@[Multi(@"Jane", @"a", @"Alpha"), Multi(@"Jane", @"b", @"b")] owner:@"Jane"];
        CHECK([Shown(@[]) isEqual:@"Alpha"]);
        [ApolloDuoFeedRailMultiStore reconcileWithMultireddits:@[] owner:@"Jane"];
        CHECK([Shown(all) isEqual:@"a"]);

        // Removing the last one empties the sidebar again.
        [ApolloDuoFeedRailMultiStore removePath:Path(@"Jane", @"a")];
        CHECK([Shown(all) isEqual:@""]);
        CHECK([Shown(@[]) isEqual:@""]);
        sUser = @"Bob";
        CHECK([Shown(bobs) isEqual:@"y"]);

        [defaults removeObjectForKey:UDKeyDuoFeedRailMultireddits];
    }
    if (sFailures) { fprintf(stderr, "duo_feed_rail_store_tests: %d of %d failed\n", sFailures, sChecks); return 1; }
    printf("duo_feed_rail_store_tests: %d checks passed\n", sChecks);
    return 0;
}
