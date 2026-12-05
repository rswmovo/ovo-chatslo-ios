#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface MainTabController : UIViewController <UINavigationControllerDelegate>
@property (nonatomic, strong) UIView *container;
@property (nonatomic, strong) LGBar *bar;
@property (nonatomic, strong) UINavigationController *chatNav;
@property (nonatomic, strong) ChatListViewController *chat;
@property (nonatomic, strong) FeedViewController *feed;
@property (nonatomic, strong) SearchViewController *search;
@property (nonatomic, strong) UINavigationController *videoSearchNav;
@property (nonatomic, strong) AIChatViewController *ai;
@property (nonatomic, strong) UINavigationController *aiNav;
@property (nonatomic, strong) ForumViewController *forum;
@property (nonatomic, strong) NotifViewController *notif;
@property (nonatomic, strong) MeViewController *me;
@property (nonatomic, strong) UINavigationController *meNav;
@property (nonatomic, strong) UIViewController *current;
@property (nonatomic, assign) NSInteger chatUnread;
@property (nonatomic, assign) NSInteger notifUnread;
@property (nonatomic, assign) BOOL vaccChecked;
@end
