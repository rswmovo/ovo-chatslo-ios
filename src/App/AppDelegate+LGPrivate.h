#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface AppDelegate (LGPrivate)
- (BOOL)application:(UIApplication *)app openURL:(NSURL *)url options:(NSDictionary<UIApplicationOpenURLOptionsKey,id> *)options;
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions;
- (NSString *)lgEncode:(NSString *)value;
- (UIInterfaceOrientationMask)application:(UIApplication *)application supportedInterfaceOrientationsForWindow:(UIWindow *)window;
- (UIViewController *)lgTopViewController;
- (void)application:(UIApplication *)application didFailToRegisterForRemoteNotificationsWithError:(NSError *)error;
- (void)application:(UIApplication *)application didRegisterForRemoteNotificationsWithDeviceToken:(NSData *)deviceToken;
- (void)application:(UIApplication *)application performActionForShortcutItem:(UIApplicationShortcutItem *)shortcutItem completionHandler:(void (^)(BOOL))completionHandler;
- (void)applicationDidEnterBackground:(UIApplication *)application;
- (void)applicationWillEnterForeground:(UIApplication *)application;
- (void)cancelToolboxAuthCallback:(NSString *)callback state:(NSString *)state;
- (void)closeLegalGate;
- (void)finishToolboxAuthCallback:(NSString *)callback state:(NSString *)state;
- (void)handleSharedFileURL:(NSURL *)url;
- (void)openToolboxCallback:(NSString *)callback state:(NSString *)state name:(NSString *)name uid:(NSString *)uid avatar:(NSString *)avatar guest:(BOOL)guest;
- (void)presentSharePageWithImage:(UIImage *)image attempts:(NSInteger)attempts;
- (void)presentToolboxAuthForCallback:(NSString *)callback state:(NSString *)state attempts:(NSInteger)attempts;
- (void)showAnnouncementIfNeeded;
- (void)showCrashLogIfNeeded;
- (void)showLegalGate;
- (void)userNotificationCenter:(UNUserNotificationCenter *)center didReceiveNotificationResponse:(UNNotificationResponse *)response withCompletionHandler:(void (^)(void))completionHandler;
- (void)userNotificationCenter:(UNUserNotificationCenter *)center willPresentNotification:(UNNotification *)notification withCompletionHandler:(void (^)(UNNotificationPresentationOptions options))completionHandler;
@end
