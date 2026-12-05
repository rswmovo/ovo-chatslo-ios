#import <Foundation/Foundation.h>

NSDictionary *LGGroupCached(NSInteger gid);
void LGGroupStore(NSInteger gid, NSDictionary *group);
void LGGroupPrefetch(NSInteger gid);
