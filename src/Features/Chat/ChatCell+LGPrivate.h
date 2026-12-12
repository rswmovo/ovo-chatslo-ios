#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ChatCell (LGPrivate)
+ (void)presentFileOptions:(NSURL *)fileURL;
+ (void)presentGoneAlert;
- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer;
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier;
- (void)avatarTapped:(UITapGestureRecognizer *)gesture;
- (void)configureAudio:(BOOL)isAudio message:(NSDictionary *)message mine:(BOOL)mine;
- (void)fileHit:(id)sender;
- (void)hideUploadRing;
- (void)imageEmojiTapped:(UIButton *)sender;
- (void)imageReplyTapped;
- (void)panQuote:(UIPanGestureRecognizer *)pan;
- (void)patTapped;
- (void)prepareForReuse;
- (void)quoteTapped;
- (void)reactTapped;
- (void)setAudioPlaying:(BOOL)playing;
- (void)showQuoteHint:(BOOL)armed visible:(BOOL)visible;
- (void)showUploadRing:(double)progress;
@end
