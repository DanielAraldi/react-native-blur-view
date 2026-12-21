#import "BlurView.h"
#import <React/RCTViewComponentView.h>

#import "BlurUtils.h"
#import "BlurViewEffect.h"
#import "ProgressiveMaskView.h"

#import <React/RCTConversions.h>
#import <react/renderer/components/BlurViewSpec/ComponentDescriptors.h>
#import <react/renderer/components/BlurViewSpec/EventEmitters.h>
#import <react/renderer/components/BlurViewSpec/Props.h>
#import <react/renderer/components/BlurViewSpec/RCTComponentViewHelpers.h>

#import <React/RCTFabricComponentsPlugins.h>

using namespace facebook::react;

/**
 * A view backed by a `CAGradientLayer`, used as a `maskView`. The gradient
 * follows the view's bounds, so it needs no extra layout code.
 */
@interface BlurGradientMaskView : UIView
@end

@implementation BlurGradientMaskView

+ (Class)layerClass {
  return [CAGradientLayer class];
}

@end

@interface BlurView () <RCTBlurViewViewProtocol>

@end

@implementation BlurView {
  // While `updateProps:oldProps:` runs, the setters only mark what changed, so
  // the effect is rebuilt once even when several props change together.
  BOOL _isUpdatingProps;
  BOOL _needsBlurEffectUpdate;
  BOOL _needsFallbackViewUpdate;

  BlurGradientMaskView *_blurEffectMaskView;
  BlurGradientMaskView *_fallbackMaskView;
  __weak ProgressiveMaskView *_progressiveMaskView;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider {
  return concreteComponentDescriptorProvider<BlurViewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame {
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const BlurViewProps>();
    _props = defaultProps;

    self.clipsToBounds = YES;
    // Set the ivars directly: the setters update views that don't exist yet.
    _overlayColor = @"light";
    _reducedTransparencyFallbackColor = [UIColor whiteColor];
    _radius = @20;

    self.blurEffectView = [[UIVisualEffectView alloc] init];
    self.blurEffectView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.blurEffectView.frame = self.bounds;

    self.reducedTransparencyFallbackView = [[UIView alloc] init];
    self.reducedTransparencyFallbackView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.reducedTransparencyFallbackView.frame = frame;
    self.reducedTransparencyFallbackView.userInteractionEnabled = NO;

    // `updateFallbackView` adds either the blur or the fallback view. Adding
    // the blur view after it would cover the fallback color when Reduce
    // Transparency is already on.
    [self updateFallbackView];
    [self updateBlurEffect];

    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(reduceTransparencyStatusDidChange:)
               name:UIAccessibilityReduceTransparencyStatusDidChangeNotification
             object:nil];

    [[NSNotificationCenter defaultCenter]
        addObserver:self
           selector:@selector(applicationWillEnterForeground:)
               name:UIApplicationWillEnterForegroundNotification
             object:nil];
  }

  return self;
}

- (void)updateProps:(Props::Shared const &)props
           oldProps:(Props::Shared const &)oldProps {
  const auto &oldViewProps =
      *std::static_pointer_cast<BlurViewProps const>(_props);
  const auto &newViewProps =
      *std::static_pointer_cast<BlurViewProps const>(props);

  _isUpdatingProps = YES;

  if (oldViewProps.radius != newViewProps.radius) {
    NSNumber *radius = [NSNumber numberWithDouble:newViewProps.radius];
    [self setRadius:radius];
  }

  if (oldViewProps.overlayColor != newViewProps.overlayColor) {
    NSString *overlayColor =
        [NSString stringWithUTF8String:newViewProps.overlayColor.c_str()];
    [self setOverlayColor:overlayColor];
  }

  if (oldViewProps.reducedTransparencyFallbackColor !=
      newViewProps.reducedTransparencyFallbackColor) {
    UIColor *reducedTransparencyFallbackColor = RCTUIColorFromSharedColor(
        newViewProps.reducedTransparencyFallbackColor);
    [self setReducedTransparencyFallbackColor:reducedTransparencyFallbackColor];
  }

  _isUpdatingProps = NO;

  if (_needsFallbackViewUpdate) {
    _needsFallbackViewUpdate = NO;
    [self updateFallbackView];
  }

  if (_needsBlurEffectUpdate) {
    _needsBlurEffectUpdate = NO;
    [self updateBlurEffect];
  }

  [super updateProps:props oldProps:oldProps];
}

- (void)setNeedsBlurEffectUpdate {
  if (_isUpdatingProps) {
    _needsBlurEffectUpdate = YES;
  } else {
    [self updateBlurEffect];
  }
}

- (void)setNeedsFallbackViewUpdate {
  if (_isUpdatingProps) {
    _needsFallbackViewUpdate = YES;
  } else {
    [self updateFallbackView];
  }
}

- (CGFloat)blurFraction {
  return self.radius.doubleValue / 100.0;
}

