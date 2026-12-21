import { Children, useState, useLayoutEffect, forwardRef } from 'react';
import {
  findNodeHandle,
  Platform,
  StyleSheet,
  View,
  type StyleProp,
  type ViewStyle,
} from 'react-native';

import Blur from './BlurViewNativeComponent';
import type { BlurViewProps } from './@types';
import { globalStyles } from './styles';

/**
 * Style keys that the inner content view needs on Android. The outer view
 * already applies the rest of `style` (size, margin, position, transform,
 * opacity, border, ...), so applying them again would double them.
 */
const CONTENT_STYLE_KEYS: ReadonlyArray<keyof ViewStyle> = [
  'padding',
  'paddingTop',
  'paddingBottom',
  'paddingLeft',
  'paddingRight',
  'paddingStart',
  'paddingEnd',
  'paddingHorizontal',
  'paddingVertical',
  'flexDirection',
  'flexWrap',
  'justifyContent',
  'alignItems',
  'alignContent',
  'gap',
  'rowGap',
  'columnGap',
  'direction',
  'borderRadius',
  'borderTopLeftRadius',
  'borderTopRightRadius',
  'borderBottomLeftRadius',
  'borderBottomRightRadius',
  'borderTopStartRadius',
  'borderTopEndRadius',
  'borderBottomStartRadius',
  'borderBottomEndRadius',
  'borderStartStartRadius',
  'borderStartEndRadius',
  'borderEndStartRadius',
  'borderEndEndRadius',
  'borderCurve',
];

function getContentStyle(style: StyleProp<ViewStyle>): ViewStyle {
  const flattened = StyleSheet.flatten(style) ?? {};
  const contentStyle: Record<string, unknown> = {};

  for (const key of CONTENT_STYLE_KEYS) {
    if (flattened[key] !== undefined) contentStyle[key] = flattened[key];
  }

  return contentStyle as ViewStyle;
}

/**
 * @description The `BlurView` component is a React Native component that
 * provides a native blur effect to its children.
 *
 * @see https://github.com/DanielAraldi/react-native-blur-view?tab=readme-ov-file#blurview
 *
 * @since 0.1.0
 *
 * @example
 * ```tsx
 * import React, { useRef } from 'react';
 * import { View, Text } from 'react-native';
 * import { BlurView, BlurTarget } from '@danielsaraldi/react-native-blur-view';
 * import { styles } from './styles';
 *
 * const MyComponent = () => {
 *   const blurTargetRef = useRef<View | null>(null);
 *
 *   return (
 *     <View style={styles.container}>
 *       <BlurTarget ref={blurTargetRef} style={styles.blurTarget} />
 *
 *       <BlurView blurTarget={blurTargetRef} style={styles.blurView}>
 *         <Text style={styles.blurText}>Blurred Content</Text>
 *       </BlurView>
 *     </View>
 *   );
 * };
 * ```
 */
export const BlurView = forwardRef<View, BlurViewProps>((props, ref) => {
  const {
    type = 'light',
    radius = 20,
    downscaleFactor = 6,
    reducedTransparencyFallbackColor = 'white',
    blurTarget,
    style,
    children,
    overlayColor,
    androidColor,
    ...rest
  } = props;

  const [targetId, setTargetId] = useState<number | undefined>(undefined);

  const isAndroid = Platform.OS === 'android';
  const backgroundColor = { backgroundColor: overlayColor };
  const common = {
    ref,
    radius,
    androidColor,
    downscaleFactor,
    targetId: isAndroid ? targetId : undefined,
    reducedTransparencyFallbackColor,
    overlayColor: type,
  };

  // On Android, the children are inside the native blur view, so the view
  // props go to it. On iOS, the children are siblings of the native blur view,
  // so they go to the container that wraps both. `ref` stays on the native
  // blur view on both platforms: Reanimated animated props and
  // `setNativeProps` update the view behind `ref`.
  const blurViewProps = isAndroid ? rest : undefined;
  const containerProps = isAndroid ? undefined : rest;

  // eslint-disable-next-line react-hooks/exhaustive-deps
  useLayoutEffect(() => {
    if (!isAndroid) return;

    const node = blurTarget?.current
      ? findNodeHandle(blurTarget.current)
      : null;
    const newTargetId = node || undefined;

    if (newTargetId !== targetId) setTargetId(newTargetId);
  });

  if (!Children.count(children)) {
    return (
      <View style={[globalStyles.container, style]} {...containerProps}>
        <Blur
          style={[globalStyles.absoluteFill, backgroundColor]}
          {...common}
          {...blurViewProps}
        />
      </View>
    );
  }

  return (
    <View
      style={[globalStyles.container, style, !isAndroid && backgroundColor]}
      {...containerProps}
    >
      {isAndroid ? (
        <Blur style={globalStyles.absoluteFill} {...common} {...blurViewProps}>
          <View
            style={[
              globalStyles.content,
              globalStyles.expand,
              getContentStyle(style),
              backgroundColor,
            ]}
          >
            {children}
          </View>
        </Blur>
      ) : (
        <>
          <Blur style={globalStyles.absoluteFill} {...common} />

          {children}
        </>
      )}
    </View>
  );
});
