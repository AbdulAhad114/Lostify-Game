/**
 * Level sanity + solvability test. Run: npm test
 * Flood-fills from the player start, opening a gate only once every flower
 * of its group is reachable, then checks everything required is reachable.
 */
import { ROOMS, parseRoom, TILE } from '../src/levels.ts';

let failures = 0;
const fail = (msg: string) => {
  failures++;
  console.error('  ✗ ' + msg);
};

for (const def of ROOMS) {
  console.log(`• ${def.name}`);
  let room;
  try {
    room = parseRoom(def);
  } catch (e) {
    fail((e as Error).message);
    continue;
  }
  const { w, h } = room;
  const tileOf = (p: { x: number; y: number }) => Math.floor(p.y / TILE) * w + Math.floor(p.x / TILE);

  // border must be solid
  for (let x = 0; x < w; x++) {
    if (!room.walls[x] || !room.walls[(h - 1) * w + x]) fail(`border open at column ${x}`);
  }
  for (let y = 0; y < h; y++) {
    if (!room.walls[y * w] || !room.walls[y * w + w - 1]) fail(`border open at row ${y}`);
  }

  const gateAt = new Map(room.gates.map((g) => [g.ty * w + g.tx, g.group]));
  const open = new Set<number>();
  let reach = new Set<number>();

  const flood = () => {
    const seen = new Set<number>([tileOf(room.start)]);
    const q = [tileOf(room.start)];
    while (q.length) {
      const i = q.pop()!;
      const x = i % w;
      const y = (i / w) | 0;
      for (const [dx, dy] of [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1],
      ]) {
        const j = (y + dy) * w + (x + dx);
        if (seen.has(j) || room.walls[j]) continue;
        const g = gateAt.get(j);
        if (g !== undefined && !open.has(g)) continue;
        seen.add(j);
        q.push(j);
      }
    }
    return seen;
  };

  for (let iter = 0; iter < 10; iter++) {
    reach = flood();
    let changed = false;
    for (const g of new Set(room.gates.map((gt) => gt.group))) {
      if (open.has(g)) continue;
      const fl = room.flowers.filter((f) => f.group === g);
      if (fl.length === 0) fail(`gate group ${g} has no flowers`);
      if (fl.length && fl.every((f) => reach.has(tileOf(f)))) {
        open.add(g);
        changed = true;
      }
    }
    if (!changed) break;
  }

  room.shards.forEach((s, i) => !reach.has(tileOf(s)) && fail(`shard ${i} unreachable`));
  room.petals.forEach((s, i) => !reach.has(tileOf(s)) && fail(`petal ${i} unreachable`));
  room.candles.forEach((s, i) => !reach.has(tileOf(s)) && fail(`candle ${i} unreachable`));
  if (!reach.has(tileOf(room.exit))) fail('exit unreachable');
  for (const f of room.flowers) {
    if (!room.gates.some((g) => g.group === f.group)) fail(`flower group ${f.group} has no gate`);
  }
  if (!room.candles.some((c) => c.lit)) fail('no lit starting candle');

  console.log(
    `  shards ${room.shards.length}, petals ${room.petals.length}, moths ${room.moths.length}, ` +
      `spiders ${room.spiders.length}, gates ${room.gates.length}, reachable tiles ${reach.size}`,
  );
}

if (failures) {
  console.error(`\n${failures} failure(s)`);
  process.exit(1);
}
console.log('\nAll rooms valid and solvable ✓');