/**
 * Only a partial effect (`0 < radius < 100`) needs a paused animator. The
 * animator is lost when the view leaves the window or the app goes to the
 * background, so only then must the effect be rebuilt.
 */
- (BOOL)needsBlurAnimator {
  CGFloat fraction = [self blurFraction];
  return fraction > 0.0 && fraction < 1.0;
}

- (void)updateBlurEffect {
  [self stopBlurAnimator];
  self.blurEffectView.effect = nil;

  // With a `radius` of `0` there is nothing to draw: hide the effect view so
  // no backdrop is sampled, and skip the effect and the animator.
  CGFloat fraction = [self blurFraction];
  self.blurEffectView.hidden = fraction <= 0.0;

  if (fraction <= 0.0) {
    self.blurEffect = nil;
    return;
  }

  UIBlurEffectStyle blurEffectStyle =
      [BlurUtils blurEffectStyle:self.overlayColor];
  BlurViewEffect *blurEffect = [BlurViewEffect effectWithStyle:blurEffectStyle
                                                     andRadius:self.radius];
  self.blurEffect = blurEffect;

  if (fraction >= 1.0) {
    self.blurEffectView.effect = blurEffect;
    return;
  }

  // A paused animator created before the view is on screen is not honored by
  // UIVisualEffectView, which renders the full effect instead. Wait for
  // didMoveToWindow.
  if (!self.window) {
    return;
  }

  __weak UIVisualEffectView *blurEffectView = self.blurEffectView;
  self.blurAnimator = [[UIViewPropertyAnimator alloc]
      initWithDuration:1.0
                 curve:UIViewAnimationCurveLinear
            animations:^{
              blurEffectView.effect = blurEffect;
            }];
  [self.blurAnimator pauseAnimation];
  self.blurAnimator.fractionComplete = fraction;
}

- (void)stopBlurAnimator {
  if (self.blurAnimator &&
      self.blurAnimator.state == UIViewAnimatingStateActive) {
    [self.blurAnimator stopAnimation:YES];
  }

  self.blurAnimator = nil;
}

/**
 * Rebuilds the effect on the next run loop, only when a partial effect lost
 * its animator. The delay keeps the animator out of the transaction (e.g. a
 * navigation transition) that triggered the call.
 */
- (void)scheduleBlurAnimatorRestore {
  if (![self needsBlurAnimator] || self.blurAnimator) {
    return;
  }

  __weak BlurView *weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    BlurView *strongSelf = weakSelf;
    if (strongSelf && strongSelf.window && !strongSelf.blurAnimator &&
        [strongSelf needsBlurAnimator]) {
      [strongSelf updateBlurEffect];
    }
  });
}

- (void)didMoveToWindow {
  [super didMoveToWindow];

  if (!self.window) {
    [self stopBlurAnimator];
    [self updateProgressiveMaskView:nil];
    return;
  }

  [self updateProgressiveMaskView:[self findProgressiveMaskView]];
  [self scheduleBlurAnimatorRestore];
}

- (void)applicationWillEnterForeground:(__unused NSNotification *)notification {
  if (!self.window) {
    return;
  }

  // Going to the background ends the paused animator, so a partial effect
  // must be rebuilt. A full or empty effect needs no animator.
  [self stopBlurAnimator];
  [self scheduleBlurAnimatorRestore];
}

- (nullable ProgressiveMaskView *)findProgressiveMaskView {
  UIView *view = self.superview;

  while (view) {
    if ([view isKindOfClass:[ProgressiveMaskView class]]) {
      return (ProgressiveMaskView *)view;
    }

    view = view.superview;
  }

  return nil;
}

- (void)updateProgressiveMaskView:
    (nullable ProgressiveMaskView *)progressiveMaskView {
  if (_progressiveMaskView == progressiveMaskView) {
    return;
  }

  [_progressiveMaskView unregisterBlurView:self];
  _progressiveMaskView = progressiveMaskView;
  [progressiveMaskView registerBlurView:self];
}

- (void)setMaskColors:(NSArray *)colors
            locations:(NSArray<NSNumber *> *)locations
           startPoint:(CGPoint)startPoint
             endPoint:(CGPoint)endPoint {
  if (!colors) {
    self.blurEffectView.maskView = nil;
    self.reducedTransparencyFallbackView.maskView = nil;
    _blurEffectMaskView = nil;
    _fallbackMaskView = nil;
    return;
  }

  if (!_blurEffectMaskView) {
    _blurEffectMaskView = [[BlurGradientMaskView alloc] init];
    _blurEffectMaskView.frame = self.blurEffectView.bounds;
    self.blurEffectView.maskView = _blurEffectMaskView;
  }

  if (!_fallbackMaskView) {
    _fallbackMaskView = [[BlurGradientMaskView alloc] init];
    _fallbackMaskView.frame = self.reducedTransparencyFallbackView.bounds;
    self.reducedTransparencyFallbackView.maskView = _fallbackMaskView;
  }

  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  for (BlurGradientMaskView *maskView in @[
         _blurEffectMaskView, _fallbackMaskView
       ]) {
    CAGradientLayer *gradientLayer = (CAGradientLayer *)maskView.layer;
    gradientLayer.startPoint = startPoint;
    gradientLayer.endPoint = endPoint;
    gradientLayer.colors = colors;
    gradientLayer.locations = locations;
  }
  [CATransaction commit];
}

