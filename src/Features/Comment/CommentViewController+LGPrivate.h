#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface CommentViewController (LGPrivate)
- (BOOL)isMyMoment;
- (BOOL)textFieldShouldBeginEditing:(UITextField *)textField;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSDictionary *)commentForCID:(NSString *)cid;
- (NSInteger)numberOfRows;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (NSMutableArray *)normalizedComments:(NSArray *)list;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (instancetype)initWithMoment:(NSDictionary *)moment;
- (void)beginReplyForCID:(NSString *)cid;
- (void)buildEmojiPanel;
- (void)closeTapped;
- (void)commentLongPressed:(UILongPressGestureRecognizer *)sender;
- (void)dealloc;
- (void)emojiDelete;
- (void)emojiPicked:(UIButton *)sender;
- (void)inputChanged:(UITextField *)field;
- (void)keyboardChanged:(NSNotification *)note;
- (void)openStickers;
- (void)postContent:(NSString *)content stickerSid:(NSString *)sid stickerURL:(NSString *)url;
- (void)pullRefresh;
- (void)rebuildRows;
- (void)reloadComments;
- (void)scrollToLastComment;
- (void)sendTapped;
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)toggleEmoji;
- (void)toggleLikeForCID:(NSString *)cid;
- (void)togglePinForCID:(NSString *)cid pinned:(BOOL)pinned;
- (void)toggleRepliesForCID:(NSString *)cid;
- (void)viewDidAppear:(BOOL)animated;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
@end
