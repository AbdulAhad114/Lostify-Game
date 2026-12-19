/**
 * Paper Sea simulation for one chapter. Rendering-agnostic; emits events for UI/audio.
 */
import { parseChapter, PHYS as P, surfaceY, tileAt, type ChapterDef, type ParsedChapter, type Pt, type Tile } from './world.ts';

export type Form = 'boat' | 'crane';
export type Mode = 'float' | 'fall' | 'glide' | 'dissolve' | 'done';

export type SimEvent =
  | { type: 'crayon'; count: number; total: number }
  | { type: 'key' }
  | { type: 'shelter' }
  | { type: 'fold'; form: Form }
  | { type: 'paddle' }
  | { type: 'splash'; size: number }
  | { type: 'bump' }
  | { type: 'gush' }
  | { type: 'crash' }
  | { type: 'whirl' }
  | { type: 'dissolve' }
  | { type: 'respawn' }
  | { type: 'goal'; time: number; crayons: number }
  | { type: 'hint'; text: string };

export interface Debris {
  x: number;
  z: number;
  vx: number;
  vz: number;
  home: Pt;
  age: number;
  spin: number;
}

export class Sim {
  readonly def: ChapterDef;
  readonly ch: ParsedChapter;
  time = 0;
  modeT = 0;

  form: Form = 'boat';
  mode: Mode = 'float';
  x: number;
  z: number;
  y: number;
  vx = 0;
  vz = 0;
  vy = 0;
  heading = -Math.PI / 2; // facing -Z (north)
  integrity = P.INTEGRITY_MAX;
  sheltered = false;
  overVent = false;
  inGush = false;
  craneUnlocked = false;
  paddleCd = 0;
  foldCd = 0;
  fallFrom = 0;
  checkpoint: Pt;
  lastWater: { x: number; z: number };

  crayonTaken: boolean[];
  keyTaken = false;
  debris: Debris[];

  private events: SimEvent[] = [];
  private hintsShown = new Set<string>();
  private gushCd = 0;
  private wasSheltered = false;

  constructor(def: ChapterDef) {
    this.def = def;
    this.ch = parseChapter(def);
    this.x = this.ch.start.x;
    this.z = this.ch.start.z;
    this.y = this.surfaceAt(this.x, this.z);
    this.checkpoint = { ...this.ch.start };
    this.lastWater = { x: this.x, z: this.z };
    this.crayonTaken = this.ch.crayons.map(() => false);
    this.debris = this.ch.debris.map((d) => ({ x: d.x, z: d.z, vx: 0, vz: 0, home: { ...d }, age: Math.random() * 5, spin: 0 }));
    def.hints.filter((h) => h.at === 'start').forEach((h) => this.emit({ type: 'hint', text: h.text }));
  }

  drainEvents(): SimEvent[] {
    const e = this.events;
    this.events = [];
    return e;
  }
  private emit(e: SimEvent) {
    this.events.push(e);
  }

  // ------------------------------------------------------------------ queries
  tile(x: number, z: number): Tile | null {
    return tileAt(this.ch, x, z);
  }
  surfaceAt(x: number, z: number): number {
    const t = this.tile(x, z);
    return t ? surfaceY(t) : P.WALL_H;
  }
  gushPhase(i: number): number {
    return (this.time + i * 1.3) % P.GUSH_PERIOD;
  }
  gushActive(i: number): boolean {
    return this.gushPhase(i) < P.GUSH_ACTIVE;
  }
  gushWarning(i: number): boolean {
    return this.gushPhase(i) > P.GUSH_PERIOD - P.GUSH_WARN;
  }
  get crayonCount(): number {
    return this.crayonTaken.filter(Boolean).length;
  }

