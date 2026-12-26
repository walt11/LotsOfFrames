// Loaded only by the packaged Mac Catalyst app. Sparkle uses AppKit.
#import <AppKit/AppKit.h>
#import <Sparkle/Sparkle.h>

@interface FramesUpdateController : NSObject
@property(nonatomic, strong) SPUStandardUpdaterController *controller;
@end

@implementation FramesUpdateController
- (instancetype)init {
    if ((self = [super init])) {
        _controller = [[SPUStandardUpdaterController alloc] initWithUpdaterDelegate:nil userDriverDelegate:nil];
    }
    return self;
}
- (void)check { [self.controller checkForUpdates:nil]; }
- (void)setChecks:(NSNumber *)enabled { self.controller.updater.automaticallyChecksForUpdates = enabled.boolValue; }
- (void)setDownloads:(NSNumber *)enabled { self.controller.updater.automaticallyDownloadsUpdates = enabled.boolValue; }
@end
