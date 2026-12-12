#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CommentViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *moment;
@property (nonatomic, strong) NSMutableArray *comments;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *emojiButton;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, copy) NSString *hostAvatarURL;
@property (nonatomic, strong) NSString *replyTo;
@property (nonatomic, strong) NSString *replyName;
@property (nonatomic, copy) void (^onChanged)(void);
@property (nonatomic, strong) UIView *dimView;
@property (nonatomic, strong) UIView *sheetView;
@property (nonatomic, strong) UIView *emojiPanel;
@property (nonatomic, assign) CGFloat keyboardOverlap;
@property (nonatomic, assign) BOOL didAnimate;
@property (nonatomic, assign) BOOL emojiOpen;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSMutableSet *expandedCIDs;
@property (nonatomic, strong) NSMutableSet *likingCIDs;
@property (nonatomic, strong) UILabel *emptyLabel;
@end