  /** circle vs blocked tiles push-out; returns true if it collided */
  private collide(p: { x: number; z: number }, r: number, blocked: (t: Tile | null) => boolean): boolean {
    let hit = false;
    for (let tz = Math.floor(p.z - r); tz <= Math.floor(p.z + r); tz++) {
      for (let tx = Math.floor(p.x - r); tx <= Math.floor(p.x + r); tx++) {
        const t = tx < 0 || tz < 0 || tx >= this.ch.w || tz >= this.ch.h ? null : this.ch.tiles[tz * this.ch.w + tx];
        if (!blocked(t)) continue;
        const cx = Math.max(tx, Math.min(p.x, tx + 1));
        const cz = Math.max(tz, Math.min(p.z, tz + 1));
        const dx = p.x - cx;
        const dz = p.z - cz;
        const d2 = dx * dx + dz * dz;
        if (d2 >= r * r) continue;
        hit = true;
        if (d2 > 1e-8) {
          const d = Math.sqrt(d2);
          p.x += (dx / d) * (r - d);
          p.z += (dz / d) * (r - d);
        } else {
          const l = p.x - tx;
          const rr = tx + 1 - p.x;
          const u = p.z - tz;
          const dn = tz + 1 - p.z;
          const m = Math.min(l, rr, u, dn);
          if (m === l) p.x -= l + r;
          else if (m === rr) p.x += rr + r;
          else if (m === u) p.z -= u + r;
          else p.z += dn + r;
        }
      }
    }
    return hit;
  }

  // ------------------------------------------------------------------ update
  /** ix/iz: desired world-space move direction (length 0..1) */
  update(dt: number, ix: number, iz: number, paddle: boolean, fold: boolean) {
    this.time += dt;
    this.modeT += dt;
    this.paddleCd = Math.max(0, this.paddleCd - dt);
    this.foldCd = Math.max(0, this.foldCd - dt);
    this.gushCd = Math.max(0, this.gushCd - dt);
    this.updateDebris(dt);

    if (this.mode === 'done') return;
    if (this.mode === 'dissolve') {
      if (this.modeT > 1.6) this.respawn();
      return;
    }

    if (fold) this.tryFold();

    switch (this.mode) {
      case 'float':
        this.updateFloat(dt, ix, iz, paddle);
        break;
      case 'fall':
        this.updateFall(dt);
        break;
      case 'glide':
        this.updateGlide(dt, ix, iz);
        break;
    }
    if ((this.mode as Mode) === 'dissolve' || (this.mode as Mode) === 'done') return;

    const sp = Math.hypot(this.vx, this.vz);
    if (sp > 0.15) {
      const target = Math.atan2(this.vz, this.vx);
      let d = target - this.heading;
      while (d > Math.PI) d -= Math.PI * 2;
      while (d < -Math.PI) d += Math.PI * 2;
      this.heading += d * Math.min(1, dt * (this.form === 'crane' ? 6 : 4));
    }

    this.updateIntegrity(dt);
    this.updatePickups();
    this.updateHints();
  }

  private tryFold() {
    if (this.foldCd > 0 || !this.craneUnlocked) return;
    if (this.form === 'boat' && (this.mode === 'float' || this.mode === 'fall')) {
      this.form = 'crane';
      if (this.mode === 'float') {
        this.lastWater = { x: this.x, z: this.z };
        this.y += P.CRANE_FLAP;
      }
      this.mode = 'glide';
      this.vy = 0;
      this.modeT = 0;
      this.foldCd = P.FOLD_COOLDOWN;
      this.emit({ type: 'fold', form: 'crane' });
    } else if (this.form === 'crane' && this.mode === 'glide') {
      this.form = 'boat';
      this.mode = 'fall';
      this.fallFrom = this.y;
      this.vy = 0;
      this.modeT = 0;
      this.foldCd = P.FOLD_COOLDOWN;
      this.emit({ type: 'fold', form: 'boat' });
    }
  }

