#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface ForumDetailViewController (LGPrivate)
- (BOOL)isMyPost;
- (BOOL)textFieldShouldReturn:(UITextField *)textField;
- (CGFloat)postHeightForWidth:(CGFloat)w;
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath;
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView;
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section;
- (NSInteger)voiceTimerTag;
- (NSString *)displayTextForReply:(NSDictionary *)reply;
- (NSString *)forumDraftKey;
- (NSTimer *)voiceTimer;
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath;
- (instancetype)initWithPost:(NSDictionary *)post;
- (void)backTapped;
- (void)buildPostCell:(UITableViewCell *)cell width:(CGFloat)w;
- (void)deleteReplyTapped:(UIButton *)sender;
- (void)forumDraftChanged;
- (void)forumVideoTapped:(id)sender;
- (void)hideVoiceHUD;
- (void)keyboardWillChange:(NSNotification *)note;
- (void)keyboardWillHide:(NSNotification *)note;
- (void)layoutEmptyLabel;
- (void)loadDetail;
- (void)loadMoreRepliesIfNeeded;
- (void)loadRepliesPage:(NSInteger)target more:(BOOL)more;
- (void)pinReplyTapped:(UIButton *)sender;
- (void)playReplyVoice:(UIButton *)sender;
- (void)playReplyVoiceView:(UITapGestureRecognizer *)tap;
- (void)postCoinTapped;
- (void)coinSendPid:(NSInteger)pid count:(NSInteger)count;
- (void)postLikeTapped;
- (void)previewTapped:(UITapGestureRecognizer *)tap;
- (void)rebuildRows;
- (void)replyLikeTapped:(UIButton *)sender;
- (void)replyToTapped:(UIButton *)sender;
- (void)sendTapped;
- (void)setVoiceTimer:(NSTimer *)t;
- (void)setVoiceTimerTag:(NSInteger)tag;
- (void)showVoiceHUD;
- (void)stopReplyVoicePlayback;
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath;
- (void)toggleThreadTapped:(UIButton *)sender;
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event;
- (void)updateEmptyState;
- (void)viewDidLayoutSubviews;
- (void)viewDidLoad;
- (void)viewWillDisappear:(BOOL)animated;
- (void)voiceDown;
- (void)voiceUp;
@end