- (BOOL)isReduceTransparencyEnabled {
  return UIAccessibilityIsReduceTransparencyEnabled() == YES &&
         self.reducedTransparencyFallbackColor != NULL;
}

- (void)updateFallbackView {
  if ([self isReduceTransparencyEnabled]) {
    if (![self.subviews containsObject:self.reducedTransparencyFallbackView]) {
      [self insertSubview:self.reducedTransparencyFallbackView atIndex:0];
    }

    if ([self.subviews containsObject:self.blurEffectView]) {
      [self.blurEffectView removeFromSuperview];
    }
  } else {
    if ([self.subviews containsObject:self.reducedTransparencyFallbackView]) {
      [self.reducedTransparencyFallbackView removeFromSuperview];
    }

    if (![self.subviews containsObject:self.blurEffectView]) {
      [self insertSubview:self.blurEffectView atIndex:0];
    }
  }

  self.reducedTransparencyFallbackView.backgroundColor =
      self.reducedTransparencyFallbackColor;
}

- (void)reduceTransparencyStatusDidChange:
    (__unused NSNotification *)notification {
  [self updateFallbackView];
}

- (void)mountChildComponentView:
            (UIView<RCTComponentViewProtocol> *)childComponentView
                          index:(NSInteger)index {
  // The blur or fallback view sits below the children, so offset the index.
  [self insertSubview:childComponentView
              atIndex:index + [self backgroundSubviewCount]];
}

- (void)unmountChildComponentView:
            (UIView<RCTComponentViewProtocol> *)childComponentView
                            index:(NSInteger)index {
  [childComponentView removeFromSuperview];
}

- (NSInteger)backgroundSubviewCount {
  NSInteger count = 0;

  if (self.blurEffectView.superview == self) {
    count++;
  }

  if (self.reducedTransparencyFallbackView.superview == self) {
    count++;
  }

  return count;
}

- (void)layoutSubviews {
  [super layoutSubviews];

  if (self.reducedTransparencyFallbackView) {
    self.reducedTransparencyFallbackView.frame = self.bounds;
  }

  if (self.blurEffectView) {
    self.blurEffectView.frame = self.bounds;
  }

  // A `maskView` is not resized with the view it masks.
  _blurEffectMaskView.frame = self.blurEffectView.bounds;
  _fallbackMaskView.frame = self.reducedTransparencyFallbackView.bounds;

  if (self.blurEffectView && self.blurEffectView.superview == self) {
    NSInteger currentIndex = [self.subviews indexOfObject:self.blurEffectView];
    if (currentIndex != 0 && currentIndex != NSNotFound) {
      [self.blurEffectView removeFromSuperview];
      [self insertSubview:self.blurEffectView atIndex:0];
    }
  }
}

- (void)dealloc {
  [[NSNotificationCenter defaultCenter] removeObserver:self];

  [self stopBlurAnimator];

  if (self.reducedTransparencyFallbackView) {
    [self.reducedTransparencyFallbackView removeFromSuperview];
    self.reducedTransparencyFallbackView = nil;
  }

  if (self.blurEffectView) {
    [self.blurEffectView removeFromSuperview];
    self.blurEffectView = nil;
  }

  if (self.blurEffect) {
    self.blurEffect = nil;
  }
}

Class<RCTComponentViewProtocol> BlurViewCls(void) { return BlurView.class; }

- (void)setOverlayColor:(NSString *)overlayColor {
  if (overlayColor && ![self.overlayColor isEqual:overlayColor]) {
    _overlayColor = overlayColor;
    [self setNeedsBlurEffectUpdate];
  }
}

- (void)setRadius:(NSNumber *)radius {
  if (!radius) {
    return;
  }

  // Compare the clipped value: the stored radius is always clipped.
  NSNumber *clippedRadius = [BlurUtils clipRadius:radius];
  if (![self.radius isEqualToNumber:clippedRadius]) {
    _radius = clippedRadius;
    [self setNeedsBlurEffectUpdate];
  }
}

- (void)setReducedTransparencyFallbackColor:
    (UIColor *)reducedTransparencyFallbackColor {
  if (reducedTransparencyFallbackColor &&
      ![self.reducedTransparencyFallbackColor
          isEqual:reducedTransparencyFallbackColor]) {
    _reducedTransparencyFallbackColor = reducedTransparencyFallbackColor;
    [self setNeedsFallbackViewUpdate];
  }
}

@end