  private updateFloat(dt: number, ix: number, iz: number, paddle: boolean) {
    const t = this.tile(this.x, this.z)!;
    const level = surfaceY(t);
    const cx = t.cx * P.CURRENT;
    const cz = t.cz * P.CURRENT;
    // steer relative to the water
    let rx = this.vx - cx;
    let rz = this.vz - cz;
    const k = Math.min(1, P.BOAT_ACCEL * dt);
    rx += (ix * P.BOAT_SPEED - rx) * k;
    rz += (iz * P.BOAT_SPEED - rz) * k;
    this.vx = rx + cx;
    this.vz = rz + cz;

    if (paddle && this.paddleCd <= 0) {
      const l = Math.hypot(ix, iz);
      const dx = l > 0.2 ? ix / l : Math.cos(this.heading);
      const dz = l > 0.2 ? iz / l : Math.sin(this.heading);
      this.vx += dx * P.PADDLE_IMPULSE;
      this.vz += dz * P.PADDLE_IMPULSE;
      this.paddleCd = P.PADDLE_COOLDOWN;
      this.emit({ type: 'paddle' });
    }

    // whirlpools
    for (const w of this.ch.whirls) {
      const dx = w.x - this.x;
      const dz = w.z - this.z;
      const d = Math.hypot(dx, dz);
      if (d > P.WHIRL_R) continue;
      if (d < P.WHIRL_CORE) {
        this.integrity -= P.WHIRL_DMG;
        this.emit({ type: 'whirl' });
        if (this.integrity <= 0) this.startDissolve();
        else this.returnTo(this.checkpoint);
        return;
      }
      const f = 1 - d / P.WHIRL_R;
      this.vx += ((dx / d) * P.WHIRL_PULL * (f + 0.2) + (-dz / d) * 1.6 * f) * dt;
      this.vz += ((dz / d) * P.WHIRL_PULL * (f + 0.2) + (dx / d) * 1.6 * f) * dt;
    }

    const sp = Math.hypot(this.vx, this.vz);
    if (sp > 4.5) {
      this.vx *= 4.5 / sp;
      this.vz *= 4.5 / sp;
    }

    const p = { x: this.x + this.vx * dt, z: this.z + this.vz * dt };
    const hit = this.collide(p, P.BOAT_R, (tt) => !tt || tt.kind !== 'water' || surfaceY(tt) > level + 0.01);
    if (hit) {
      // lose some speed against walls
      this.vx *= 1 - Math.min(1, dt * 4);
      this.vz *= 1 - Math.min(1, dt * 4);
    }
    this.x = p.x;
    this.z = p.z;
    const under = this.tile(this.x, this.z)!;
    const s = surfaceY(under);
    if (under.kind === 'water' && s < level - 0.01) {
      this.mode = 'fall';
      this.fallFrom = level;
      this.vy = 0;
      this.modeT = 0;
    } else {
      this.y = level;
      this.lastWater = { x: this.x, z: this.z };
    }
  }

  private updateFall(dt: number) {
    this.vy -= P.GRAVITY * dt;
    this.y += this.vy * dt;
    this.vx *= 1 - Math.min(1, dt * 0.8);
    this.vz *= 1 - Math.min(1, dt * 0.8);
    const p = { x: this.x + this.vx * dt, z: this.z + this.vz * dt };
    this.collide(p, P.BOAT_R, (tt) => !tt || surfaceY(tt) > this.y + 0.01);
    this.x = p.x;
    this.z = p.z;
    const under = this.tile(this.x, this.z)!;
    const s = surfaceY(under);
    if (this.y <= s) {
      if (under.kind === 'water') {
        const levels = Math.max(0, (this.fallFrom - s) / P.LEVEL_STEP);
        this.y = s;
        this.mode = 'float';
        this.modeT = 0;
        this.vy = 0;
        const dmg = Math.round(P.SPLASH_PER_LEVEL * levels);
        this.integrity -= dmg;
        this.emit({ type: 'splash', size: Math.min(3, levels) });
        if (this.integrity <= 0) this.startDissolve();
      } else this.crash();
    }
  }

