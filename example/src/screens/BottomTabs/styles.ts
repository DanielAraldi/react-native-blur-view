import { StyleSheet } from 'react-native';

export const TAB_BAR_HEIGHT = 64;

export const styles = StyleSheet.create({
  container: {
    flex: 1,
  },

  gallery: {
    padding: 20,

    gap: 16,
  },

  galleryImage: {
    width: '100%',
    height: 240,

    borderRadius: 16,
  },

  tabBar: {
    position: 'absolute',
    left: 0,
    right: 0,
    bottom: 0,

    flexDirection: 'row',
    overflow: 'hidden',

    borderTopWidth: StyleSheet.hairlineWidth,
    borderTopColor: 'rgba(127, 127, 127, 0.4)',
  },

  tabButton: {
    flex: 1,

    justifyContent: 'center',
    alignItems: 'center',
  },

  tabLabel: {
    fontSize: 15,
    fontWeight: '600',
  },
});
