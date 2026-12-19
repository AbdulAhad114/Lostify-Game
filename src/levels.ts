/**
 * Room data. Maps are ASCII grids; see LEGEND.
 * Pure data + parser (no DOM) so it can be unit-tested in Node.
 */

export const TILE = 40;

export const LEGEND = {
  '#': 'wall',
  '.': 'floor',
  P: 'player start',
  C: 'candle (unlit)',
  L: 'candle (lit)',
  M: 'memory shard',
  '*': 'star petal',
  m: 'moth',
  H: 'spider (horizontal patrol)',
  V: 'spider (vertical patrol)',
  '1': 'light-flower group 1',
  '2': 'light-flower group 2',
  '3': 'light-flower group 3',
  a: 'gate opened by group 1',
  b: 'gate opened by group 2',
  c: 'gate opened by group 3',
  E: 'exit jar',
  '>': 'draught →',
  '<': 'draught ←',
  '^': 'draught ↑',
  v: 'draught ↓',
  d: 'water drip',
} as const;

export type Theme = 'attic' | 'hallway' | 'kitchen' | 'garden';

export interface RoomDef {
  id: string;
  name: string;
  subtitle: string;
  theme: Theme;
  map: string[];
  hints: string[];
  memoryTitle: string;
  memories: string[]; // revealed one per shard, in pickup order
  coda: string; // shown on the completion card
}

export const ROOMS: RoomDef[] = [
  {
    id: 'attic',
    name: 'The Attic',
    subtitle: 'Where the jar was kept',
    theme: 'attic',
    hints: [
      'Drag anywhere to fly.',
      'Your glow fades over time. Rest by a candle to rekindle it.',
      'Find every memory shard ◆, then return to the jar.',
    ],
    memoryTitle: 'The Jar',
    memories: [
      'Summer, 1956. I was seven, and the night was full of little stars that flew.',
      "I caught one in Mother's jam jar. I named her Lumi.",
      'I let her go at dawn, and I promised I would never forget her.',
    ],
    coda: 'Some promises are harder to keep than others.',
    map: [
      '################',
      '#......#E#.....#',
      '#.*....#.#..M..#',
      '#......#.#.....#',
      '#..##.......##.#',
      '#..##...C...##.#',
      '#..............#',
      '######.##.######',
      '#..............#',
      '#.M..........M.#',
      '#..............#',
      '#.##..####..##.#',
      '#.##........##.#',
      '#......C.......#',
      '#######..#######',
      '#..............#',
      '#..L.P.........#',
      '#..............#',
      '################',
    ],
  },
  {
    id: 'hallway',
    name: 'The Hallway',
    subtitle: 'Where the music played',
    theme: 'hallway',
    hints: [
      'Moths are drawn to bright light.',
      'Hold DIM to hide your glow. They lose interest in the dark.',
      'Tap PULSE to stun nearby moths. It costs some glow.',
    ],
    memoryTitle: 'The Music Box',
    memories: [
      'Thomas wound the music box and held out his hand.',
      'I stepped on his toes eleven times. He counted, out loud.',
      'We danced down this very hallway until the candles burned out.',
      "He said, 'Ada, you light up a room.' I laughed. He meant it.",
    ],
    coda: 'Where did the music go?',
    map: [
      '################',
      '#*.....#E#.....#',
      '#......#.#..M..#',
      '#..m...#.#.....#',
      '#......#.#.....#',
      '###.####.####.##',
      '#..............#',
      '#..C.......m...#',
      '#..............#',
      '######.##.######',
      '#....#....#....#',
      '#.M..#....#..M.#',
      '#....#.m..#....#',
      '#....#....#....#',
      '##.###....###.##',
      '#..............#',
      '#.....C........#',
      '#..............#',
      '###.########.###',
      '#..............#',
      '#.m...M........#',
      '#..............#',
      '######..########',
      '#..............#',
      '#...P....L.....#',
      '#..............#',
      '################',
    ],
  },
  {
    id: 'kitchen',
    name: 'The Kitchen',
    subtitle: 'Where Sundays smelled of cinnamon',
    theme: 'kitchen',
    hints: [
      'Light-flowers wake when you PULSE near them.',
      'A gate opens when every flower of its colour is awake at the same time.',
      'Flowers fall back asleep after a few seconds, so be quick.',
    ],
    memoryTitle: 'Flour on the Floor',
    memories: [
      'Rosie was four, and more flour ended up on the floor than in the bowl.',
      'Every Sunday we made cinnamon buns, always burnt on one side.',
      "She's grown now. She calls on Sundays. ...Does she still call?",
    ],
    coda: 'The kitchen smells of nothing now.',
    map: [
      '################',
      '#......#E#....*#',
      '#......#a#.....#',
      '#..M...#.#.....#',
      '#......#.#..2..#',
      '#..1...#.......#',
      '#......#.#.....#',
      '#......#.#######',
      '##.#####.#.....#',
      '#........#..M..#',
      '#..C.....b.....#',
      '#........#..m..#',
      '#.2......#.....#',
      '####.###########',
      '#..............#',
      '#....m.........#',
      '#..M.........C.#',
      '#..............#',
      '###.#######.####',
      '#..............#',
      '#...P.L........#',
      '#..............#',
      '################',
    ],
  },
  {
    id: 'garden',
    name: 'The Garden at Night',
    subtitle: 'Where the oak still stands',
    theme: 'garden',
    hints: [
      'Spiders keep to their threads. Watch them, then slip past.',
      'Draughts push you around. Fly against them, or ride them.',
      'Water drips put out your light. Watch for their shadow.',
    ],
    memoryTitle: 'The Oak',
    memories: [
      'The day we moved in, Thomas and I planted an acorn by the gate.',
      'Rosie learned to climb on it. Thomas carved our names into it.',
      "It's so tall now. Taller than all of my forgetting.",
    ],
    coda: "A window lights up. A face at the glass. \"Lumi? ...Oh. I remember you.\"",
    map: [
      '##################',
      '#....#..E..#....*#',
      '#.M..#.....#.....#',
      '#....#..c..#..m..#',
      '#.H..###.###.....#',
      '#.........3......#',
      '#..C.............#',
      '####.######.######',
      '#....>>>>>>>.....#',
      '#....>>>>>>>..M..#',
      '#....>>>>>>>.....#',
      '#........d.......#',
      '#####.#####.######',
      '#.......V........#',
      '#..M.........d...#',
      '#.......C........#',
      '#....H...........#',
      '######.####.######',
      '#................#',
      '#..m....3......m.#',
      '#................#',
      '#......P.L.......#',
      '##################',
    ],
  },
];

