#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface StickerTray : UIView <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray *stickers;
@property (nonatomic, copy) void (^onPick)(NSDictionary *sticker);
@property (nonatomic, copy) void (^onDice)(void);
- (void)reload;
@end
