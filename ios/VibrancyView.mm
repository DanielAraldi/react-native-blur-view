#import "VibrancyView.h"
#import <React/RCTViewComponentView.h>

#import "BlurUtils.h"
#import "BlurViewEffect.h"

#import <React/RCTConversions.h>
#import <react/renderer/components/BlurViewSpec/ComponentDescriptors.h>
#import <react/renderer/components/BlurViewSpec/EventEmitters.h>
#import <react/renderer/components/BlurViewSpec/Props.h>
#import <react/renderer/components/BlurViewSpec/RCTComponentViewHelpers.h>

#import <React/RCTFabricComponentsPlugins.h>

using namespace facebook::react;

@interface VibrancyView () <RCTVibrancyViewViewProtocol>

@end

@implementation VibrancyView {
  // While `updateProps:oldProps:` runs, the setters only mark what changed, so
  // the effect is rebuilt once even when several props change together.
  BOOL _isUpdatingProps;
  BOOL _needsVibrancyEffectUpdate;
  BOOL _needsFallbackViewUpdate;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider {
  return concreteComponentDescriptorProvider<VibrancyViewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame {
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps =
        std::make_shared<const VibrancyViewProps>();
    _props = defaultProps;

    self.clipsToBounds = YES;
    _overlayColor = @"light";
    _effectStyle = @"label";
    _reducedTransparencyFallbackColor = [UIColor whiteColor];
    _radius = @20;

    self.blurEffectView = [[UIVisualEffectView alloc] init];
    self.blurEffectView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.blurEffectView.frame = self.bounds;

    self.vibrancyEffect = [[UIVibrancyEffect alloc] init];
    self.vibrancyEffectView = [[UIVisualEffectView alloc] init];
    self.vibrancyEffectView.frame = self.blurEffectView.bounds;
    self.vibrancyEffectView.autoresizingMask =
        self.blurEffectView.autoresizingMask;

    self.reducedTransparencyFallbackView = [[UIView alloc] init];
    self.reducedTransparencyFallbackView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.reducedTransparencyFallbackView.frame = frame;
    self.reducedTransparencyFallbackView.userInteractionEnabled = NO;

    [self.blurEffectView.contentView addSubview:self.vibrancyEffectView];
    [self addSubview:self.blurEffectView];

    [self updateFallbackView];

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
      *std::static_pointer_cast<VibrancyViewProps const>(_props);
  const auto &newViewProps =
      *std::static_pointer_cast<VibrancyViewProps const>(props);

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

  if (oldViewProps.effectStyle != newViewProps.effectStyle) {
    NSString *effectStyle =
        [NSString stringWithUTF8String:newViewProps.effectStyle.c_str()];
    [self setEffectStyle:effectStyle];
  }

  if (oldViewProps.reducedTransparencyFallbackColor !=
      newViewProps.reducedTransparencyFallbackColor) {
    UIColor *reducedTransparencyFallbackColor = RCTUIColorFromSharedColor(
        newViewProps.reducedTransparencyFallbackColor);
    [self setReducedTransparencyFallbackColor:reducedTransparencyFallbackColor];
  }

  _isUpdatingProps = NO;

  // `updateFallbackView` also rebuilds the effect, so one call covers both.
  if (_needsFallbackViewUpdate) {
    _needsFallbackViewUpdate = NO;
    _needsVibrancyEffectUpdate = NO;
    [self updateFallbackView];
  } else if (_needsVibrancyEffectUpdate) {
    _needsVibrancyEffectUpdate = NO;
    [self updateVibrancyEffect];
  }

  [super updateProps:props oldProps:oldProps];
}

- (void)setNeedsVibrancyEffectUpdate {
  if (_isUpdatingProps) {
    _needsVibrancyEffectUpdate = YES;
  } else {
    [self updateVibrancyEffect];
  }
}

- (void)setNeedsFallbackViewUpdate {
  if (_isUpdatingProps) {
    _needsFallbackViewUpdate = YES;
  } else {
    [self updateFallbackView];
  }
}

/**
 * Only a partial effect (`0 < radius < 100`) needs a paused animator. The
 * animator is lost when the view leaves the window or the app goes to the
 * background, so only then must the effect be rebuilt.
 */
- (BOOL)needsBlurAnimator {
  CGFloat fraction = self.radius.doubleValue / 100.0;
  return fraction > 0.0 && fraction < 1.0 &&
         ![self isReduceTransparencyEnabled];
}

- (BOOL)isReduceTransparencyEnabled {
  return UIAccessibilityIsReduceTransparencyEnabled() == YES &&
         self.reducedTransparencyFallbackColor != NULL;
}

- (void)updateFallbackView {
  self.reducedTransparencyFallbackView.backgroundColor =
      self.reducedTransparencyFallbackColor;

  if ([self isReduceTransparencyEnabled]) {
    if (self.reducedTransparencyFallbackView.superview != self) {
      [self insertSubview:self.reducedTransparencyFallbackView atIndex:0];
    }
  } else {
    [self.reducedTransparencyFallbackView removeFromSuperview];
  }

  [self updateVibrancyEffect];
}

- (void)updateVibrancyEffect {
  [self stopBlurAnimator];
  self.blurEffectView.effect = nil;
  self.vibrancyEffectView.effect = nil;

  // With Reduce Transparency on, the effect views stay as plain containers
  // over the fallback color.
  if ([self isReduceTransparencyEnabled]) {
    return;
  }

  UIBlurEffectStyle blurEffectStyle =
      [BlurUtils blurEffectStyle:self.overlayColor];
  self.blurEffect = [BlurViewEffect effectWithStyle:blurEffectStyle
                                          andRadius:self.radius];

  if (@available(iOS 13.0, *)) {
#if TARGET_OS_TV
    self.vibrancyEffect =
        [UIVibrancyEffect effectForBlurEffect:self.blurEffect];
#else
    UIVibrancyEffectStyle vibrancyEffectStyle =
        [BlurUtils vibrancyEffectStyle:self.effectStyle];
    self.vibrancyEffect =
        [UIVibrancyEffect effectForBlurEffect:self.blurEffect
                                        style:vibrancyEffectStyle];
#endif
  } else {
    self.vibrancyEffect =
        [UIVibrancyEffect effectForBlurEffect:self.blurEffect];
  }

  CGFloat fraction = self.radius.doubleValue / 100.0;

  // The animator scales only the blur, not the vibrancy. Without this, a
  // `radius` of `0` removes the blur but keeps the vibrancy tint.
  if (fraction <= 0.0) {
    return;
  }

  if (fraction >= 1.0) {
    self.blurEffectView.effect = self.blurEffect;
    self.vibrancyEffectView.effect = self.vibrancyEffect;
    return;
  }

  // A paused animator created before the view is on screen is not honored by
  // UIVisualEffectView, which renders the full effect instead. Wait for
  // didMoveToWindow.
  if (!self.window) {
    return;
  }

  __weak UIVisualEffectView *blurEffectView = self.blurEffectView;
  __weak UIVisualEffectView *vibrancyEffectView = self.vibrancyEffectView;
  UIBlurEffect *blurEffect = self.blurEffect;
  UIVibrancyEffect *vibrancyEffect = self.vibrancyEffect;
  self.blurAnimator = [[UIViewPropertyAnimator alloc]
      initWithDuration:1.0
                 curve:UIViewAnimationCurveLinear
            animations:^{
              blurEffectView.effect = blurEffect;
              vibrancyEffectView.effect = vibrancyEffect;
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

  __weak VibrancyView *weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    VibrancyView *strongSelf = weakSelf;
    if (strongSelf && strongSelf.window && !strongSelf.blurAnimator &&
        [strongSelf needsBlurAnimator]) {
      [strongSelf updateVibrancyEffect];
    }
  });
}

- (void)didMoveToWindow {
  [super didMoveToWindow];

  if (!self.window) {
    [self stopBlurAnimator];
    return;
  }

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

- (void)reduceTransparencyStatusDidChange:
    (__unused NSNotification *)notification {
  [self updateFallbackView];
}

- (void)mountChildComponentView:
            (UIView<RCTComponentViewProtocol> *)childComponentView
                          index:(NSInteger)index {
  childComponentView.translatesAutoresizingMaskIntoConstraints = TRUE;

  [self.vibrancyEffectView.contentView insertSubview:childComponentView
                                             atIndex:index];
}

- (void)unmountChildComponentView:
            (UIView<RCTComponentViewProtocol> *)childComponentView
                            index:(NSInteger)index {
  [childComponentView removeFromSuperview];
}

- (void)layoutSubviews {
  [super layoutSubviews];

  if (self.reducedTransparencyFallbackView) {
    self.reducedTransparencyFallbackView.frame = self.bounds;
  }

  if (self.blurEffectView) {
    self.blurEffectView.frame = self.bounds;
  }

  if (self.vibrancyEffectView) {
    self.vibrancyEffectView.frame = self.blurEffectView.bounds;
  }
}

- (void)dealloc {
  [[NSNotificationCenter defaultCenter] removeObserver:self];

  [self stopBlurAnimator];

  if (self.reducedTransparencyFallbackView) {
    [self.reducedTransparencyFallbackView removeFromSuperview];
    self.reducedTransparencyFallbackView = nil;
  }

  if (self.vibrancyEffectView) {
    [self.vibrancyEffectView removeFromSuperview];
    self.vibrancyEffectView = nil;
  }

  if (self.blurEffectView) {
    [self.blurEffectView removeFromSuperview];
    self.blurEffectView = nil;
  }

  if (self.vibrancyEffect) {
    self.vibrancyEffect = nil;
  }

  if (self.blurEffect) {
    self.blurEffect = nil;
  }
}

Class<RCTComponentViewProtocol> VibrancyViewCls(void) {
  return VibrancyView.class;
}

- (void)setOverlayColor:(NSString *)overlayColor {
  if (overlayColor && ![self.overlayColor isEqual:overlayColor]) {
    _overlayColor = overlayColor;
    [self setNeedsVibrancyEffectUpdate];
  }
}

- (void)setEffectStyle:(NSString *)effectStyle {
  if (effectStyle && ![self.effectStyle isEqual:effectStyle]) {
    _effectStyle = effectStyle;
    [self setNeedsVibrancyEffectUpdate];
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
    [self setNeedsVibrancyEffectUpdate];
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
