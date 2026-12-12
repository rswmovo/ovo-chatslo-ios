#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ForumDetailViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) NSDictionary *post;
@property (nonatomic, strong) NSMutableArray *replies;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) UITextField *inputField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *voiceButton;
@property (nonatomic, strong) UILabel *replyTargetLabel;
@property (nonatomic, assign) NSInteger replyParent;
@property (nonatomic, copy) NSString *replyToName;
@property (nonatomic, assign) CGFloat keyboardTop;
@property (nonatomic, assign) NSInteger detailTries;
@property (nonatomic, assign) NSInteger repliesPage;
@property (nonatomic, assign) BOOL repliesHasMore;
@property (nonatomic, assign) BOOL repliesLoading;
@property (nonatomic, strong) NSMutableArray *rows;
@property (nonatomic, strong) NSMutableSet *expanded;
@property (nonatomic, copy) void (^onChanged)(void);
@property (nonatomic, strong) AVAudioPlayer *replyPlayer;
@property (nonatomic, strong) NSTimer *replyTick;
@property (nonatomic, weak) UIView *replyVoiceBox;
- (instancetype)initWithPost:(NSDictionary *)post;
@end
