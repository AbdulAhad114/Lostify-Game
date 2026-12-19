import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.lostify.game',
  appName: 'Lostify',
  webDir: 'dist',
  backgroundColor: '#07060c',
  android: { backgroundColor: '#07060c' },
  ios: { backgroundColor: '#07060c', contentInset: 'never' },
};

export default config;
