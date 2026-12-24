import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.lostify.game',
  appName: 'Paper Sea',
  webDir: 'dist',
  backgroundColor: '#1f2b3a',
  android: { backgroundColor: '#1f2b3a' },
  ios: { backgroundColor: '#1f2b3a', contentInset: 'never' },
};

export default config;
