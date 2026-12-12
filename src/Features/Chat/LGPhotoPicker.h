#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "LGForward.h"

@interface LGPhotoPicker : UIViewController <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray *assets;
@property (nonatomic, strong) PHCachingImageManager *manager;
@property (nonatomic, copy) void (^onPick)(UIImage *image);
@property (nonatomic, copy) void (^onPickMedia)(NSDictionary *media);
@property (nonatomic, strong) NSString *lastAssetId;
@end
