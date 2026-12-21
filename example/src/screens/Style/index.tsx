import { useRef } from 'react';
import { Image, StyleSheet, Text, View } from 'react-native';
import { BlurTarget, BlurView } from '@danielsaraldi/react-native-blur-view';
import { DEMOLITION } from '../../assets';
import { styles } from './styles';

export function Style() {
  const targetRef = useRef<View | null>(null);

  return (
    <View style={styles.container}>
      <BlurTarget ref={targetRef} style={StyleSheet.absoluteFill}>
        <View style={StyleSheet.absoluteFill}>
          <Image style={styles.image} source={DEMOLITION} resizeMode="cover" />
        </View>
      </BlurTarget>

      <View style={styles.content}>
        <BlurView
          blurTarget={targetRef}
          radius={40}
          type="light"
          style={styles.box}
        >
          <Text style={styles.text}>Style</Text>
          <Text style={styles.caption}>
            margin 24 · rotate 10° · opacity 0.8 · border 2
          </Text>
        </BlurView>
      </View>
    </View>
  );
}
