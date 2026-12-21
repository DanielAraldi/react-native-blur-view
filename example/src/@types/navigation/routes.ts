import type { NavigatorScreenParams } from '@react-navigation/native';
import type { NativeStackScreenProps } from '@react-navigation/native-stack';

export type BottomTabsProps = NativeStackScreenProps<
  RootStackParamList,
  'BottomTabs'
>;

export type BottomTabParamList = {
  Movies: undefined;
  Series: undefined;
};

export type RootStackParamList = {
  Home: undefined;
  Blur: undefined;
  BorderRadius: undefined;
  Vibrancy: undefined;
  ProgressiveBlur: undefined;
  Modal: undefined;
  Reanimated: undefined;
  Gesture: undefined;
  Style: undefined;
  BottomTabs: NavigatorScreenParams<BottomTabParamList> | undefined;
  Types: undefined;
};
