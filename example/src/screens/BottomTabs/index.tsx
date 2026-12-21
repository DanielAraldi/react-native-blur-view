import { useMemo, useRef, useState } from 'react';
import {
  Image,
  Pressable,
  ScrollView,
  StyleSheet,
  Text,
  View,
  type ImageSourcePropType,
} from 'react-native';
import { useTheme } from '@react-navigation/native';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { BlurTarget, BlurView } from '@danielsaraldi/react-native-blur-view';
import type { BottomTabParamList, BottomTabsProps } from '../../@types';
import { styles, TAB_BAR_HEIGHT } from './styles';
import { TABS, MOVIES, SERIES } from '../../constants';

const Tab = createBottomTabNavigator<BottomTabParamList>();

function Gallery({ images }: { images: ImageSourcePropType[] }) {
  const { bottom } = useSafeAreaInsets();

  return (
    <ScrollView
      contentContainerStyle={[
        styles.gallery,
        { paddingBottom: TAB_BAR_HEIGHT + bottom + 20 },
      ]}
      showsVerticalScrollIndicator={false}
    >
      {images.map((source, index) => (
        <Image
          key={index}
          style={styles.galleryImage}
          source={source}
          resizeMode="cover"
        />
      ))}
    </ScrollView>
  );
}

function Movies() {
  return <Gallery images={MOVIES} />;
}

function Series() {
  return <Gallery images={SERIES} />;
}

export function BottomTabs({ navigation }: BottomTabsProps) {
  const [activeTab, setActiveTab] = useState<keyof BottomTabParamList>(
    TABS[0]!.name
  );
  const targetRef = useRef<View | null>(null);
  const { bottom } = useSafeAreaInsets();
  const { colors } = useTheme();

  const renderTabs = useMemo(
    () =>
      TABS.map(({ name, label }) => {
        const isActive = name === activeTab;

        return (
          <Pressable
            key={name}
            style={styles.tabButton}
            accessibilityRole="tab"
            accessibilityState={{ selected: isActive }}
            onPress={() => navigation.navigate('BottomTabs', { screen: name })}
          >
            <Text
              style={[
                styles.tabLabel,
                { color: isActive ? colors.primary : colors.text },
              ]}
            >
              {label}
            </Text>
          </Pressable>
        );
      }),
    [activeTab, colors, navigation]
  );

  return (
    <View style={styles.container}>
      <BlurTarget ref={targetRef} style={StyleSheet.absoluteFill}>
        <Tab.Navigator
          tabBar={() => null}
          screenOptions={{ headerShown: false }}
          screenListeners={({ route }) => ({
            focus: () => setActiveTab(route.name),
          })}
        >
          <Tab.Screen name="Movies" component={Movies} />
          <Tab.Screen name="Series" component={Series} />
        </Tab.Navigator>
      </BlurTarget>

      <BlurView
        blurTarget={targetRef}
        radius={40}
        type="regular"
        style={[
          styles.tabBar,
          { height: TAB_BAR_HEIGHT + bottom, paddingBottom: bottom },
        ]}
        accessibilityRole="tablist"
      >
        {renderTabs}
      </BlurView>
    </View>
  );
}
