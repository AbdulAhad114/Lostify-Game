/** Local progress persistence (localStorage persists inside the Capacitor WebView). */
export interface RoomBest {
  petals: number;
  time: number; // seconds
}

export interface SaveData {
  unlocked: number; // number of rooms unlocked (>=1)
  best: Record<string, RoomBest>;
  muted: boolean;
}

const KEY = 'lostify.save.v1';

export function loadSave(): SaveData {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) {
      const d = JSON.parse(raw) as Partial<SaveData>;
      return { unlocked: Math.max(1, d.unlocked ?? 1), best: d.best ?? {}, muted: !!d.muted };
    }
  } catch {
    /* corrupted save: start fresh */
  }
  return { unlocked: 1, best: {}, muted: false };
}

export function writeSave(s: SaveData) {
  try {
    localStorage.setItem(KEY, JSON.stringify(s));
  } catch {
    /* storage full / disabled: ignore */
  }
}

export function clearSave() {
  localStorage.removeItem(KEY);
}
