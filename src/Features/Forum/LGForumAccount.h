#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

/* 帖子账户：论坛里独立显示的名字、头像、背景图、简介，跟聊天昵称分开 */

@interface LGForumSearchVC : UIViewController
@end

@interface LGForumAccountVC : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) BOOL embedded;   /* 嵌在底部 tab 里：不要返回键 */
- (instancetype)initWithUid:(NSString *)uid;   /* nil 或空串 = 自己的主页 */
@end

/* 帖子主页右上角齿轮进去的设置页：编辑资料、注销账号都收在这里 */
@interface LGForumAccountSettingsVC : UIViewController
@property (nonatomic, copy) void (^onChanged)(void);
@end

@interface LGForumAccountEditVC : UIViewController <UIImagePickerControllerDelegate, UINavigationControllerDelegate, UITextFieldDelegate>
@property (nonatomic, copy) void (^onSaved)(void);
@end

@interface LGAccountDeleteVC : UIViewController <UITextFieldDelegate>
@property (nonatomic, copy) void (^onDeleted)(void);
@end

/* 帖子私聊：互相关注才进得来，方角气泡、时间写在文字前面 */
@interface LGForumChatVC : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate>
- (instancetype)initWithUid:(NSString *)uid name:(NSString *)name avatar:(NSString *)avatar;
@end
void LGOpenForumChat(UIViewController *from, NSString *uid, NSString *name, NSString *avatar);

/* 帖子私聊会话列表：底栏「私聊」那一格 */
@interface LGForumChatListVC : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, assign) BOOL embedded;
- (void)refresh;
@end

/* 服务端没建帖子账户时回 403「请先创建帖子账户再xxx」 */
BOOL LGForumNeedAccountError(NSError *error);
/* 弹「先创建帖子账户」并给去创建的入口 */
void LGForumNeedAccount(UIViewController *host, NSString *actionName);
/* 打开某个 uid 的帖子主页 */
void LGOpenForumHome(UIViewController *from, NSString *uid);
