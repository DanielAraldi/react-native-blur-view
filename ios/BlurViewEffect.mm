#import <objc/runtime.h>

#import "BlurViewEffect.h"

@interface UIBlurEffect (Protected)

@property(nonatomic, readonly) id effectSettings;

@end

@implementation BlurViewEffect

@dynamic radius;

+ (instancetype)effectWithStyle:(UIBlurEffectStyle)style {
  id instance = [super effectWithStyle:style];
  object_setClass(instance, self);

  return instance;
}

+ (instancetype)effectWithStyle:(UIBlurEffectStyle)style
                      andRadius:(NSNumber *)radius {
  BlurViewEffect *effect = (BlurViewEffect *)[self effectWithStyle:style];
  effect.radius = radius;

  return effect;
}

- (NSNumber *)radius {
  return objc_getAssociatedObject(self, @selector(radius));
}

- (void)setRadius:(NSNumber *)radius {
  objc_setAssociatedObject(self, @selector(radius), radius,
                           OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)effectSettings {
  id settings = [super effectSettings];
  NSNumber *radius = self.radius;
  if (!settings || !radius) {
    return settings;
  }

  // `effectSettings` and its `blurRadius` key are private. If a future iOS
  // renames or removes the key, KVC throws `NSUndefinedKeyException`: keep the
  // style's own radius instead of crashing.
  @try {
    [settings setValue:radius forKey:@"blurRadius"];
  } @catch (NSException *exception) {
    if (![exception.name isEqualToString:NSUndefinedKeyException]) {
      @throw;
    }
  }

  return settings;
}

- (id)copyWithZone:(NSZone *)zone {
  id instance = [super copyWithZone:zone];
  object_setClass(instance, [self class]);
  objc_setAssociatedObject(instance, @selector(radius), self.radius,
                           OBJC_ASSOCIATION_RETAIN_NONATOMIC);

  return instance;
}

@end
