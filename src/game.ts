/**
 * Core simulation for one room. Rendering-agnostic; emits events for UI/audio.
 */
import { parseRoom, TILE, type ParsedRoom, type RoomDef, type Vec } from './levels';

export const C = {
  PLAYER_R: 9,
  MAX_SPEED: 175,
  ACCEL: 9, // velocity approach rate (1/s)
  GLOW_MAX: 100,
  DRAIN: 1.5,
  DIM_DRAIN: 0.45,
  PULSE_COST: 12,
  PULSE_RADIUS: 150,
  PULSE_COOLDOWN: 0.6,
  CANDLE_R: 46,
  CANDLE_RECHARGE: 45,
  MOTH_R: 10,
  MOTH_WANDER: 45,
  MOTH_CHASE: 125,
  MOTH_DMG: 15,
  SPIDER_R: 13,
  SPIDER_SPEED: 75,
  SPIDER_DMG: 25,
  DRIP_PERIOD: 3.2,
  DRIP_WARN: 0.8,
  DRIP_SPLASH: 0.25,
  DRIP_R: 28,
  DRIP_DMG: 30,
  FLOWER_AWAKE: 8,
  DRAUGHT_FORCE: 430,
  INVULN: 1.2,
  RESPAWN_GLOW: 85,
  /** Lumi's flight height above the floor (game units; 40 = one tile) */
  HOVER: 22,
};

export type GameEvent =
  | { type: 'shard'; index: number; text: string; remaining: number }
  | { type: 'petal' }
  | { type: 'hit' }
  | { type: 'pulse' }
  | { type: 'candle' }
  | { type: 'flower' }
  | { type: 'gate' }
  | { type: 'exitOpen' }
  | { type: 'fade' }
  | { type: 'respawn' }
  | { type: 'complete'; time: number; petals: number };

export interface Moth extends Vec {
  vx: number;
  vy: number;
  home: Vec;
  stun: number;
  wanderA: number;
  chasing: boolean;
  phase: number;
}
export interface Spider extends Vec {
  axis: 'h' | 'v';
  dir: number;
  anchor: Vec;
  phase: number;
}
export interface Flower extends Vec {
  group: number;
  awake: number;
}
export interface Gate {
  tx: number;
  ty: number;
  group: number;
  open: boolean;
  openT: number;
}
export interface Drip extends Vec {
  offset: number;
}
export interface Particle {
  x: number;
  y: number;
  /** height above the floor (game units), used by the 3D renderer */
  z: number;
  vz: number;
  vx: number;
  vy: number;
  life: number;
  max: number;
  color: string;
  size: number;
}
export interface Ring {
  x: number;
  y: number;
  t: number;
  max: number;
  radius: number;
  color: string;
}

export class Game {
  readonly def: RoomDef;
  readonly room: ParsedRoom;
  state: 'playing' | 'fading' | 'complete' = 'playing';
  time = 0;
  stateT = 0;

  // player
  px: number;
  py: number;
  vx = 0;
  vy = 0;
  facing = -Math.PI / 2;
  glow = C.GLOW_MAX;
  lightR = 0; // smoothed light radius
  dimmed = false;
  invuln = 0;
  pulseCd = 0;
  checkpoint: Vec;

  candles: { x: number; y: number; lit: boolean; flick: number }[];
  shards: { x: number; y: number; taken: boolean }[];
  petals: { x: number; y: number; taken: boolean }[];
  moths: Moth[];
  spiders: Spider[];
  flowers: Flower[];
  gates: Gate[];
  drips: Drip[];
  draughtGrid: Map<number, { dx: number; dy: number }>;
  particles: Particle[] = [];
  rings: Ring[] = [];
  shardsTaken = 0;
  petalsTaken = 0;
  exitOpen = false;

  private events: GameEvent[] = [];

