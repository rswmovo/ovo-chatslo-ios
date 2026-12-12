#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGGroupScanViewController (LGPrivate)
- (void)captureOutput:(AVCaptureOutput *)output didOutputMetadataObjects:(NSArray *)metadataObjects fromConnection:(AVCaptureConnection *)connection;
- (void)closeSelf;
- (void)imagePickerController:(UIImagePickerController *)picker didFinishPickingMediaWithInfo:(NSDictionary<NSString *, id> *)info;
- (void)imagePickerControllerDidCancel:(UIImagePickerController *)picker;
- (void)joinGroupFromCode:(NSString *)code;
- (void)pickFromAlbum;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)animated;
@end
