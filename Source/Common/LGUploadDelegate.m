#import "LGUploadDelegate.h"

@implementation LGUploadDelegate

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
   didSendBodyData:(int64_t)bytesSent totalBytesSent:(int64_t)totalBytesSent
totalBytesExpectedToSend:(int64_t)totalBytesExpectedToSend {
    if (totalBytesExpectedToSend > 0 && self.progress) {
        self.progress(MIN(1.0, (double)totalBytesSent / (double)totalBytesExpectedToSend));
    }
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
didCompleteWithError:(NSError *)error {
    if (!error && self.done) { self.done(nil, nil); }
}

@end
