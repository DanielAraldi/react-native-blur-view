#import <UIKit/UIKit.h>

@interface BlurUtils : NSObject

+ (NSNumber *)clipRadius:(NSNumber *)radius;
+ (NSNumber *)clipOffset:(NSNumber *)offset;
+ (NSNumber *)clipFadeStart:(NSNumber *)fadeStart;
+ (NSString *)progressiveDirection:(NSString *)direction;
+ (UIBlurEffectStyle)blurEffectStyle:(NSString *)style;

#if !TARGET_OS_TV
+ (UIVibrancyEffectStyle)vibrancyEffectStyle:(NSString *)style;
#endif

@end
