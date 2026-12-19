/**
 * Paper Sea world data: chapters as tile grids with water levels.
 * Pure data + parser + shared physics constants (no DOM / three.js) so it can be unit-tested in Node.
 *
 * Coordinates: one tile = 1 world unit. Grid x → world X, grid row y → world Z.
 * Heights: each tile has a level digit; a level is LEVEL_STEP units tall.
 *   water surface = level * LEVEL_STEP
 *   land (curb/pavement) top = level * LEVEL_STEP + CURB
 *   walls are WALL_H tall
 */

export const PHYS = {
  LEVEL_STEP: 0.5,
  CURB: 0.3,
  WALL_H: 4,
  BOAT_R: 0.17,
  BOAT_SPEED: 2.0,
  BOAT_ACCEL: 3.2,
  PADDLE_IMPULSE: 2.4,
  PADDLE_COOLDOWN: 1.0,
  CURRENT: 1.5,
  GRAVITY: 9,
  CRANE_SPEED: 2.6,
  CRANE_FLAP: 0.6,
  CRANE_SINK: 0.45,
  VENT_LIFT: 1.8,
  VENT_TOP: 3.2,
  FOLD_COOLDOWN: 0.6,
  INTEGRITY_MAX: 100,
  RAIN_SOAK: 1.0, // per second while exposed
  SHELTER_DRY: 14, // per second under an awning
  VENT_DRY: 16,
  SPLASH_PER_LEVEL: 6, // integrity lost per level fallen as a boat
  GUSH_SOAK: 32, // per second inside an active gush
  GUSH_R: 0.55,
  GUSH_PERIOD: 4,
  GUSH_ACTIVE: 1.4,
  GUSH_WARN: 0.8,
  WHIRL_R: 1.7,
  WHIRL_PULL: 2.1,
  WHIRL_CORE: 0.3,
  WHIRL_DMG: 40,
  CRASH_DMG: 20,
  PICKUP_R: 0.45,
  PICKUP_H: 1.6,
  KEY_R: 0.9,
  GOAL_R: 0.55,
};

export type TileKind = 'wall' | 'land' | 'water';

export interface ChapterDef {
  id: string;
  name: string;
  subtitle: string;
  map: string[];
  heights: string[];
  intro: string[]; // wordless-ish captions shown at chapter start
  outro: string; // shown on the completion card
  hints: { at: string; text: string }[]; // at = map char that triggers (first time near), or 'start'
}

export const LEGEND: Record<string, string> = {
  '#': 'wall (building)',
  '=': 'land (curb / pavement)',
  '~': 'water',
  '^': 'water, current north',
  v: 'water, current south',
  '<': 'water, current west',
  '>': 'water, current east',
  A: 'awning over water (dries you, checkpoint)',
  S: 'start (water)',
  K: 'crane fold (water)',
  c: 'crayon (water or land)',
  g: 'downpipe gush (water)',
  w: 'whirlpool (water)',
  o: 'bottle cap debris (water)',
  u: 'warm vent (land)',
  G: 'goal: storm drain mouth (water)',
};

export const CHAPTERS: ChapterDef[] = [
  {
    id: 'gutters',
    name: 'The Gutters',
    subtitle: 'Chapter 1',
    intro: [
      'The storm cut the power to the whole harbour.',
      'On the radio: a fishing boat, the Kestrel, lost in the dark.',
      'Mira drew the lighthouse, shining. She wrote PAPA across the sea.',
      'She folded the drawing into a boat, and let it go.',
      'Find Papa.',
    ],
    outro: 'The gutter swallows the boat with a gurgle. Below the street, something glows: a single firefly.',
    hints: [
      { at: 'start', text: 'Drag on the left side to steer. Drag on the right to look around.' },
      { at: 'start', text: 'Rain soaks the paper. Shelter under awnings to dry out.' },
      { at: 'A', text: 'Dry and safe. If the paper falls apart, you will return here.' },
      { at: 'K', text: 'You learned the CRANE fold! Tap FOLD to take off and glide.' },
      { at: 'g', text: 'Downpipes gush on a rhythm. Watch for the trickle, then slip past.' },
      { at: 'u', text: 'Warm air rises. Glide over vents to climb higher and dry off.' },
      { at: 'w', text: 'A whirlpool! Keep to the edges.' },
    ],
    map: [
      '################',
      '#====~~G~~=====#',
      '#===~~~~~~~====#',
      '#==c~~~w~~~~===#',
      '#===~~~~~~A~===#',
      '#====~~~~~~====#',
      '#=====~~~~=====#',
      '#======^^======#',
      '#======^^======#',
      '#=====~~~~=====#',
      '#====u~g~~=====#',
      '#=====~~c~=====#',
      '#=====~~~g=====#',
      '#=====~~~~u====#',
      '#=====A~~~=====#',
      '#=====~~~~=====#',
      '#~~~===========#',
      '#^^^===========#',
      '#^^^=====c=====#',
      '#~g~===========#',
      '#^^^===========#',
      '#~o~===========#',
      '#^^^===========#',
      '#~~A===========#',
      '#~~~===========#',
      '#~K~===========#',
      '#^^^===========#',
      '#^^^############',
      '#^^^<<<<<<<<<<~#',
      '#~A~====~~~c~~~#',
      '#~~~====~S~~~~c#',
      '#=======~~~====#',
      '#=======~~~====#',
      '################',
    ],
    heights: [
      '9999999999999999',
      '9111111111111119',
      '9111111111111119',
      '9111111111111119',
      '9111111111111119',
      '9111111111111119',
      '9111111111111119',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9222222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9333222222222229',
      '9444999999999999',
      '9444444444444449',
      '9444444444444449',
      '9444444444444449',
      '9444444444444449',
      '9444444444444449',
      '9999999999999999',
    ],
  },
];