  private updateGlide(dt: number, ix: number, iz: number) {
    const l = Math.hypot(ix, iz);
    const dx = l > 0.2 ? ix / l : Math.cos(this.heading);
    const dz = l > 0.2 ? iz / l : Math.sin(this.heading);
    const k = Math.min(1, dt * 3);
    this.vx += (dx * P.CRANE_SPEED - this.vx) * k;
    this.vz += (dz * P.CRANE_SPEED - this.vz) * k;

    const t = this.tile(this.x, this.z);
    this.overVent = !!t?.vent;
    if (this.overVent) this.y = Math.min(P.VENT_TOP, this.y + (P.VENT_LIFT - P.CRANE_SINK) * dt);
    else this.y -= P.CRANE_SINK * dt;

    const p = { x: this.x + this.vx * dt, z: this.z + this.vz * dt };
    this.collide(p, P.BOAT_R, (tt) => !tt || surfaceY(tt) > this.y + 0.01);
    this.x = p.x;
    this.z = p.z;
    const under = this.tile(this.x, this.z)!;
    const s = surfaceY(under);
    if (this.y <= s) {
      if (under.kind === 'water') {
        this.y = s;
        this.form = 'boat';
        this.mode = 'float';
        this.modeT = 0;
        this.overVent = false;
        this.integrity -= 2;
        this.emit({ type: 'splash', size: 0.5 });
        this.emit({ type: 'fold', form: 'boat' });
      } else this.crash();
    }
  }

  private crash() {
    this.integrity -= P.CRASH_DMG;
    this.emit({ type: 'crash' });
    if (this.integrity <= 0) this.startDissolve();
    else this.returnTo(this.lastWater);
  }

  private returnTo(p: { x: number; z: number }) {
    this.x = p.x;
    this.z = p.z;
    this.y = this.surfaceAt(p.x, p.z);
    this.vx = this.vz = this.vy = 0;
    this.form = 'boat';
    this.mode = 'float';
    this.modeT = 0;
    this.overVent = false;
  }

  private startDissolve() {
    this.integrity = 0;
    this.mode = 'dissolve';
    this.modeT = 0;
    this.vx = this.vz = this.vy = 0;
    this.emit({ type: 'dissolve' });
  }

  private respawn() {
    this.returnTo(this.checkpoint);
    this.integrity = P.INTEGRITY_MAX;
    this.emit({ type: 'respawn' });
  }

  private updateIntegrity(dt: number) {
    const t = this.tile(this.x, this.z);
    this.sheltered = this.mode === 'float' && !!t?.awning;
    if (this.sheltered) {
      this.integrity = Math.min(P.INTEGRITY_MAX, this.integrity + P.SHELTER_DRY * dt);
      const tx = Math.floor(this.x) + 0.5;
      const tz = Math.floor(this.z) + 0.5;
      if (this.checkpoint.x !== tx || this.checkpoint.z !== tz) this.checkpoint = { x: tx, z: tz };
      if (!this.wasSheltered) this.emit({ type: 'shelter' });
    } else if (this.mode === 'glide' && this.overVent) {
      this.integrity = Math.min(P.INTEGRITY_MAX, this.integrity + P.VENT_DRY * dt);
    } else {
      this.integrity -= P.RAIN_SOAK * dt;
    }
    this.wasSheltered = this.sheltered;

    // downpipe gushes
    this.inGush = false;
    this.ch.gushes.forEach((g, i) => {
      if (!this.gushActive(i)) return;
      if (Math.hypot(g.x - this.x, g.z - this.z) > P.GUSH_R) return;
      if (this.y > this.surfaceAt(g.x, g.z) + 1.4) return;
      this.inGush = true;
      this.integrity -= P.GUSH_SOAK * dt;
      if (this.gushCd <= 0) {
        this.emit({ type: 'gush' });
        this.gushCd = 0.6;
      }
    });

    if (this.integrity <= 0) this.startDissolve();
  }

