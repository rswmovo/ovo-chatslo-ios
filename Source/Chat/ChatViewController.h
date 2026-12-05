#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface ChatViewController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, strong) StickerTray *stickerTray;
@property (nonatomic, assign) BOOL trayOpen;
@property (nonatomic, assign) BOOL voiceMode;
@property (nonatomic, strong) UIButton *voiceButton;
@property (nonatomic, strong) UIView *recordHUD;
@property (nonatomic, strong) UILabel *recordLabel;
@property (nonatomic, assign) BOOL voiceCancelPending;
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
- (instancetype)initWithKey:(NSString *)key;
@end
