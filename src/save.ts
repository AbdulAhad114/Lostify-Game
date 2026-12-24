/** Local progress persistence (localStorage persists inside the Capacitor WebView). */
export interface ChapterBest {
  crayons: number;
  time: number; // seconds
}

export interface SaveData {
  unlocked: number; // number of chapters unlocked (>=1)
  best: Record<string, ChapterBest>;
  seenIntro: boolean;
  muted: boolean;
}

const KEY = 'papersea.save.v1';

export function loadSave(): SaveData {
  try {
    const raw = localStorage.getItem(KEY);
    if (raw) {
      const d = JSON.parse(raw) as Partial<SaveData>;
      return { unlocked: Math.max(1, d.unlocked ?? 1), best: d.best ?? {}, seenIntro: !!d.seenIntro, muted: !!d.muted };
    }
  } catch {
    /* corrupted save: start fresh */
  }
  return { unlocked: 1, best: {}, seenIntro: false, muted: false };
}

export function writeSave(s: SaveData) {
  try {
    localStorage.setItem(KEY, JSON.stringify(s));
  } catch {
    /* storage full / disabled */
  }
}

export function clearSave() {
  localStorage.removeItem(KEY);
}