// ---------------------------------------------------------------------------

export interface Pt {
  x: number;
  z: number;
}

export interface Tile {
  kind: TileKind;
  level: number;
  /** current direction (unit) for water tiles, 0 if none */
  cx: number;
  cz: number;
  awning: boolean;
  vent: boolean;
}

export interface ParsedChapter {
  w: number;
  h: number;
  tiles: Tile[];
  start: Pt;
  goal: Pt;
  key: Pt | null;
  crayons: Pt[];
  gushes: Pt[];
  whirls: Pt[];
  debris: Pt[];
  awnings: Pt[];
  vents: Pt[];
  hintTiles: Record<string, Pt[]>;
}

const ctr = (x: number, z: number): Pt => ({ x: x + 0.5, z: z + 0.5 });

export function parseChapter(def: ChapterDef): ParsedChapter {
  const h = def.map.length;
  const w = def.map[0].length;
  if (def.heights.length !== h) throw new Error(`${def.id}: heights has ${def.heights.length} rows, map has ${h}`);
  const out: ParsedChapter = {
    w,
    h,
    tiles: [],
    start: { x: 0, z: 0 },
    goal: { x: 0, z: 0 },
    key: null,
    crayons: [],
    gushes: [],
    whirls: [],
    debris: [],
    awnings: [],
    vents: [],
    hintTiles: {},
  };
  let hasStart = false;
  let hasGoal = false;
  for (let z = 0; z < h; z++) {
    const row = def.map[z];
    const hrow = def.heights[z];
    if (row.length !== w) throw new Error(`${def.id}: map row ${z} has length ${row.length}, expected ${w}`);
    if (hrow.length !== w) throw new Error(`${def.id}: heights row ${z} has length ${hrow.length}, expected ${w}`);
    for (let x = 0; x < w; x++) {
      const ch = row[x];
      const level = Number(hrow[x]);
      if (Number.isNaN(level)) throw new Error(`${def.id}: bad height '${hrow[x]}' at ${x},${z}`);
      const t: Tile = { kind: 'water', level, cx: 0, cz: 0, awning: false, vent: false };
      const c = ctr(x, z);
      switch (ch) {
        case '#':
          t.kind = 'wall';
          break;
        case '=':
          t.kind = 'land';
          break;
        case 'u':
          t.kind = 'land';
          t.vent = true;
          out.vents.push(c);
          break;
        case '~':
          break;
        case '^':
          t.cz = -1;
          break;
        case 'v':
          t.cz = 1;
          break;
        case '<':
          t.cx = -1;
          break;
        case '>':
          t.cx = 1;
          break;
        case 'A':
          t.awning = true;
          out.awnings.push(c);
          break;
        case 'S':
          out.start = c;
          hasStart = true;
          break;
        case 'K':
          out.key = c;
          break;
        case 'c':
          // crayon sits on whatever the surrounding floor is: keep land if neighbours are land
          out.crayons.push(c);
          if (x > 0 && row[x - 1] === '=' && x < w - 1 && row[x + 1] === '=') t.kind = 'land';
          if (x > 0 && row[x - 1] === '=' && x < w - 1 && row[x + 1] === '~') t.kind = 'land';
          break;
        case 'g':
          out.gushes.push(c);
          break;
        case 'w':
          out.whirls.push(c);
          break;
        case 'o':
          out.debris.push(c);
          break;
        case 'G':
          out.goal = c;
          hasGoal = true;
          break;
        default:
          throw new Error(`${def.id}: unknown map char '${ch}' at ${x},${z}`);
      }
      if (t.kind === 'wall') t.level = 9;
      out.tiles.push(t);
      if ('AKgwu'.includes(ch)) (out.hintTiles[ch] ??= []).push(c);
    }
  }
  if (!hasStart) throw new Error(`${def.id}: no start`);
  if (!hasGoal) throw new Error(`${def.id}: no goal`);
  return out;
}

/** Height of the top surface of a tile (water surface, land top, or wall top). */
export function surfaceY(t: Tile): number {
  if (t.kind === 'wall') return PHYS.WALL_H;
  if (t.kind === 'land') return t.level * PHYS.LEVEL_STEP + PHYS.CURB;
  return t.level * PHYS.LEVEL_STEP;
}

export function tileAt(ch: ParsedChapter, x: number, z: number): Tile | null {
  const tx = Math.floor(x);
  const tz = Math.floor(z);
  if (tx < 0 || tz < 0 || tx >= ch.w || tz >= ch.h) return null;
  return ch.tiles[tz * ch.w + tx];
}
