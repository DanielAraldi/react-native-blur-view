#import "ProgressiveMaskView.h"
#import <React/RCTViewComponentView.h>

#import "BlurUtils.h"
#import "BlurView.h"

#import <React/RCTConversions.h>
#import <react/renderer/components/BlurViewSpec/ComponentDescriptors.h>
#import <react/renderer/components/BlurViewSpec/EventEmitters.h>
#import <react/renderer/components/BlurViewSpec/Props.h>
#import <react/renderer/components/BlurViewSpec/RCTComponentViewHelpers.h>

#import <React/RCTFabricComponentsPlugins.h>

using namespace facebook::react;

// Number of gradient stops used to approximate an eased falloff. A plain
// two-stop linear gradient produces a visible hard edge where it ends.
static const NSInteger kProgressiveMaskSteps = 16;

@interface ProgressiveMaskView () <RCTProgressiveMaskViewViewProtocol>

@property(nonatomic, strong) UIView *contentView;
@property(nonatomic, strong) CAGradientLayer *gradientLayer;

@end

@implementation ProgressiveMaskView {
  // While `updateProps:oldProps:` runs, the setters only mark the gradient as
  // dirty, so it is rebuilt once when `offset` and `fadeStart` change together.
  BOOL _isUpdatingProps;
  BOOL _needsGradientUpdate;

  NSHashTable<BlurView *> *_blurViews;
  NSArray *_maskColors;
  NSArray<NSNumber *> *_maskLocations;
  CGPoint _maskStartPoint;
  CGPoint _maskEndPoint;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider {
  return concreteComponentDescriptorProvider<
      ProgressiveMaskViewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame {
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps =
        std::make_shared<const ProgressiveMaskViewProps>();
    _props = defaultProps;

    _direction = @"top";
    _offset = @1.0;
    _fadeStart = @0.0;
    _blurViews = [NSHashTable weakObjectsHashTable];

    self.contentView = [[UIView alloc] initWithFrame:self.bounds];
    self.contentView.autoresizingMask =
        UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.contentView.backgroundColor = [UIColor clearColor];

    self.gradientLayer = [CAGradientLayer layer];
    self.gradientLayer.frame = self.contentView.bounds;
    self.contentView.layer.mask = self.gradientLayer;

    [self addSubview:self.contentView];

    [self updateGradient];
  }

  return self;
}

- (void)updateProps:(Props::Shared const &)props
           oldProps:(Props::Shared const &)oldProps {
  const auto &oldViewProps =
      *std::static_pointer_cast<ProgressiveMaskViewProps const>(_props);
  const auto &newViewProps =
      *std::static_pointer_cast<ProgressiveMaskViewProps const>(props);

  _isUpdatingProps = YES;

  if (oldViewProps.direction != newViewProps.direction) {
    NSString *direction =
        [NSString stringWithUTF8String:newViewProps.direction.c_str()];
    [self setDirection:direction];
  }

  if (oldViewProps.offset != newViewProps.offset) {
    NSNumber *offset = [NSNumber numberWithDouble:newViewProps.offset];
    [self setOffset:offset];
  }

  if (oldViewProps.fadeStart != newViewProps.fadeStart) {
    NSNumber *fadeStart = [NSNumber numberWithDouble:newViewProps.fadeStart];
    [self setFadeStart:fadeStart];
  }

  _isUpdatingProps = NO;

  if (_needsGradientUpdate) {
    _needsGradientUpdate = NO;
    [self updateGradient];
  }

  [super updateProps:props oldProps:oldProps];
}

- (void)updateGradient {
  CGPoint startPoint = CGPointMake(0.5, 0.0);
  CGPoint endPoint = CGPointMake(0.5, 1.0);

  if ([self.direction isEqualToString:@"bottom"]) {
    startPoint = CGPointMake(0.5, 1.0);
    endPoint = CGPointMake(0.5, 0.0);
  } else if ([self.direction isEqualToString:@"left"]) {
    startPoint = CGPointMake(0.0, 0.5);
    endPoint = CGPointMake(1.0, 0.5);
  } else if ([self.direction isEqualToString:@"right"]) {
    startPoint = CGPointMake(1.0, 0.5);
    endPoint = CGPointMake(0.0, 0.5);
  }

  CGFloat offset = self.offset.doubleValue;
  CGFloat start = MIN(self.fadeStart.doubleValue, offset);
  CGFloat range = offset - start;
  NSMutableArray *colors = [NSMutableArray array];
  NSMutableArray<NSNumber *> *locations = [NSMutableArray array];

  if (offset <= 0.0) {
    CGColorRef clear = [UIColor clearColor].CGColor;
    [colors addObjectsFromArray:@[ (__bridge id)clear, (__bridge id)clear ]];
    [locations addObjectsFromArray:@[ @0.0, @1.0 ]];
  } else {
    for (NSInteger step = 0; step <= kProgressiveMaskSteps; step++) {
      CGFloat progress = (CGFloat)step / (CGFloat)kProgressiveMaskSteps;
      CGFloat eased = progress * progress * (3.0 - 2.0 * progress);
      CGFloat alpha = 1.0 - eased;

      [colors addObject:(__bridge id)[UIColor colorWithWhite:0.0 alpha:alpha]
                            .CGColor];
      [locations addObject:@(start + progress * range)];
    }

    if (offset < 1.0) {
      [colors addObject:(__bridge id)[UIColor clearColor].CGColor];
      [locations addObject:@1.0];
    }
  }

  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  self.gradientLayer.startPoint = startPoint;
  self.gradientLayer.endPoint = endPoint;
  self.gradientLayer.colors = colors;
  self.gradientLayer.locations = locations;
  [CATransaction commit];

  _maskColors = colors;
  _maskLocations = locations;
  _maskStartPoint = startPoint;
  _maskEndPoint = endPoint;

  // With an `offset` of `0` nothing is visible: hide the content instead of
  // drawing a blur and masking it out completely.
  self.contentView.hidden = offset <= 0.0;

  for (BlurView *blurView in _blurViews) {
    [self applyMaskToBlurView:blurView];
  }
}

- (void)setNeedsGradientUpdate {
  if (_isUpdatingProps) {
    _needsGradientUpdate = YES;
  } else {
    [self updateGradient];
  }
}

- (void)applyMaskToBlurView:(BlurView *)blurView {
  [blurView setMaskColors:_maskColors
                locations:_maskLocations
               startPoint:_maskStartPoint
                 endPoint:_maskEndPoint];
}

- (void)updateMaskMode {
  // The blurs mask themselves, so the content mask is only needed when no
  // blur is registered (e.g. content that is not a `BlurView`).
  self.contentView.layer.mask = _blurViews.count > 0 ? nil : self.gradientLayer;
}

- (void)registerBlurView:(BlurView *)blurView {
  if (!blurView || [_blurViews containsObject:blurView]) {
    return;
  }

  [_blurViews addObject:blurView];
  [self applyMaskToBlurView:blurView];
  [self updateMaskMode];
}

- (void)unregisterBlurView:(BlurView *)blurView {
  if (!blurView || ![_blurViews containsObject:blurView]) {
    return;
  }

  [_blurViews removeObject:blurView];
  [blurView setMaskColors:nil
                locations:nil
               startPoint:CGPointZero
                 endPoint:CGPointZero];
  [self updateMaskMode];
}

- (void)mountChildComponentView:
            (UIView<RCTComponentViewProtocol> *)childComponentView
                          index:(NSInteger)index {
  [self.contentView insertSubview:childComponentView atIndex:index];
}

- (void)unmountChildComponentView:
            (UIView<RCTComponentViewProtocol> *)childComponentView
                            index:(NSInteger)index {
  [childComponentView removeFromSuperview];
}

- (void)layoutSubviews {
  [super layoutSubviews];

  self.contentView.frame = self.bounds;

  // The mask layer is not part of the layer tree, so it is not resized
  // automatically. Disable implicit animations to keep it in sync.
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  self.gradientLayer.frame = self.contentView.bounds;
  [CATransaction commit];
}

- (void)dealloc {
  if (self.contentView) {
    self.contentView.layer.mask = nil;
    [self.contentView removeFromSuperview];
    self.contentView = nil;
  }

  self.gradientLayer = nil;
}

Class<RCTComponentViewProtocol> ProgressiveMaskViewCls(void) {
  return ProgressiveMaskView.class;
}

- (void)setDirection:(NSString *)direction {
  NSString *normalized = [BlurUtils progressiveDirection:direction];
  if (![self.direction isEqualToString:normalized]) {
    _direction = normalized;
    [self setNeedsGradientUpdate];
  }
}

- (void)setOffset:(NSNumber *)offset {
  NSNumber *clipped = [BlurUtils clipOffset:offset];
  if (![self.offset isEqualToNumber:clipped]) {
    _offset = clipped;
    [self setNeedsGradientUpdate];
  }
}

- (void)setFadeStart:(NSNumber *)fadeStart {
  NSNumber *clipped = [BlurUtils clipFadeStart:fadeStart];
  if (![self.fadeStart isEqualToNumber:clipped]) {
    _fadeStart = clipped;
    [self setNeedsGradientUpdate];
  }
}

@end