  constructor(def: RoomDef) {
    this.def = def;
    this.room = parseRoom(def);
    const r = this.room;
    this.px = r.start.x;
    this.py = r.start.y;
    this.checkpoint = { ...r.start };
    this.lightR = this.targetLightR();
    this.candles = r.candles.map((c) => ({ ...c, flick: Math.random() * 10 }));
    this.shards = r.shards.map((s) => ({ ...s, taken: false }));
    this.petals = r.petals.map((s) => ({ ...s, taken: false }));
    this.moths = r.moths.map((m) => ({
      ...m,
      vx: 0,
      vy: 0,
      home: { ...m },
      stun: 0,
      wanderA: Math.random() * Math.PI * 2,
      chasing: false,
      phase: Math.random() * 10,
    }));
    this.spiders = r.spiders.map((s) => ({ ...s, dir: 1, anchor: { ...s }, phase: Math.random() * 10 }));
    this.flowers = r.flowers.map((f) => ({ ...f, awake: 0 }));
    this.gates = r.gates.map((g) => ({ ...g, open: false, openT: 0 }));
    this.drips = r.drips.map((d, i) => ({ ...d, offset: (i * 1.3) % C.DRIP_PERIOD }));
    this.draughtGrid = new Map(r.draughts.map((d) => [d.ty * r.w + d.tx, { dx: d.dx, dy: d.dy }]));
  }

  drainEvents(): GameEvent[] {
    const e = this.events;
    this.events = [];
    return e;
  }

  // ---------------------------------------------------------------- world queries
  solidAt(tx: number, ty: number): boolean {
    const r = this.room;
    if (tx < 0 || ty < 0 || tx >= r.w || ty >= r.h) return true;
    if (r.walls[ty * r.w + tx]) return true;
    for (const g of this.gates) if (!g.open && g.tx === tx && g.ty === ty) return true;
    return false;
  }

  /** push a circle out of solid tiles; returns true if it collided */
  private collide(p: { x: number; y: number }, rad: number): boolean {
    let hit = false;
    const tx0 = Math.floor((p.x - rad) / TILE);
    const tx1 = Math.floor((p.x + rad) / TILE);
    const ty0 = Math.floor((p.y - rad) / TILE);
    const ty1 = Math.floor((p.y + rad) / TILE);
    for (let ty = ty0; ty <= ty1; ty++) {
      for (let tx = tx0; tx <= tx1; tx++) {
        if (!this.solidAt(tx, ty)) continue;
        const cx = Math.max(tx * TILE, Math.min(p.x, (tx + 1) * TILE));
        const cy = Math.max(ty * TILE, Math.min(p.y, (ty + 1) * TILE));
        const dx = p.x - cx;
        const dy = p.y - cy;
        const d2 = dx * dx + dy * dy;
        if (d2 < rad * rad) {
          hit = true;
          if (d2 > 1e-6) {
            const d = Math.sqrt(d2);
            p.x += (dx / d) * (rad - d);
            p.y += (dy / d) * (rad - d);
          } else {
            // centre inside tile: push out along shortest axis
            const left = p.x - tx * TILE;
            const right = (tx + 1) * TILE - p.x;
            const up = p.y - ty * TILE;
            const down = (ty + 1) * TILE - p.y;
            const m = Math.min(left, right, up, down);
            if (m === left) p.x -= left + rad;
            else if (m === right) p.x += right + rad;
            else if (m === up) p.y -= up + rad;
            else p.y += down + rad;
          }
        }
      }
    }
    return hit;
  }

  lineOfSight(ax: number, ay: number, bx: number, by: number): boolean {
    const d = Math.hypot(bx - ax, by - ay);
    const steps = Math.ceil(d / 12);
    for (let i = 1; i < steps; i++) {
      const t = i / steps;
      if (this.solidAt(Math.floor((ax + (bx - ax) * t) / TILE), Math.floor((ay + (by - ay) * t) / TILE))) return false;
    }
    return true;
  }

  targetLightR(): number {
    if (this.state === 'fading') return 0;
    const g = Math.max(0, this.glow);
    return this.dimmed ? 26 + g * 0.12 : 46 + g * 1.9;
  }

