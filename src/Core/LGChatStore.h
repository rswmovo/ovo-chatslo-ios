#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGChatStore : NSObject
@property (nonatomic, strong) NSMutableDictionary *conversations;
@property (nonatomic, strong) NSMutableDictionary *people;
@property (nonatomic, strong) NSMutableDictionary *groups;
@property (nonatomic, strong) NSArray *requests;
@property (nonatomic, copy) NSString *activeKey;
@property (nonatomic, assign) BOOL polling;
/* 元信息刷新加锁 + 节流，否则 refreshMeta 自己发的变更通知会再触发 refreshMeta，一直转圈 */
@property (nonatomic, assign) BOOL metaRefreshing;
@property (nonatomic, assign) NSTimeInterval metaLastAt;
@property (nonatomic, strong) NSMutableDictionary *metaStamps;
@property (nonatomic, assign) BOOL savePending;
+ (instancetype)shared;
- (void)load;
- (void)save;
- (NSMutableDictionary *)convForKey:(NSString *)key create:(BOOL)create;
- (BOOL)ingest:(NSDictionary *)message;
- (void)markRead:(NSString *)key;
- (NSInteger)totalUnread;
- (NSInteger)unreadFor:(NSString *)key;
- (void)refreshMeta;
- (void)applyMessageEvent:(NSDictionary *)event;
- (NSArray *)sortedConversations;
- (NSString *)nameForConv:(NSDictionary *)conv;
- (NSString *)avatarForConv:(NSDictionary *)conv;
- (void)clearMessagesForKey:(NSString *)key;
@end
