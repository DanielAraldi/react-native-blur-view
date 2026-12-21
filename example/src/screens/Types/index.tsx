import { useRef } from 'react';
import { Image, ScrollView, StyleSheet, Text, View } from 'react-native';
import {
  BlurTarget,
  BlurView,
  VibrancyView,
} from '@danielsaraldi/react-native-blur-view';
import { BLUR_TYPES, EFFECT_STYLES } from '../../constants';
import { AMERICAN_PSYCHO } from '../../assets';
import { isIos } from '../../utils';
import { styles } from './styles';
import { useSafeAreaInsets } from 'react-native-safe-area-context';

export function Types() {
  const { bottom } = useSafeAreaInsets();
  const targetRef = useRef<View | null>(null);

  return (
    <View style={styles.container}>
      <BlurTarget ref={targetRef} style={StyleSheet.absoluteFill}>
        <View style={StyleSheet.absoluteFill}>
          <Image
            style={styles.image}
            source={AMERICAN_PSYCHO}
            resizeMode="cover"
          />
        </View>
      </BlurTarget>

      <ScrollView
        contentContainerStyle={[styles.content, { paddingBottom: bottom + 20 }]}
        contentInsetAdjustmentBehavior="automatic"
        showsVerticalScrollIndicator={false}
        decelerationRate="normal"
      >
        <Text style={styles.title}>Blur Types</Text>

        <View style={styles.grid}>
          {BLUR_TYPES.map((type) => (
            <BlurView
              key={type}
              blurTarget={targetRef}
              type={type}
              style={styles.box}
            >
              <Text style={styles.boxText}>{type}</Text>
            </BlurView>
          ))}
        </View>

        {isIos && (
          <>
            <Text style={styles.title}>Effect Styles</Text>

            <View style={styles.grid}>
              {EFFECT_STYLES.map((effectStyle) => (
                <VibrancyView
                  key={effectStyle}
                  effectStyle={effectStyle}
                  style={styles.box}
                >
                  <Text style={styles.boxText}>{effectStyle}</Text>
                </VibrancyView>
              ))}
            </View>
          </>
        )}
      </ScrollView>
    </View>
  );
}
