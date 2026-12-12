#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface MomentPlayerViewController (LGPrivate)
- (void)closeTapped;
- (void)coinTapped;
- (void)download;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)likeTapped;
- (void)publishTapped;
- (void)saveTapped;
- (void)updateCoinUI;
- (void)updateLikeUI;
- (void)videoSaved:(NSString *)path error:(NSError *)error;
- (void)viewDidLoad;
@end
