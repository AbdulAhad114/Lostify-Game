/**
 * Full playthrough of Chapter 1 using the real simulation (currents, drops, gushes,
 * crane glide, whirlpool), driven by a simple waypoint-following bot. Run: npm test
 */
import { Sim } from '../src/sim.ts';
import { CHAPTERS } from '../src/world.ts';

interface Wp {
  x: number;
  z: number;
  fold?: boolean; // tap FOLD on arrival
}

// The intended route: rooftop gutter → drop → street gutter (crane fold) → glide over the curb →
// lower channel → drop → skirt the whirlpool → storm drain.
const ROUTE: Wp[] = [
  { x: 9.5, z: 28.8 },
  { x: 2.5, z: 28.5 },
  { x: 2.5, z: 25.6 }, // crane fold pickup
  { x: 2.5, z: 17.0, fold: true },
  { x: 8.0, z: 14.8 }, // glide target in the lower channel
  { x: 7.5, z: 9.5 },
  { x: 7.5, z: 6.4 },
  { x: 5.2, z: 4.6 },
  { x: 5.6, z: 1.6 },
  { x: 7.5, z: 1.5 },
];

const sim = new Sim(CHAPTERS[0]);
const dt = 1 / 60;
let wp = 0;
let fold = false;
const seen = new Set<string>();
let minIntegrity = 100;
let ok = false;

for (let step = 0; step < 60 * 180 && !ok; step++) {
  const target = ROUTE[Math.min(wp, ROUTE.length - 1)];
  const dx = target.x - sim.x;
  const dz = target.z - sim.z;
  const d = Math.hypot(dx, dz);
  if (d < 0.4 && wp < ROUTE.length - 1) {
    if (target.fold) fold = true;
    wp++;
  }
  sim.update(dt, d > 0.05 ? dx / d : 0, d > 0.05 ? dz / d : 0, false, fold);
  fold = false;
  minIntegrity = Math.min(minIntegrity, sim.integrity);
  for (const e of sim.drainEvents()) {
    seen.add(e.type);
    if (e.type === 'goal') {
      ok = true;
      console.log(`  reached the storm drain in ${e.time.toFixed(1)} s`);
    }
  }
}

const fail = (m: string) => {
  console.error('  ✗ ' + m);
  process.exitCode = 1;
};
console.log('• Chapter 1 bot playthrough');
console.log(`  events: ${[...seen].join(', ')}`);
console.log(`  lowest paper integrity: ${minIntegrity.toFixed(1)}`);
if (!ok) fail(`did not finish (stuck near waypoint ${wp} at ${sim.x.toFixed(2)},${sim.z.toFixed(2)}, mode ${sim.mode})`);
if (!seen.has('key')) fail('never picked up the crane fold');
if (!seen.has('fold')) fail('never folded into a crane');
if (seen.has('dissolve')) fail('the paper dissolved on the intended route (too punishing)');
if (seen.has('crash')) fail('crash-landed on the intended route');
if (!process.exitCode) console.log('  Bot playthrough completed ✓');
