/** Thin wrappers over Capacitor plugins with web fallbacks. */
import { Capacitor } from '@capacitor/core';
import { Haptics, ImpactStyle } from '@capacitor/haptics';
import { StatusBar } from '@capacitor/status-bar';

const native = Capacitor.isNativePlatform();

export function haptic(kind: 'light' | 'medium' | 'heavy') {
  if (native) {
    const style = kind === 'light' ? ImpactStyle.Light : kind === 'medium' ? ImpactStyle.Medium : ImpactStyle.Heavy;
    void Haptics.impact({ style }).catch(() => {});
  } else if ('vibrate' in navigator) {
    navigator.vibrate(kind === 'light' ? 10 : kind === 'medium' ? 25 : 50);
  }
}

export async function setupNative() {
  if (!native) return;
  try {
    await StatusBar.hide();
  } catch {
    /* not critical */
  }
}