  // ---------------------------------------------------------------- update
  update(dt: number, mx: number, my: number, dim: boolean, pulse: boolean) {
    this.time += dt;
    this.stateT += dt;
    this.updateParticles(dt);

    if (this.state === 'complete') return;

    if (this.state === 'fading') {
      this.lightR += (0 - this.lightR) * Math.min(1, dt * 4);
      if (this.stateT > 1.4) this.respawn();
      this.updateHazards(dt);
      return;
    }

    this.dimmed = dim;
    this.invuln = Math.max(0, this.invuln - dt);
    this.pulseCd = Math.max(0, this.pulseCd - dt);

    // --- movement
    const tvx = mx * C.MAX_SPEED * (dim ? 0.8 : 1);
    const tvy = my * C.MAX_SPEED * (dim ? 0.8 : 1);
    const k = Math.min(1, C.ACCEL * dt);
    this.vx += (tvx - this.vx) * k;
    this.vy += (tvy - this.vy) * k;

    const dr = this.draughtGrid.get(Math.floor(this.py / TILE) * this.room.w + Math.floor(this.px / TILE));
    if (dr) {
      this.vx += dr.dx * C.DRAUGHT_FORCE * dt;
      this.vy += dr.dy * C.DRAUGHT_FORCE * dt;
      if (Math.random() < dt * 20) this.spawnParticle(this.px - dr.dx * 30 + (Math.random() - 0.5) * 30, this.py - dr.dy * 30 + (Math.random() - 0.5) * 30, dr.dx * 200, dr.dy * 200, 0.4, 'rgba(200,220,255,0.5)', 1.5);
    }
    const sp = Math.hypot(this.vx, this.vy);
    if (sp > 300) {
      this.vx *= 300 / sp;
      this.vy *= 300 / sp;
    }
    if (sp > 15) this.facing = lerpAngle(this.facing, Math.atan2(this.vy, this.vx), Math.min(1, dt * 10));

    const p = { x: this.px + this.vx * dt, y: this.py + this.vy * dt };
    this.collide(p, C.PLAYER_R);
    this.px = p.x;
    this.py = p.y;

    // --- glow
    this.glow -= (dim ? C.DIM_DRAIN : C.DRAIN) * dt;
    const tr = this.targetLightR();
    this.lightR += (tr - this.lightR) * Math.min(1, dt * 6);

    // trail sparkles
    if (!dim && Math.random() < dt * 14) {
      this.spawnParticle(this.px + (Math.random() - 0.5) * 6, this.py + (Math.random() - 0.5) * 6, (Math.random() - 0.5) * 20, (Math.random() - 0.5) * 20 + 10, 0.8, 'rgba(255,214,120,0.9)', 1.6);
    }

    // --- pulse
    if (pulse && this.pulseCd <= 0 && this.glow > C.PULSE_COST * 0.5) {
      this.doPulse();
    }

    // --- candles
    for (const c of this.candles) {
      c.flick += dt;
      if (dist(c, this) < C.CANDLE_R) {
        if (!c.lit) {
          c.lit = true;
          this.emit({ type: 'candle' });
          this.burst(c.x, c.y - 10, 18, 'rgba(255,190,90,1)');
        }
        this.checkpoint = { x: c.x, y: c.y + 24 };
        if (this.glow < C.GLOW_MAX) this.glow = Math.min(C.GLOW_MAX, this.glow + C.CANDLE_RECHARGE * dt);
      }
    }

    // --- pickups
    this.shards.forEach((s) => {
      if (s.taken || dist(s, this) > 22) return;
      s.taken = true;
      const idx = this.shardsTaken++;
      this.burst(s.x, s.y, 30, 'rgba(140,235,255,1)');
      this.glow = Math.min(C.GLOW_MAX, this.glow + 15);
      const remaining = this.shards.length - this.shardsTaken;
      this.emit({ type: 'shard', index: idx, text: this.def.memories[idx], remaining });
      if (remaining === 0) {
        this.exitOpen = true;
        this.emit({ type: 'exitOpen' });
      }
    });
    this.petals.forEach((s) => {
      if (s.taken || dist(s, this) > 20) return;
      s.taken = true;
      this.petalsTaken++;
      this.burst(s.x, s.y, 16, 'rgba(255,160,205,1)');
      this.emit({ type: 'petal' });
    });

    // --- exit
    if (this.exitOpen && dist(this.room.exit, this) < 26) {
      this.state = 'complete';
      this.stateT = 0;
      this.burst(this.room.exit.x, this.room.exit.y, 60, 'rgba(255,230,160,1)');
      this.emit({ type: 'complete', time: this.time, petals: this.petalsTaken });
      return;
    }

    this.updateHazards(dt);
    this.updatePuzzles(dt);

    if (this.glow <= 0) {
      this.glow = 0;
      this.state = 'fading';
      this.stateT = 0;
      this.burst(this.px, this.py, 24, 'rgba(255,200,120,0.8)');
      this.emit({ type: 'fade' });
    }
  }

