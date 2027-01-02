
#import "VideoPlayerView.h"

@implementation VideoPlayerView

	@synthesize player;
	@synthesize playerLayer;
	@synthesize onWaitingCallback;
	@synthesize onReadyCallback;
	@synthesize onCompleteCallback;
	@synthesize onErrorCallback;
	@synthesize onPlayingCallback;


	+ (Class)layerClass {
		return [AVPlayerLayer class];
	}

	- (instancetype)initWithFrame:(CGRect)frame {
		self = [super initWithFrame:frame];
		if (self) {
			self.player = [[AVPlayer alloc] init];
			self.playerLayer = (AVPlayerLayer *)self.layer;
			self.playerLayer.videoGravity = AVLayerVideoGravityResizeAspect;
			self.playerLayer.player = self.player;
		}
		return self;
	}

	- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context
	{
		AVPlayer * player = (AVPlayer *)object;
		CGSize size = [[player currentItem] presentationSize];
		CGFloat screenScale = [[UIScreen mainScreen] scale];

		if ([keyPath isEqualToString:@"currentItem.status"]) {
			if ([player currentItem].status == AVPlayerItemStatusReadyToPlay) {
				if (onReadyCallback != NULL)
					onReadyCallback();
			}
			else if ([player currentItem].status == AVPlayerItemStatusFailed) {
				if (onErrorCallback != NULL)
					onErrorCallback([player currentItem].error.localizedDescription);
			}
		} else if ([keyPath isEqualToString:@"timeControlStatus"] || [keyPath isEqualToString:@"reasonForWaitingToPlay"]) {
			if (player.timeControlStatus == AVPlayerTimeControlStatusPlaying) {
				if (onPlayingCallback != NULL)
					onPlayingCallback();
			} else if (player.timeControlStatus == AVPlayerTimeControlStatusWaitingToPlayAtSpecifiedRate
				&& [player.reasonForWaitingToPlay isEqualToString:AVPlayerWaitingToMinimizeStallsReason]) {
				if (onWaitingCallback != NULL)
					onWaitingCallback();
			}
		} else {
			[super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
		}
	}

	- (void)contentDidFinishPlaying:(NSNotification *)notification
	{
		if (notification.object == self.player.currentItem && onCompleteCallback != NULL)
			onCompleteCallback();
	}
@end