// ---------------------------------------------------------------------------
// Parsing
// ---------------------------------------------------------------------------

export interface Vec {
  x: number;
  y: number;
}

export interface ParsedRoom {
  w: number;
  h: number;
  /** solid walls (gates are tracked separately) */
  walls: boolean[];
  start: Vec;
  candles: { x: number; y: number; lit: boolean }[];
  shards: Vec[];
  petals: Vec[];
  moths: Vec[];
  spiders: { x: number; y: number; axis: 'h' | 'v' }[];
  flowers: { x: number; y: number; group: number }[];
  gates: { tx: number; ty: number; group: number }[];
  exit: Vec;
  draughts: { tx: number; ty: number; dx: number; dy: number }[];
  drips: Vec[];
}

const center = (tx: number, ty: number): Vec => ({ x: (tx + 0.5) * TILE, y: (ty + 0.5) * TILE });

export function parseRoom(def: RoomDef): ParsedRoom {
  const h = def.map.length;
  const w = def.map[0].length;
  const r: ParsedRoom = {
    w,
    h,
    walls: new Array(w * h).fill(false),
    start: { x: 0, y: 0 },
    candles: [],
    shards: [],
    petals: [],
    moths: [],
    spiders: [],
    flowers: [],
    gates: [],
    exit: { x: 0, y: 0 },
    draughts: [],
    drips: [],
  };
  let hasStart = false;
  let hasExit = false;

  def.map.forEach((row, ty) => {
    if (row.length !== w) throw new Error(`${def.id}: row ${ty} has length ${row.length}, expected ${w}`);
    [...row].forEach((ch, tx) => {
      const c = center(tx, ty);
      switch (ch) {
        case '#':
          r.walls[ty * w + tx] = true;
          break;
        case '.':
          break;
        case 'P':
          r.start = c;
          hasStart = true;
          break;
        case 'C':
          r.candles.push({ ...c, lit: false });
          break;
        case 'L':
          r.candles.push({ ...c, lit: true });
          break;
        case 'M':
          r.shards.push(c);
          break;
        case '*':
          r.petals.push(c);
          break;
        case 'm':
          r.moths.push(c);
          break;
        case 'H':
          r.spiders.push({ ...c, axis: 'h' });
          break;
        case 'V':
          r.spiders.push({ ...c, axis: 'v' });
          break;
        case '1':
        case '2':
        case '3':
          r.flowers.push({ ...c, group: Number(ch) });
          break;
        case 'a':
        case 'b':
        case 'c':
          r.gates.push({ tx, ty, group: ch.charCodeAt(0) - 96 });
          break;
        case 'E':
          r.exit = c;
          hasExit = true;
          break;
        case '>':
          r.draughts.push({ tx, ty, dx: 1, dy: 0 });
          break;
        case '<':
          r.draughts.push({ tx, ty, dx: -1, dy: 0 });
          break;
        case '^':
          r.draughts.push({ tx, ty, dx: 0, dy: -1 });
          break;
        case 'v':
          r.draughts.push({ tx, ty, dx: 0, dy: 1 });
          break;
        case 'd':
          r.drips.push(c);
          break;
        default:
          throw new Error(`${def.id}: unknown map char '${ch}' at ${tx},${ty}`);
      }
    });
  });

  if (!hasStart) throw new Error(`${def.id}: no player start`);
  if (!hasExit) throw new Error(`${def.id}: no exit`);
  if (r.shards.length !== def.memories.length) {
    throw new Error(`${def.id}: ${r.shards.length} shards but ${def.memories.length} memories`);
  }
  return r;
}