  private doPulse() {
    this.glow -= C.PULSE_COST;
    this.pulseCd = C.PULSE_COOLDOWN;
    this.rings.push({ x: this.px, y: this.py, t: 0, max: 0.55, radius: C.PULSE_RADIUS, color: '255,220,140' });
    this.emit({ type: 'pulse' });
    for (const m of this.moths) {
      const d = dist(m, this);
      if (d < C.PULSE_RADIUS) {
        m.stun = 2.6;
        const a = Math.atan2(m.y - this.py, m.x - this.px);
        m.vx = Math.cos(a) * 260;
        m.vy = Math.sin(a) * 260;
      }
    }
    for (const f of this.flowers) {
      if (dist(f, this) < C.PULSE_RADIUS && this.lineOfSight(this.px, this.py, f.x, f.y)) {
        if (f.awake <= 0) this.emit({ type: 'flower' });
        f.awake = C.FLOWER_AWAKE;
        this.burst(f.x, f.y, 10, 'rgba(120,255,220,1)');
      }
    }
  }

  private hurt(amount: number, fromX: number, fromY: number) {
    if (this.invuln > 0 || this.state !== 'playing') return;
    this.glow -= amount;
    this.invuln = C.INVULN;
    const a = Math.atan2(this.py - fromY, this.px - fromX);
    this.vx = Math.cos(a) * 260;
    this.vy = Math.sin(a) * 260;
    this.burst(this.px, this.py, 14, 'rgba(255,120,90,1)');
    this.emit({ type: 'hit' });
  }

  private updateHazards(dt: number) {
    const playing = this.state === 'playing';
    // moths
    for (const m of this.moths) {
      m.phase += dt;
      if (m.stun > 0) {
        m.stun -= dt;
        m.vx *= 1 - Math.min(1, dt * 2.5);
        m.vy *= 1 - Math.min(1, dt * 2.5);
      } else {
        const d = dist(m, this);
        const attractR = this.dimmed ? 34 : this.lightR * 1.35;
        m.chasing = playing && d < attractR && this.lineOfSight(m.x, m.y, this.px, this.py);
        let tx: number;
        let ty: number;
        let speed: number;
        if (m.chasing) {
          // orbit-ish approach: moths spiral toward light
          const a = Math.atan2(this.py - m.y, this.px - m.x) + Math.sin(m.phase * 3) * 0.6;
          tx = Math.cos(a);
          ty = Math.sin(a);
          speed = C.MOTH_CHASE;
        } else {
          m.wanderA += (Math.random() - 0.5) * dt * 4;
          // drift back toward home if far
          const hd = dist(m, m.home);
          if (hd > 90) m.wanderA = lerpAngle(m.wanderA, Math.atan2(m.home.y - m.y, m.home.x - m.x), dt * 2);
          tx = Math.cos(m.wanderA);
          ty = Math.sin(m.wanderA);
          speed = C.MOTH_WANDER;
        }
        const k = Math.min(1, dt * 3);
        m.vx += (tx * speed - m.vx) * k;
        m.vy += (ty * speed - m.vy) * k;
        if (playing && d < C.MOTH_R + C.PLAYER_R) {
          this.hurt(C.MOTH_DMG, m.x, m.y);
          m.stun = 1.2;
          m.vx = -m.vx * 2;
          m.vy = -m.vy * 2;
        }
      }
      const p = { x: m.x + m.vx * dt, y: m.y + m.vy * dt };
      if (this.collide(p, C.MOTH_R)) m.wanderA += Math.PI * (0.5 + Math.random());
      m.x = p.x;
      m.y = p.y;
    }

    // spiders
    for (const s of this.spiders) {
      s.phase += dt;
      const sx = s.axis === 'h' ? s.dir : 0;
      const sy = s.axis === 'v' ? s.dir : 0;
      const nx = s.x + sx * C.SPIDER_SPEED * dt;
      const ny = s.y + sy * C.SPIDER_SPEED * dt;
      const aheadX = Math.floor((nx + sx * (C.SPIDER_R + 2)) / TILE);
      const aheadY = Math.floor((ny + sy * (C.SPIDER_R + 2)) / TILE);
      if (this.solidAt(aheadX, aheadY)) s.dir *= -1;
      else {
        s.x = nx;
        s.y = ny;
      }
      if (playing && dist(s, this) < C.SPIDER_R + C.PLAYER_R) this.hurt(C.SPIDER_DMG, s.x, s.y);
    }

    // drips
    for (const d of this.drips) {
      const t = (this.time + d.offset) % C.DRIP_PERIOD;
      const splashStart = C.DRIP_PERIOD - C.DRIP_SPLASH;
      if (t >= splashStart) {
        if (t - dt < splashStart) this.burst(d.x, d.y, 12, 'rgba(140,180,255,0.9)');
        if (playing && dist(d, this) < C.DRIP_R) this.hurt(C.DRIP_DMG, d.x, d.y - 1);
      }
    }
  }

