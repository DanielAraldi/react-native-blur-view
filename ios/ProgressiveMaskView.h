#import <React/RCTViewComponentView.h>
#import <UIKit/UIKit.h>

@class BlurView;

#ifndef ProgressiveMaskViewNativeComponent_h
#define ProgressiveMaskViewNativeComponent_h

NS_ASSUME_NONNULL_BEGIN

@interface ProgressiveMaskView : RCTViewComponentView

@property(nonatomic, copy, nullable) NSString *direction;
@property(nonatomic, copy, nullable) NSNumber *offset;
@property(nonatomic, copy, nullable) NSNumber *fadeStart;

/**
 * A `BlurView` inside this view registers itself when it enters the window.
 * While at least one is registered, the gradient goes to each blur's own
 * `maskView` instead of an ancestor mask, which avoids an offscreen pass.
 */
- (void)registerBlurView:(BlurView *)blurView;
- (void)unregisterBlurView:(BlurView *)blurView;

@end

NS_ASSUME_NONNULL_END

#endif /* ProgressiveMaskViewNativeComponent_h */
