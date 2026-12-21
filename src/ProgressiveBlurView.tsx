import { forwardRef } from 'react';
import { Platform, View } from 'react-native';

import { BlurView } from './BlurView';
import ProgressiveMask from './ProgressiveMaskViewNativeComponent';
import type { ProgressiveBlurViewProps } from './@types';
import { globalStyles } from './styles';

/**
 * Number of stacked blur layers. Each layer blurs with a higher radius and
 * covers a smaller band near the `direction` edge, so the radius rises
 * gradually instead of cross-fading a sharp and a fully blurred image. Every
 * layer renders its own blur, so the cost grows with this value.
 */
const LAYERS = 4;

/**
 * @description The `ProgressiveBlurView` component is a React Native component
 * that provides a native blur effect which fades out progressively from one
 * edge of the view.
 *
 * On Android, the `blurTarget` prop is **required** for the blur effect to work
 * correctly, like in the `BlurView` component.
 *
 * @see https://github.com/DanielAraldi/react-native-blur-view?tab=readme-ov-file#progressiveblurview
 *
 * @since 3.3.0
 *
 * @example
 * ```tsx
 * import React, { useRef } from 'react';
 * import { View, Text } from 'react-native';
 * import {
 *   BlurTarget,
 *   ProgressiveBlurView,
 * } from '@danielsaraldi/react-native-blur-view';
 * import { styles } from './styles';
 *
 * const MyComponent = () => {
 *   const blurTargetRef = useRef<View | null>(null);
 *
 *   return (
 *     <View style={styles.container}>
 *       <BlurTarget ref={blurTargetRef} style={styles.blurTarget} />
 *
 *       <ProgressiveBlurView
 *         blurTarget={blurTargetRef}
 *         direction="top"
 *         offset={0.6}
 *         style={styles.progressiveBlurView}
 *       >
 *         <Text style={styles.blurText}>Blurred Content</Text>
 *       </ProgressiveBlurView>
 *     </View>
 *   );
 * };
 * ```
 */
export const ProgressiveBlurView = forwardRef<View, ProgressiveBlurViewProps>(
  (props, ref) => {
    const {
      type = 'light',
      radius = 20,
      reducedTransparencyFallbackColor = 'white',
      direction = 'top',
      offset = 1,
      style,
      children,
      overlayColor,
      blurTarget,
      downscaleFactor,
      androidColor,
      ...rest
    } = props;

    const isAndroid = Platform.OS === 'android';

    // On iOS, each blur layer masks only its effect view, so a background
    // color on it wouldn't fade. The overlay gets its own masked layer
    // instead, which also keeps it from being stacked once per layer.
    const blurProps = {
      blurTarget,
      type,
      downscaleFactor,
      androidColor,
      overlayColor: isAndroid ? overlayColor : undefined,
      reducedTransparencyFallbackColor,
      style: globalStyles.absoluteFill,
    };

    const clippedOffset = Math.min(Math.max(offset, 0), 1);

    const layers = Array.from({ length: LAYERS }, (_, index) => {
      const level = index + 1;
      const fadeStart = (clippedOffset * (LAYERS - level)) / LAYERS;
      const layerOffset = (clippedOffset * (LAYERS - level + 1)) / LAYERS;
      const isFirst = index === 0;

      return (
        <ProgressiveMask
          key={level}
          ref={isFirst ? ref : undefined}
          direction={direction}
          offset={layerOffset}
          fadeStart={fadeStart}
          style={globalStyles.absoluteFill}
          {...(isAndroid && isFirst ? rest : undefined)}
        >
          <BlurView {...blurProps} radius={(radius * level) / LAYERS} />
        </ProgressiveMask>
      );
    });

    return (
      <View
        style={[globalStyles.container, style]}
        {...(isAndroid ? undefined : rest)}
      >
        {layers}

        {!isAndroid && overlayColor !== undefined && (
          <ProgressiveMask
            direction={direction}
            offset={clippedOffset}
            style={globalStyles.absoluteFill}
          >
            <View
              style={[
                globalStyles.absoluteFill,
                { backgroundColor: overlayColor },
              ]}
            />
          </ProgressiveMask>
        )}

        {children}
      </View>
    );
  }
);
