#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "LGCore.h"

@interface LGChatStore : NSObject
@property (nonatomic, strong) NSMutableDictionary *conversations;
@property (nonatomic, strong) NSMutableDictionary *people;
@property (nonatomic, strong) NSMutableDictionary *groups;
@property (nonatomic, strong) NSArray *requests;
@property (nonatomic, copy) NSString *activeKey;
@property (nonatomic, assign) BOOL polling;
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
@end