  private updatePickups() {
    if (this.mode === 'dissolve') return;
    this.ch.crayons.forEach((c, i) => {
      if (this.crayonTaken[i]) return;
      if (Math.hypot(c.x - this.x, c.z - this.z) > P.PICKUP_R) return;
      const cy = this.surfaceAt(c.x, c.z) + 0.25;
      if (Math.abs(this.y - cy) > P.PICKUP_H) return;
      this.crayonTaken[i] = true;
      this.integrity = Math.min(P.INTEGRITY_MAX, this.integrity + 10);
      this.emit({ type: 'crayon', count: this.crayonCount, total: this.ch.crayons.length });
    });
    const k = this.ch.key;
    if (k && !this.keyTaken && Math.hypot(k.x - this.x, k.z - this.z) < P.KEY_R) {
      this.keyTaken = true;
      this.craneUnlocked = true;
      this.emit({ type: 'key' });
      const hint = this.def.hints.find((h) => h.at === 'K');
      if (hint) this.emit({ type: 'hint', text: hint.text });
    }
    const g = this.ch.goal;
    if (this.mode === 'float' && Math.hypot(g.x - this.x, g.z - this.z) < P.GOAL_R) {
      this.mode = 'done';
      this.modeT = 0;
      this.vx = this.vz = 0;
      this.emit({ type: 'goal', time: this.time, crayons: this.crayonCount });
    }
  }

  private updateHints() {
    for (const h of this.def.hints) {
      if (h.at === 'start' || h.at === 'K' || this.hintsShown.has(h.at)) continue;
      if (h.at === 'u' && !this.craneUnlocked) continue;
      const tiles = this.ch.hintTiles[h.at] ?? [];
      if (tiles.some((p) => Math.hypot(p.x - this.x, p.z - this.z) < 2.3)) {
        this.hintsShown.add(h.at);
        this.emit({ type: 'hint', text: h.text });
      }
    }
  }

  private updateDebris(dt: number) {
    for (const d of this.debris) {
      d.age += dt;
      const t = this.tile(d.x, d.z);
      if (!t || t.kind !== 'water' || d.age > 30) {
        d.x = d.home.x;
        d.z = d.home.z;
        d.vx = d.vz = 0;
        d.age = 0;
        continue;
      }
      const level = surfaceY(t);
      const k = Math.min(1, dt * 1.2);
      d.vx += (t.cx * P.CURRENT * 0.8 - d.vx) * k + (Math.random() - 0.5) * dt * 0.8;
      d.vz += (t.cz * P.CURRENT * 0.8 - d.vz) * k + (Math.random() - 0.5) * dt * 0.8;
      const p = { x: d.x + d.vx * dt, z: d.z + d.vz * dt };
      if (this.collide(p, 0.2, (tt) => !tt || tt.kind !== 'water' || Math.abs(surfaceY(tt) - level) > 0.01)) {
        d.vx *= -0.3;
        d.vz *= -0.3;
      }
      d.x = p.x;
      d.z = p.z;
      d.spin += dt * (0.5 + Math.hypot(d.vx, d.vz));

      // collide with the boat (only when floating on the same level)
      if (this.mode !== 'float' || Math.abs(this.y - level) > 0.05) continue;
      const dx = this.x - d.x;
      const dz = this.z - d.z;
      const dist = Math.hypot(dx, dz);
      const min = P.BOAT_R + 0.2;
      if (dist < min && dist > 1e-6) {
        const nx = dx / dist;
        const nz = dz / dist;
        const rel = (this.vx - d.vx) * nx + (this.vz - d.vz) * nz;
        const push = (min - dist) / 2;
        this.x += nx * push;
        this.z += nz * push;
        d.x -= nx * push;
        d.z -= nz * push;
        if (rel < 0) {
          this.vx -= rel * nx * 1.2;
          this.vz -= rel * nz * 1.2;
          d.vx += rel * nx * 0.8;
          d.vz += rel * nz * 0.8;
          if (-rel > 1.4) {
            this.integrity -= 4;
            this.emit({ type: 'bump' });
          }
        }
      }
    }
  }
}
