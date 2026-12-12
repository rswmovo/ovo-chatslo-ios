#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface GroupInfoViewController (LGPrivate)
- (BOOL)canManage;
- (BOOL)isOwner;
- (NSArray *)actionItems;
- (NSArray *)members;
- (UIView *)cardWithFrame:(CGRect)frame;
- (instancetype)initWithGid:(NSInteger)gid;
- (void)ackNotice;
- (void)avatarTapped;
- (void)backTapped;
- (void)buildUI;
- (void)editNoticeTapped;
- (void)groupOp:(NSString *)path uid:(NSString *)uid;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)inviteTapped;
- (void)loadGroup;
- (void)memberActionFor:(NSString *)uid name:(NSString *)name role:(NSString *)role;
- (void)memberTapped:(UITapGestureRecognizer *)gesture;
- (void)muteAllChanged:(UISwitch *)sender;
- (void)opRowTapped:(UIControl *)sender;
- (void)renameTapped;
- (void)shareGroupCard;
- (void)startChainTapped;
- (void)viewDidLoad;
@end
