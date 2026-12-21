# @danielsaraldi/react-native-blur-view 🌫️

A simple blur view in react native based on [@react-native-community/blur](https://github.com/margelo/react-native-blur).

Support react navigation bottom tabs, animation transitions with [react-native-screens](https://github.com/software-mansion/react-native-screens), [react-native-reanimated](https://github.com/software-mansion/react-native-reanimated/), [react-native-navigation](https://github.com/wix/react-native-navigation) and Modals 😁.

> [!WARNING]
> [StickyHeaderComponent](https://reactnative.dev/docs/scrollview#stickyheadercomponent) isn't supported in Android!

<div align="center">
  <p>
    <img alt="GitHub package.json version" src="https://img.shields.io/github/package-json/v/DanielAraldi/react-native-blur-view?style=flat&color=brightgreen" />
    <img alt="Unpacked size" src="https://img.shields.io/npm/unpacked-size/%40danielsaraldi%2Freact-native-blur-view?style=flat&color=brightgreen" />
    <img alt="NPM Downloads" src="https://img.shields.io/npm/dm/%40danielsaraldi%2Freact-native-blur-view?style=flat" />
  </p>
</div>

<p align="center">
  <img
    height="756px"
    hspace="8"
    src="./.github/previews/ios.gif"
    alt="React Native Blur View on iOS"
  />
  <img
    height="756px"
    hspace="8"
    src="./.github/previews/android.gif"
    alt="React Native Blur View on Android"
  />
</p>

## Summary

- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
  - [Using Lists](#using-lists)
  - [Using Modal](#using-modal)
  - [Using Image Background](#using-image-background)
  - [Using Bottom Tabs](#using-bottom-tabs)
- [Components](#components)
  - [`BlurView`](#blurview)
    - [Properties](#properties)
  - [`ProgressiveBlurView`](#progressiveblurview)
    - [Properties](#properties-1)
  - [`BlurTarget`](#blurtarget)
    - [Properties](#properties-2)
  - [`VibrancyView`](#vibrancyview)
    - [Properties](#properties-3)
- [Types](#types)
  - [Blur Types](#blur-types)
  - [Directions](#directions)
  - [Effect Styles](#effect-styles)
- [Migrate to 3.x](#migrate-to-3x)
  - [Why This Change?](#why-this-change)
- [Platform Differences](#platform-differences)
  - [Android](#android)
  - [iOS](#ios)
- [Expo](#expo)
- [TypeScript Support](#typescript-support)
- [Others Libraries](#others-libraries)
- [Contributing](#contributing)
- [License](#license)

## Requirements

| Requirement        | Minimum version                                                                                  |
| ------------------ | ------------------------------------------------------------------------------------------------ |
| React Native       | [New Architecture](https://reactnative.dev/blog/2024/10/23/the-new-architecture-is-here) enabled |
| iOS/tvOS           | `15.1`                                                                                           |
| Android/Android TV | `7.0` (API level `24`)                                                                           |

- **New Architecture only**: The old architecture isn't supported.
- **TV platforms**: To run on Apple TV or Android TV, your app must use [`react-native-tvos`](https://github.com/react-native-tvos/react-native-tvos).
- **Expo**: Expo Go isn't supported, since this package contains native code. See the [Expo](#expo) section.

## Installation

```sh
npm install @danielsaraldi/react-native-blur-view
# or
yarn add @danielsaraldi/react-native-blur-view
# or
pnpm add @danielsaraldi/react-native-blur-view
# or
bun add @danielsaraldi/react-native-blur-view
```

Install native dependencies (**iOS only**):

```sh
cd ios && pod install && cd ..
# or
npx react-native spm add --deintegrate
```

## Usage

```tsx
import { useRef } from 'react';
import { ScrollView, Text, View } from 'react-native';
import { BlurView, BlurTarget } from '@danielsaraldi/react-native-blur-view';
// ...

export default function App() {
  const targetRef = useRef<View | null>(null);
  // ...

  return (
    <>
      <BlurView blurTarget={targetRef} style={styles.blurView}>
        <Text style={styles.text}>BlurView</Text>
      </BlurView>

      <BlurTarget ref={targetRef} style={styles.blurTarget}>
        <ScrollView
          style={styles.scrollView}
          contentContainerStyle={styles.contentContainer}
          showsVerticalScrollIndicator={false}
        >
          {/* ... */}
        </ScrollView>
      </BlurTarget>
    </>
  );
}
```

### Using lists

You must add `BlurView` elements inside the list, and the content behind should be added as a child of the `BlurTarget` component. Check an example using `ScrollView` below:

```tsx
import { useRef } from 'react';
import { Image, ScrollView, Text, View } from 'react-native';
import { BlurView, BlurTarget } from '@danielsaraldi/react-native-blur-view';
// ...

export function MyScreen() {
  const targetRef = useRef<View | null>(null);
  // ...

  return (
    <View style={styles.container}>
      <BlurTarget ref={targetRef} style={styles.blurTarget}>
        <View style={styles.background}>
          <Image style={styles.image} source={BACKGROUND} resizeMode="cover" />
        </View>
      </BlurTarget>

      <ScrollView
        style={styles.scrollView}
        contentContainerStyle={styles.contentContainer}
        showsVerticalScrollIndicator={false}
      >
        <BlurView blurTarget={targetRef} style={styles.blurView}>
          <Text style={styles.text}>BlurView 1</Text>
        </BlurView>

        <BlurView blurTarget={targetRef} style={styles.blurView}>
          <Text style={styles.text}>BlurView 2</Text>
        </BlurView>

        <BlurView blurTarget={targetRef} style={styles.blurView}>
          <Text style={styles.text}>BlurView 3</Text>
        </BlurView>

        {/* ... */}
      </ScrollView>
    </View>
  );
}
```

### Using `Modal`

You must add `BlurTarget` as a parent of the content screen because it will be the **target** of blur. The `BlurView` component must be used inside `Modal` for the blur effect to work correctly.

```tsx
import { useRef, useState } from 'react';
import { Modal, View } from 'react-native';
import { BlurTarget, BlurView } from '@danielsaraldi/react-native-blur-view';
// ...

export function MyScreen() {
  const [isOpenModal, setIsOpenModal] = useState<boolean>(false);
  const targetRef = useRef<View | null>(null);
  // ...

  return (
    <>
      <Modal
        transparent
        statusBarTranslucent
        navigationBarTranslucent
        hardwareAccelerated
        visible={isOpenModal}
        onRequestClose={() => setIsOpenModal(false)}
        style={styles.modal}
      >
        <BlurView blurTarget={targetRef} style={styles.blurView} />

        <View style={styles.modalContent}>{/* ... */}</View>
      </Modal>

      <BlurTarget ref={targetRef} style={styles.blurTarget}>
        {/* ... */}
      </BlurTarget>
    </>
  );
}
```

### Using image background

You must add `BlurTarget` as a parent of the image because it will be the **target** of blur. The `BlurView` component must be used as a **sibling** of `BlurTarget` for the blur effect to work correctly.

> [!WARNING]
> Avoid using [`ImageBackground`](https://reactnative.dev/docs/imagebackground) as the blur background. Its implementation is a minimal wrapper, and the React Native docs recommend building your own component instead. Use a `View` with an `Image` inside it, as shown below.

```tsx
import { useRef } from 'react';
import { Image, View } from 'react-native';
import { BlurTarget, BlurView } from '@danielsaraldi/react-native-blur-view';
// ...

export function MyScreen() {
  const targetRef = useRef<View | null>(null);
  // ...

  return (
    <>
      <View style={styles.blurViewWrapper}>
        <BlurView
          blurTarget={targetRef}
          style={styles.blurView}
          downscaleFactor={4}
        >
          {/** ... **/}
        </BlurView>
      </View>

      <BlurTarget ref={targetRef} style={styles.blurTarget}>
        <View style={styles.background}>
          <Image
            style={styles.image}
            source={{ uri: 'https://picsum.photos/seed/picsum/600/900' }}
            resizeMode="cover"
          />
        </View>
      </BlurTarget>
    </>
  );
}
```

### Using bottom tabs

You must add `BlurTarget` as a parent of the tab navigator because it will be the **target** of blur. Hide the default tab bar with `tabBar={() => null}` and render your own tab bar inside a `BlurView` as a **sibling** of `BlurTarget` for the blur effect to work correctly.

```tsx
import { useRef } from 'react';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { BlurTarget, BlurView } from '@danielsaraldi/react-native-blur-view';
// ...

const Tab = createBottomTabNavigator();

export function MyTabs({ navigation }) {
  const targetRef = useRef<View | null>(null);
  // ...

  return (
    <View style={styles.container}>
      <BlurTarget ref={targetRef} style={StyleSheet.absoluteFill}>
        <Tab.Navigator
          tabBar={() => null}
          screenOptions={{ headerShown: false }}
        >
          <Tab.Screen name="Home" component={HomeScreen} />
          <Tab.Screen name="Profile" component={ProfileScreen} />
        </Tab.Navigator>
      </BlurTarget>

      <BlurView blurTarget={targetRef} radius={40} style={styles.tabBar}>
        <Pressable
          onPress={() => navigation.navigate('MyTabs', { screen: 'Home' })}
        >
          <Text>Home</Text>
        </Pressable>

        <Pressable
          onPress={() => navigation.navigate('MyTabs', { screen: 'Profile' })}
        >
          <Text>Profile</Text>
        </Pressable>
      </BlurView>
    </View>
  );
}
```

## Components

### `BlurView`

The `BlurView` component extends the same properties of a `View` component. The `blurTarget` prop is **required** for the Android blur effect to work correctly.

#### Properties

| Property                           | Description                                                                                 | Default     | Platform |
| ---------------------------------- | ------------------------------------------------------------------------------------------- | ----------- | -------- |
| `blurTarget`                       | Ref of the `BlurTarget` component to be identified by the `BlurView` component in the tree. | `undefined` | Android  |
| `type`                             | [Blur type](#blur-types) of the overlay.                                                    | `light`     | All      |
| `radius`                           | Blur radius `0` - `100`.                                                                    | `20.0`      | All      |
| `downscaleFactor`                  | Downscale factor `1` - `100`.                                                               | `6.0`       | Android  |
| `overlayColor`                     | Add the overlay color to the component.                                                     | `undefined` | All      |
| `androidColor`                     | Overrides the `type` property color.                                                        | `undefined` | Android  |
| `reducedTransparencyFallbackColor` | Background color for the blur effect when reduced transparency is enabled.                  | `white`     | iOS      |

When a value out of range is provided for the `radius` (`0` - `100`) or `downscaleFactor` (`1` - `100`) property, the value is clipped.

### `ProgressiveBlurView`

The `ProgressiveBlurView` component extends the same properties of a `View` component.

It applies a blur effect that is strongest at the `direction` edge and fades out towards the opposite edge. Like the `BlurView` component, the `blurTarget` prop is **required** for the Android blur effect to work correctly. Children aren't affected by the progressive effect.

The effect is built from four stacked blur layers. Each layer has a higher radius and covers a smaller band near the `direction` edge, so the radius rises gradually instead of cross-fading a sharp image and a fully blurred one. Each layer renders its own blur, so a `ProgressiveBlurView` costs more to render than a `BlurView` of the same size.

#### Properties

| Property                           | Description                                                                                            | Default     | Platform |
| ---------------------------------- | ------------------------------------------------------------------------------------------------------ | ----------- | -------- |
| `blurTarget`                       | Ref of the `BlurTarget` component to be identified by the `ProgressiveBlurView` component in the tree. | `undefined` | Android  |
| `type`                             | [Blur type](#blur-types) of the overlay.                                                               | `light`     | All      |
| `radius`                           | Blur radius `0` - `100`.                                                                               | `20.0`      | All      |
| `downscaleFactor`                  | Downscale factor `1` - `100`.                                                                          | `6.0`       | Android  |
| `direction`                        | [Direction](#directions) edge where the blur effect starts.                                            | `top`       | All      |
| `offset`                           | How much of the view is covered by the blur, measured from the `direction` edge `0` - `1`.             | `1.0`       | All      |
| `overlayColor`                     | Add the overlay color to the component.                                                                | `undefined` | All      |
| `androidColor`                     | Overrides the `type` property color.                                                                   | `undefined` | Android  |
| `reducedTransparencyFallbackColor` | Background color for the blur effect when reduced transparency is enabled.                             | `white`     | iOS      |

When a value out of range is provided for the `radius` (`0` - `100`) or `downscaleFactor` (`1` - `100`) property, the value is clipped.

When a value less than `0` or greater than `1` is provided for the `offset` property, the `offset` is clipped. An `offset` of `0` disables the effect, and an `offset` of `1` fades the effect across the whole view.

### `BlurTarget`

The `BlurTarget` component extends the same properties of a `View` component.

This component is available for **Android only**. It's useful because we use [Dimezis's 4v library](https://github.com/Dimezis/BlurView) to apply the blur effect, so its implementation is slightly different than on iOS. The `BlurTarget` component is a common `View` in iOS.

The `BlurTarget` may not contain a `BlurView` that targets the same `BlurTarget`. The `BlurTarget` may contain other `BlurTargets` and `BlurViews` though.

#### Properties

| Property | Description                                                                                 | Default     | Platform |
| -------- | ------------------------------------------------------------------------------------------- | ----------- | -------- |
| `ref`    | Ref of the `BlurTarget` component to be identified by the `BlurView` component in the tree. | `undefined` | Android  |

### `VibrancyView`

The `VibrancyView` component extends the same properties of a `View` component.

This component is available for **iOS only**. It applies a vibrancy effect to child content. On Android, the `VibrancyView` component is a common `View`. The `effectStyle` property **isn't supported** on tvOS.

#### Properties

| Property                           | Description                                                                    | Default     | Platform |
| ---------------------------------- | ------------------------------------------------------------------------------ | ----------- | -------- |
| `type`                             | [Blur type](#blur-types) of the overlay.                                       | `light`     | iOS      |
| `effectStyle`                      | [Effect style](#effect-styles) to vibrancy content.                            | `label`     | iOS      |
| `radius`                           | Blur radius `0` - `100`.                                                       | `20.0`      | iOS      |
| `overlayColor`                     | Add the overlay color to the component.                                        | `undefined` | iOS      |
| `reducedTransparencyFallbackColor` | Background color for the vibrancy effect when reduced transparency is enabled. | `white`     | iOS      |

When a value less than `0` or greater than `100` is provided for the `radius` property, the `radius` is clipped. A `radius` of `0` removes both the blur and the vibrancy effect, so the children render without vibrancy.

When reduced transparency is enabled, the children render without vibrancy over the `reducedTransparencyFallbackColor`.

## Types

These are all available types.

### Blur Types

On iOS, all types are supported, but on Android, the types are simulated using RGBA colors.

| Property                    | Description                                                                                                             | Platform |
| --------------------------- | ----------------------------------------------------------------------------------------------------------------------- | -------- |
| `extra-light`               | The area of the view is lighter than the underlying view.                                                               | All      |
| `light`                     | The area of the view is the same approximate lightness of the underlying view.                                          | All      |
| `dark`                      | The area of the view is darker than the underlying view.                                                                | All      |
| `extra-dark`                | The area of the view is even more dark than the underlying view. (**tvOS >= 10**)                                       | All      |
| `regular`                   | A regular blur style that adapts to the user interface style. (**iOS >= 10**)                                           | All      |
| `prominent`                 | A blur style for making content more prominent that adapts to the user interface style. (**iOS >= 10**)                 | All      |
| `chrome-material`           | An adaptable blur effect that creates the appearance of the system chrome. (**iOS >= 13**)                              | All      |
| `material`                  | An adaptable blur effect that creates the appearance of a material with normal thickness. (**iOS >= 13**)               | All      |
| `thick-material`            | An adaptable blur effect that creates the appearance of a material that’s thicker than normal. (**iOS >= 13**)          | All      |
| `thin-material`             | An adaptable blur effect that creates the appearance of a thin material. (**iOS >= 13**)                                | All      |
| `ultra-thin-material`       | An adaptable blur effect that creates the appearance of an ultra-thin material. (**iOS >= 13**)                         | All      |
| `chrome-material-light`     | A blur effect that creates the appearance of the system chrome and is always light. (**iOS >= 13**)                     | All      |
| `material-light`            | A blur effect that creates the appearance of a material with normal thickness and is always light. (**iOS >= 13**)      | All      |
| `thick-material-light`      | A blur effect that creates the appearance of a material that’s thicker than normal and is always light. (**iOS >= 13**) | All      |
| `thin-material-light`       | A blur effect that creates the appearance of a thin material and is always light. (**iOS >= 13**)                       | All      |
| `ultra-thin-material-light` | A blur effect that creates the appearance of an ultra-thin material and is always light. (**iOS >= 13**)                | All      |
| `chrome-material-dark`      | A blur effect that creates the appearance of the system chrome and is always dark. (**iOS >= 13**)                      | All      |
| `material-dark`             | A blur effect that creates the appearance of a material with normal thickness and is always dark. (**iOS >= 13**)       | All      |
| `thick-material-dark`       | A blur effect that creates the appearance of a material that’s thicker than normal and is always dark. (**iOS >= 13**)  | All      |
| `thin-material-dark`        | A blur effect that creates the appearance of a thin material and is always dark. (**iOS >= 13**)                        | All      |
| `ultra-thin-material-dark`  | A blur effect that creates the appearance of an ultra-thin material and is always dark. (**iOS >= 13**)                 | All      |

Learn more about blur types [here](https://developer.apple.com/documentation/uikit/uiblureffect/style).

### Directions

The edge of the view where a progressive effect starts. The effect is strongest at this edge and fades out towards the opposite edge. This property is available in the `ProgressiveBlurView` component. An unknown value falls back to `top`.

| Property | Description                                                              | Platform |
| -------- | ------------------------------------------------------------------------ | -------- |
| `top`    | The effect starts at the top edge and fades out towards the bottom edge. | All      |
| `bottom` | The effect starts at the bottom edge and fades out towards the top edge. | All      |
| `left`   | The effect starts at the left edge and fades out towards the right edge. | All      |
| `right`  | The effect starts at the right edge and fades out towards the left edge. | All      |

### Effect Styles

On iOS, all effect styles are supported. This property is available in the `VibrancyView` component, it's **iOS only**.

| Property           | Description                                                                             | Platform |
| ------------------ | --------------------------------------------------------------------------------------- | -------- |
| `label`            | A style for labels containing primary content. (**iOS >= 13**)                          | iOS      |
| `secondary-label`  | A style for labels containing secondary content. (**iOS >= 13**)                        | iOS      |
| `tertiary-label`   | A style for labels containing tertiary content. (**iOS >= 13**)                         | iOS      |
| `quaternary-label` | A style for labels containing quaternary content. (**iOS >= 13**)                       | iOS      |
| `fill`             | A style for views with large filled areas containing primary content. (**iOS >= 13**)   | iOS      |
| `secondary-fill`   | A style for views with large filled areas containing secondary content. (**iOS >= 13**) | iOS      |
| `tertiary-fill`    | A style for views with large filled areas containing tertiary content. (**iOS >= 13**)  | iOS      |
| `separator`        | A style for separator lines. (**iOS >= 13**)                                            | iOS      |

- Label styles show progressive opacity drops from full white to near-invisible.
- Fill styles show translucent rectangles at decreasing opacity levels.
- Separator style is specifically for thin, translucent separator lines.

Learn more about effect styles [here](https://developer.apple.com/documentation/uikit/uivibrancyeffectstyle).

## Migrate to 3.x

> [!WARNING]
> Version 3.0.0 introduces significant API changes on Android and iOS applications. If you're upgrading from 2.x, please read this section carefully.

In version 3.0.0, the `x-light` blur `type` has been renamed to `extra-light` in the `BlurView` and `VibrancyView` components:

```tsx
// ❌ Old API (v2.x) - Deprecated
<BlurView blurTarget={targetRef} type='x-light' style={styles.blurView}>
  {/** ... **/}
</BlurView>

// ✅ New API (v3.0.0) - Current
<BlurView blurTarget={targetRef} type='extra-light' style={styles.blurView}>
  {/** ... **/}
</BlurView>
```

A new `type` of blur called `extra-dark` has been added to the `BlurView` and `VibrancyView` components. Below is a small example:

```tsx
// ✅ New type (v3.0.0) - Current
<BlurView blurTarget={targetRef} type="extra-dark" style={styles.blurView}>
  {/** ... **/}
</BlurView>
```

### Why This Change?

This version focused exclusively on full TV device support. The main changes are listed below:

- **New support**: Added full support for Android TV and Apple TV.
- **Types**: The `BlurView` and `VibrancyView` component types have undergone minor changes:
  - **Renaming**: Renamed `x-light` to `extra-light`.
  - **New type**: Added a new `extra-dark` type.
- **Runtime**: Bump Node.js version from `20.x` to `22.x`.

## Platform Differences

### Android

On Android platforms, the component utilizes the [BlurView](https://github.com/Dimezis/BlurView) library to offer native blur effects with hardware-accelerated rendering.

For every blur type, the overlay color opacity is scaled by `radius / 100` to match the iOS effect intensity. At the default `radius` of `20`, the overlay is faint, so `extra-light`, `light`, `dark`, and `extra-dark` look alike. Use a higher `radius` for a stronger tint. This doesn't apply when `androidColor` is provided.

The `androidColor` property can be useful when you want to achieve a specific look or match the blur effect to other elements in your app. It **overrides** the `type` property.

[Sticky header component](https://reactnative.dev/docs/scrollview#stickyheadercomponent) **isn't** supported!

Only components based on [`TextureView`](https://source.android.com/docs/core/graphics/arch-tv) are supported. Components that use [`SurfaceView`](https://developer.android.com/reference/android/view/SurfaceView) aren't supported by the BlurView third-party library.

### iOS

On iOS, all types are supported by default. However, on Android they are RGBA colors to simulate the same blur color.

The `extra-dark` blur type is not natively available on iOS, so it falls back to the `dark` blur type.

For `regular`, `prominent`, and material blur types, the `radius` property controls the strength of the whole effect (blur, tint, and saturation) as a percentage (`radius / 100`), since these types don't support a custom blur radius. A `radius` of `100` keeps the native strength of the blur type, which can't be exceeded. A `radius` of `0` draws no blur.

When reduced transparency is enabled, the `BlurView`, `ProgressiveBlurView`, and `VibrancyView` components show the `reducedTransparencyFallbackColor` instead of the effect. They follow changes to this setting while the app is running.

In the `ProgressiveBlurView` component, each blur layer also blurs the layers below it. So the blur at the `direction` edge is stronger than a `BlurView` with the same `radius`. The `overlayColor` is drawn once, as its own layer that fades out together with the blur.

### tvOS

On tvOS, the blur types `extra-light`, `light`, `dark`, `extra-dark`, `regular`, and `prominent` are supported. Other blur types are accepted by the API but fall back to the `light` blur type on tvOS, since the underlying `UIBlurEffectStyle` values are unavailable.

The [effect styles](#effect-styles) **aren't** supported.

## Expo

In Expo, you need to convert to a [custom development build](https://docs.expo.dev/develop/development-builds/introduction/) or use [prebuild](https://docs.expo.dev/workflow/continuous-native-generation/). You can also use React Native without Expo.

## TypeScript Support

Full TypeScript support with proper type definitions!

```ts
import {
  BlurType,
  Direction,
  EffectStyle,
  BlurViewProps,
  BlurTargetProps,
  ProgressiveBlurViewProps,
  VibrancyViewProps,
} from '@danielsaraldi/react-native-blur-view';

export const INITIAL_BLUR_TYPE: BlurType = 'light';
export const INITIAL_DIRECTION: Direction = 'top';
export const INITIAL_EFFECT_STYLE: EffectStyle = 'label';

export interface CustomBlurViewProps extends BlurViewProps {
  // ...
}

export interface CustomProgressiveBlurViewProps extends ProgressiveBlurViewProps {
  // ...
}

export interface CustomBlurTargetProps extends BlurTargetProps {
  // ...
}

export interface CustomVibrancyViewProps extends VibrancyViewProps {
  // ...
}
```

## Other Libraries

- ✅ [`expo-blur`](https://docs.expo.dev/versions/latest/sdk/blur-view/) - A React component that blurs everything underneath the view. Common usage of this is for navigation bars, tab bars, and modals.
- ✅ [`@sbaiahmed1/react-native-blur`](https://github.com/sbaiahmed1/react-native-blur) - A modern React Native blur view component that provides native blur effects for both iOS and Android platforms. Also adds progressive blur and liquid glass.
- 🛑 [`@react-native-community/blur`](https://github.com/margelo/react-native-blur) - A component for UIVisualEffectView's blur and vibrancy effect on iOS, and BlurView on Android.

## Contributing

See the [contributing guide](CONTRIBUTING.md) to learn how to contribute to the repository and the development workflow.

## License

MIT

---

Made with [create-react-native-library](https://github.com/callstack/react-native-builder-bob) ❤️
