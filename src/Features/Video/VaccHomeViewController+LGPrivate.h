#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface VaccHomeViewController (LGPrivate)
- (instancetype)initWithUid:(NSInteger)uid;
- (void)backTapped;
- (void)confirmDeleteVideo:(NSDictionary *)moment;
- (void)deleteVideoMenu;
- (void)editBio;
- (void)editTapped;
- (void)followTapped;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)loadProfile;
- (void)loadVideos;
- (void)menuTapped;
- (void)momentTapped:(UIButton *)sender;
- (void)openFavorites;
- (void)openNotifications;
- (void)pickImageForKind:(NSString *)kind;
- (void)reloadTapped;
- (void)renderVideos;
- (void)uploadTapped;
- (void)viewDidLoad;
@end
