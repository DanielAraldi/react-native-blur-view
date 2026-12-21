#import <React/RCTViewComponentView.h>
#import <UIKit/UIKit.h>

#import "BlurViewEffect.h"

#ifndef BlurViewNativeComponent_h
#define BlurViewNativeComponent_h

NS_ASSUME_NONNULL_BEGIN

@interface BlurView : RCTViewComponentView

@property(nonatomic, copy, nullable) NSString *overlayColor;
@property(nonatomic, copy, nullable) NSNumber *radius;
@property(nonatomic, copy, nullable) UIColor *reducedTransparencyFallbackColor;

@property(nonatomic, strong, nullable) UIView *reducedTransparencyFallbackView;
@property(nonatomic, strong, nullable) BlurViewEffect *blurEffect;
@property(nonatomic, strong, nullable) UIVisualEffectView *blurEffectView;
@property(nonatomic, strong, nullable) UIViewPropertyAnimator *blurAnimator;

/**
 * Masks the blur and the fallback view with a gradient, through their own
 * `maskView`. A `ProgressiveMaskView` ancestor calls it instead of masking
 * its whole content, because a mask on an ancestor of a `UIVisualEffectView`
 * forces an offscreen pass. Pass `nil` colors to remove the mask.
 */
- (void)setMaskColors:(nullable NSArray *)colors
            locations:(nullable NSArray<NSNumber *> *)locations
           startPoint:(CGPoint)startPoint
             endPoint:(CGPoint)endPoint;

@end

NS_ASSUME_NONNULL_END

#endif /* BlurViewNativeComponent_h */
