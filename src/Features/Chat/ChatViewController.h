#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChatViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, assign) BOOL selfGroupMuted;
@property (nonatomic, assign) BOOL stickBottom;
@property (nonatomic, strong) NSTimer *liveTimer;
@property (nonatomic, strong) UIButton *attachButton;
@property (nonatomic, strong) UIButton *keyboardButton;
@property (nonatomic, strong) UIView *attachMenu;
@property (nonatomic, strong) NSMutableArray *mentionUIDs;
@property (nonatomic, assign) BOOL mentionPicking;
@property (nonatomic, strong) UIView *typingBar;
@property (nonatomic, strong) UIImageView *typingAvatar;
@property (nonatomic, strong) UILabel *typingLabel;
@property (nonatomic, strong) StickerTray *stickerTray;
@property (nonatomic, assign) BOOL trayOpen;
@property (nonatomic, assign) BOOL voiceMode;
@property (nonatomic, strong) UIButton *voiceButton;
@property (nonatomic, strong) UIView *recordHUD;
@property (nonatomic, strong) UILabel *recordLabel;
@property (nonatomic, assign) BOOL voiceCancelPending;
@property (nonatomic, assign) BOOL mediaPickBusy;
@property (nonatomic, assign) NSTimeInterval lastMediaSentAt;
@property (nonatomic, copy) NSString *lastMediaKey;
@property (nonatomic, strong) NSTimer *recordTimer;
@property (nonatomic, copy) NSString *lastMediaSignature;
@property (nonatomic, strong) UIButton *imageButton;
@property (nonatomic, strong) UIButton *voiceToggleButton;
@property (nonatomic, strong) UIView *voiceBar;
@property (nonatomic, strong) UIButton *voiceHoldButton;
@property (nonatomic, strong) UIButton *voiceCloseButton;
@property (nonatomic, assign) CGFloat keyboardOverlap;
@property (nonatomic, strong) UILabel *peerStatus;
@property (nonatomic, strong) NSTimer *peerTimer;
@property (nonatomic, assign) NSInteger peerUid;
@property (nonatomic, copy) NSString *convKey;
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, assign) BOOL multiMode;
@property (nonatomic, strong) NSMutableSet *multiPicked;
@property (nonatomic, strong) UIButton *multiDeleteButton;
@property (nonatomic, strong) UITextField *input;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIButton *stickerButton;
@property (nonatomic, strong) NSArray *messages;
@property (nonatomic, strong) NSDictionary *quoteMessage;
@property (nonatomic, copy) NSString *highlightMessageId;
@property (nonatomic, strong) UIView *noticeBanner;
@property (nonatomic, strong) UILabel *noticeBannerLabel;
@property (nonatomic, strong) UIButton *diceButton;
@property (nonatomic, strong) UIView *quoteBar;
@property (nonatomic, strong) UILabel *quoteBarLabel;
@property (nonatomic, assign) NSTimeInterval lastTypingSent;
@property (nonatomic, strong) NSTimer *typingResetTimer;
@property (nonatomic, strong) UIButton *unreadPill;
@property (nonatomic, assign) NSInteger firstUnreadRow;
@property (nonatomic, strong) NSString *readAnchorId;
@property (nonatomic, assign) NSInteger lgWindowSize;
/** 正在播放的语音消息 id：撤回时要停播 */
@property (nonatomic, copy) NSString *playingMessageId;
/** 已上报过 /read 的消息 id，避免重复上报把对面刷爆 */
@property (nonatomic, strong) NSMutableSet *lgReceiptSent;
- (instancetype)initWithKey:(NSString *)key;
@end
