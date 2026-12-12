#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface MainTabController : UIViewController <UINavigationControllerDelegate>
@property (nonatomic, strong) UIView *container;
@property (nonatomic, strong) LGBar *bar;
@property (nonatomic, strong) UINavigationController *chatNav;
@property (nonatomic, strong) ChatListViewController *chat;
@property (nonatomic, strong) LGContactsViewController *contacts;
@property (nonatomic, strong) UINavigationController *contactsNav;
@property (nonatomic, strong) ForumViewController *forum;
@property (nonatomic, strong) NotifViewController *notif;
@property (nonatomic, strong) MeViewController *me;
@property (nonatomic, strong) UINavigationController *meNav;
@property (nonatomic, strong) UIViewController *current;
@property (nonatomic, assign) NSInteger chatUnread;
@property (nonatomic, assign) NSInteger notifUnread;
@property (nonatomic, assign) BOOL vaccChecked;
@property (nonatomic, assign) CFTimeInterval startupAt;
@end
