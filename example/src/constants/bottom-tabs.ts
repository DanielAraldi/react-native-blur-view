import type { ImageSourcePropType } from 'react-native/types';
import type { BottomTabParamList } from '../@types';
import {
  BREAKING_BAD,
  DEMOLITION,
  FIGHT_CLUB,
  INTERSTELLAR,
  PUMP_FICTION,
  SOUTH_PARK,
  THE_OFFICE,
  THE_SIMPSONS,
} from '../assets';

export const MOVIES: ImageSourcePropType[] = [
  FIGHT_CLUB,
  DEMOLITION,
  INTERSTELLAR,
  PUMP_FICTION,
];

export const SERIES: ImageSourcePropType[] = [
  BREAKING_BAD,
  THE_OFFICE,
  THE_SIMPSONS,
  SOUTH_PARK,
];

export const TABS: { name: keyof BottomTabParamList; label: string }[] = [
  { name: 'Movies', label: 'Movies' },
  { name: 'Series', label: 'Series' },
];
