#import "LGPhotoBrowser.h"

@implementation LGPhotoBrowser

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    self.scroll.delegate = self;
    self.scroll.minimumZoomScale = 1.0;
    self.scroll.maximumZoomScale = 4.0;
    self.scroll.showsHorizontalScrollIndicator = NO;
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.backgroundColor = [UIColor blackColor];
    [self.view addSubview:self.scroll];

    self.imageView = [[UIImageView alloc] initWithFrame:self.scroll.bounds];
    self.imageView.contentMode = UIViewContentModeScaleAspectFit;
    self.imageView.userInteractionEnabled = YES;
    [self.scroll addSubview:self.imageView];
    self.scroll.contentSize = self.scroll.bounds.size;

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(12, 50, 40, 40);
    [close setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    close.tintColor = [UIColor whiteColor];
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UIButton *save = [UIButton buttonWithType:UIButtonTypeSystem];
    save.frame = CGRectMake(self.view.bounds.size.width - 52, 50, 40, 40);
    [save setImage:[UIImage systemImageNamed:@"square.and.arrow.down"] forState:UIControlStateNormal];
    save.tintColor = [UIColor whiteColor];
    [save addTarget:self action:@selector(saveTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:save];

    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    spinner.center = CGPointMake(self.view.bounds.size.width / 2, self.view.bounds.size.height / 2);
    spinner.color = [UIColor whiteColor];
    spinner.tag = 7100;
    [spinner startAnimating];
    [self.view addSubview:spinner];

    if (self.localPath.length) {
        UIImage *local = [UIImage imageWithContentsOfFile:self.localPath];
        if (local) { [self presentImage:local]; return; }
    }
    __weak typeof(self) weakSelf = self;
    if (self.url.length) {
        [LGMedia imageFor:self.url completion:^(UIImage *image) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (image) { [weakSelf presentImage:image]; }
                else { LGToast(@"图片加载失败"); }
            });
        }];
    }
}

- (void)presentImage:(UIImage *)image {
    [[self.view viewWithTag:7100] removeFromSuperview];
    self.imageView.image = image;
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = width * image.size.height / MAX(image.size.width, 1);
    self.imageView.frame = CGRectMake(0, 0, width, height);
    if (height < self.view.bounds.size.height) {
        self.imageView.center = CGPointMake(width / 2, self.view.bounds.size.height / 2);
    }
    self.scroll.contentSize = self.imageView.bounds.size;
}

- (UIView *)viewForZoomingInScrollView:(UIScrollView *)scrollView { return self.imageView; }

- (void)closeTapped { [self dismissViewControllerAnimated:YES completion:nil]; }

- (void)saveTapped {
    if (!self.imageView.image) { return; }
    UIImageWriteToSavedPhotosAlbum(self.imageView.image, nil, nil, nil);
    LGToast(@"已保存到相册");
}

@end
