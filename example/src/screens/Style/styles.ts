import { StyleSheet } from 'react-native';

export const styles = StyleSheet.create({
  container: {
    flex: 1,
  },

  content: {
    flex: 1,

    justifyContent: 'center',
    alignItems: 'center',
  },

  image: {
    width: '100%',
    height: '100%',
  },

  box: {
    overflow: 'hidden',

    width: 240,
    height: 240,

    justifyContent: 'center',
    alignItems: 'center',
    gap: 8,

    margin: 24,
    padding: 16,

    opacity: 0.8,
    transform: [{ rotate: '10deg' }],

    borderWidth: 2,
    borderColor: 'white',
    borderRadius: 16,
  },

  text: {
    fontSize: 20,
    fontWeight: 'bold',

    color: 'white',
  },

  caption: {
    fontSize: 12,
    textAlign: 'center',

    color: 'white',
  },
});
