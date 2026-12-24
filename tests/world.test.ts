/**
 * Chapter sanity + solvability. Run: npm test
 * - boat: 4-neighbour moves between water tiles of the same or a lower level (drops are one-way)
 * - crane (after the fold pickup): straight-line glides in 48 directions, simulated with the game's PHYS constants
 */
import { CHAPTERS, parseChapter, PHYS as P, surfaceY, type ParsedChapter, type Pt } from '../src/world.ts';

let failures = 0;
const fail = (m: string) => {
  failures++;
  console.error('  ✗ ' + m);
};

function idx(ch: ParsedChapter, p: Pt) {
  return Math.floor(p.z) * ch.w + Math.floor(p.x);
}

/** Simulate a straight glide. Returns the water tile landed on (or null), and reports vents flown over. */
function glide(
  ch: ParsedChapter,
  sx: number,
  sz: number,
  y0: number,
  dirA: number,
  onPass: (x: number, z: number, y: number) => void,
  onVent: (tileIndex: number) => void,
): number | null {
  let y = y0;
  let x = sx;
  let z = sz;
  const dx = Math.cos(dirA);
  const dz = Math.sin(dirA);
  const dt = 0.02;
  for (let i = 0; i < 2000; i++) {
    x += dx * P.CRANE_SPEED * dt;
    z += dz * P.CRANE_SPEED * dt;
    const tx = Math.floor(x);
    const tz = Math.floor(z);
    if (tx < 0 || tz < 0 || tx >= ch.w || tz >= ch.h) return null;
    const t = ch.tiles[tz * ch.w + tx];
    if (t.vent) onVent(tz * ch.w + tx);
    if (t.vent) y = Math.min(P.VENT_TOP, y + (P.VENT_LIFT - P.CRANE_SINK) * dt);
    else y -= P.CRANE_SINK * dt;
    const s = surfaceY(t);
    if (t.kind === 'wall') return null;
    onPass(x, z, y);
    if (y <= s) return t.kind === 'water' ? tz * ch.w + tx : null;
  }
  return null;
}

for (const def of CHAPTERS) {
  console.log(`• ${def.subtitle}: ${def.name}`);
  let ch: ParsedChapter;
  try {
    ch = parseChapter(def);
  } catch (e) {
    fail((e as Error).message);
    continue;
  }
  const { w, h, tiles } = ch;
  for (let x = 0; x < w; x++) if (tiles[x].kind !== 'wall' || tiles[(h - 1) * w + x].kind !== 'wall') fail(`border open at column ${x}`);
  for (let z = 0; z < h; z++) if (tiles[z * w].kind !== 'wall' || tiles[z * w + w - 1].kind !== 'wall') fail(`border open at row ${z}`);
  const mustBeWater = (name: string, pts: Pt[]) =>
    pts.forEach((p) => tiles[idx(ch, p)].kind !== 'water' && fail(`${name} at ${p.x},${p.z} is not on water`));
  mustBeWater('start', [ch.start]);
  mustBeWater('goal', [ch.goal]);
  mustBeWater('gush', ch.gushes);
  mustBeWater('whirlpool', ch.whirls);
  mustBeWater('awning', ch.awnings);
  if (ch.key) mustBeWater('crane fold', [ch.key]);
  ch.vents.forEach((p) => tiles[idx(ch, p)].kind !== 'land' && fail('vent not on land'));
  if (!ch.awnings.length) fail('no shelters');

  const reachable = (useCrane: boolean) => {
    const seen = new Set<number>([idx(ch, ch.start)]);
    const crayons = new Set<number>();
    const ventsUsed = new Set<number>();
    const q = [idx(ch, ch.start)];
    // glide in every direction; flying over a vent lets the player circle up to VENT_TOP and relaunch from there
    const glideFan = (gx0: number, gz0: number, y0: number) => {
      for (let a = 0; a < 48; a++) {
        const j = glide(
          ch,
          gx0,
          gz0,
          y0,
          (a / 48) * Math.PI * 2,
          (gx, gz, gy) => {
            ch.crayons.forEach((c, ci) => {
              const cy = surfaceY(tiles[idx(ch, c)]) + 0.25;
              if (Math.hypot(c.x - gx, c.z - gz) < P.PICKUP_R && Math.abs(gy - cy) < P.PICKUP_H) crayons.add(ci);
            });
          },
          (v) => {
            if (ventsUsed.has(v)) return;
            ventsUsed.add(v);
            glideFan((v % w) + 0.5, ((v / w) | 0) + 0.5, P.VENT_TOP);
          },
        );
        if (j !== null && !seen.has(j)) {
          seen.add(j);
          q.push(j);
        }
      }
    };
    while (q.length) {
      const i = q.pop()!;
      const x = i % w;
      const z = (i / w) | 0;
      const s = surfaceY(tiles[i]);
      const push = (j: number) => {
        if (!seen.has(j)) {
          seen.add(j);
          q.push(j);
        }
      };
      for (const [dx, dz] of [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1],
      ]) {
        const j = (z + dz) * w + (x + dx);
        const t = tiles[j];
        if (t.kind === 'water' && surfaceY(t) <= s + 1e-6) push(j);
      }
      if (useCrane) glideFan(x + 0.5, z + 0.5, s + P.CRANE_FLAP);
    }
    ch.crayons.forEach((c, ci) => {
      if (seen.has(idx(ch, c)) && tiles[idx(ch, c)].kind === 'water') crayons.add(ci);
    });
    return { seen, crayons };
  };

  const noCrane = reachable(false);
  if (ch.key && !noCrane.seen.has(idx(ch, ch.key))) fail('crane fold is not reachable by boat alone (soft-lock)');
  if (ch.key && noCrane.seen.has(idx(ch, ch.goal))) fail('goal reachable without the crane: the crane fold is never needed');
  const full = ch.key ? reachable(true) : noCrane;
  if (!full.seen.has(idx(ch, ch.goal))) fail('goal unreachable');
  ch.crayons.forEach((c, i) => !full.crayons.has(i) && fail(`crayon ${i} at ${c.x},${c.z} unreachable`));
  ch.awnings.forEach((a, i) => !full.seen.has(idx(ch, a)) && fail(`shelter ${i} unreachable`));

  console.log(
    `  water reachable: ${full.seen.size} tiles · crayons ${full.crayons.size}/${ch.crayons.length} · ` +
      `shelters ${ch.awnings.length} · gushes ${ch.gushes.length} · vents ${ch.vents.length} · whirlpools ${ch.whirls.length}`,
  );
}

if (failures) {
  console.error(`\n${failures} failure(s)`);
  process.exit(1);
}
console.log('\nAll chapters valid and completable ✓');