  private updatePuzzles(dt: number) {
    for (const f of this.flowers) f.awake = Math.max(0, f.awake - dt);
    for (const g of this.gates) {
      if (g.open) {
        g.openT += dt;
        continue;
      }
      const fl = this.flowers.filter((f) => f.group === g.group);
      if (fl.length && fl.every((f) => f.awake > 0)) {
        g.open = true;
        this.burst((g.tx + 0.5) * TILE, (g.ty + 0.5) * TILE, 30, 'rgba(120,255,220,1)');
        this.emit({ type: 'gate' });
      }
    }
  }

  private respawn() {
    this.state = 'playing';
    this.stateT = 0;
    this.px = this.checkpoint.x;
    this.py = this.checkpoint.y;
    const p = { x: this.px, y: this.py };
    this.collide(p, C.PLAYER_R);
    this.px = p.x;
    this.py = p.y;
    this.vx = this.vy = 0;
    this.glow = C.RESPAWN_GLOW;
    this.invuln = 2;
    // calm the moths down
    for (const m of this.moths) {
      m.x = m.home.x;
      m.y = m.home.y;
      m.stun = 1;
    }
    this.emit({ type: 'respawn' });
  }

  // ---------------------------------------------------------------- particles
  private emit(e: GameEvent) {
    this.events.push(e);
  }

  spawnParticle(x: number, y: number, vx: number, vy: number, life: number, color: string, size: number, z = C.HOVER, vz = 0) {
    if (this.particles.length > 400) return;
    this.particles.push({ x, y, z, vz, vx, vy, life, max: life, color, size });
  }

  burst(x: number, y: number, n: number, color: string) {
    for (let i = 0; i < n; i++) {
      const a = Math.random() * Math.PI * 2;
      const s = 30 + Math.random() * 120;
      this.spawnParticle(x, y, Math.cos(a) * s, Math.sin(a) * s, 0.5 + Math.random() * 0.7, color, 1.5 + Math.random() * 2, C.HOVER, (Math.random() - 0.3) * 120);
    }
  }

  private updateParticles(dt: number) {
    for (const p of this.particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.z = Math.max(1, p.z + p.vz * dt);
      p.vz *= 1 - Math.min(1, dt * 2);
      p.vx *= 1 - Math.min(1, dt * 2);
      p.vy *= 1 - Math.min(1, dt * 2);
    }
    this.particles = this.particles.filter((p) => p.life > 0);
    for (const r of this.rings) r.t += dt;
    this.rings = this.rings.filter((r) => r.t < r.max);
  }
}

export function dist(a: Vec, b: { px?: number; py?: number; x?: number; y?: number }): number {
  const bx = b.px ?? b.x ?? 0;
  const by = b.py ?? b.y ?? 0;
  return Math.hypot(a.x - bx, a.y - by);
}

function lerpAngle(a: number, b: number, t: number): number {
  let d = b - a;
  while (d > Math.PI) d -= Math.PI * 2;
  while (d < -Math.PI) d += Math.PI * 2;
  return a + d * t;
}
