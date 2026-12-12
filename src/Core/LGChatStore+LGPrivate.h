#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGChatStore (LGPrivate)
+ (instancetype)shared;
- (BOOL)ingest:(NSDictionary *)message;
- (NSArray *)sortedConversations;
- (NSInteger)totalUnread;
- (NSInteger)unreadFor:(NSString *)key;
- (NSMutableDictionary *)convForKey:(NSString *)key create:(BOOL)create;
- (NSString *)avatarForConv:(NSDictionary *)conv;
- (NSString *)nameForConv:(NSDictionary *)conv;
- (instancetype)init;
- (void)applyMessageEvent:(NSDictionary *)event;
- (void)clearMessagesForKey:(NSString *)key;
- (void)load;
- (void)markRead:(NSString *)key;
- (void)refreshMeta;
- (void)resetAll;
- (void)save;
@end
