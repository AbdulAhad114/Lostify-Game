/**
 * Canvas renderer: prerendered room, entities, darkness/light layer, additive glows.
 * All art is procedural, so there are no image assets.
 */
import { C, type Game } from './game';
import { TILE, type Theme } from './levels';
import type { Input } from './input';

interface Palette {
  floorA: string;
  floorB: string;
  line: string;
  wall: string;
  wallTop: string;
  wallFace: string;
  deco: string[];
}

const PALETTES: Record<Theme, Palette> = {
  attic: {
    floorA: '#4a3423',
    floorB: '#3f2c1d',
    line: 'rgba(0,0,0,0.35)',
    wall: '#1c140f',
    wallTop: '#2a1f17',
    wallFace: '#5a4330',
    deco: ['#6b4e34', '#7d6a55', '#2f2a35'],
  },
  hallway: {
    floorA: '#4a2232',
    floorB: '#3e1c2a',
    line: 'rgba(255,200,120,0.08)',
    wall: '#16121c',
    wallTop: '#231c2c',
    wallFace: '#4b3b52',
    deco: ['#8a5a2e', '#6d3048', '#b08a50'],
  },
  kitchen: {
    floorA: '#cfc6b4',
    floorB: '#2f3a44',
    line: 'rgba(0,0,0,0.25)',
    wall: '#141a1f',
    wallTop: '#1f2830',
    wallFace: '#56707a',
    deco: ['#e8d8b0', '#a86a3a', '#f2efe8'],
  },
  garden: {
    floorA: '#203a22',
    floorB: '#1a311c',
    line: 'rgba(0,0,0,0.2)',
    wall: '#0f140f',
    wallTop: '#1c2a1a',
    wallFace: '#4a3a26',
    deco: ['#2f5a2c', '#3c6e34', '#6b6a5a', '#d8d2b0'],
  },
};

const GATE_COLORS = ['', '120,255,220', '255,150,210', '170,160,255'];

export class Renderer {
  private ctx: CanvasRenderingContext2D;
  private light: HTMLCanvasElement;
  private lctx: CanvasRenderingContext2D;
  private roomCanvas: HTMLCanvasElement | null = null;
  private roomFor: Game | null = null;
  private readonly RS = 2; // prerender scale

  cssW = 0;
  cssH = 0;
  dpr = 1;
  zoom = 1;
  camX = 0;
  camY = 0;
  shake = 0;

  constructor(private canvas: HTMLCanvasElement) {
    this.ctx = canvas.getContext('2d', { alpha: false })!;
    this.light = document.createElement('canvas');
    this.lctx = this.light.getContext('2d')!;
  }

  resize() {
    this.dpr = Math.min(window.devicePixelRatio || 1, 2.5);
    this.cssW = window.innerWidth;
    this.cssH = window.innerHeight;
    this.canvas.width = Math.round(this.cssW * this.dpr);
    this.canvas.height = Math.round(this.cssH * this.dpr);
    // light layer at half device resolution: gradients are soft, so this is invisible but fast
    this.light.width = Math.max(1, Math.round(this.canvas.width / 2));
    this.light.height = Math.max(1, Math.round(this.canvas.height / 2));
    this.zoom = Math.min(this.cssW / (9 * TILE), this.cssH / (13 * TILE));
    this.zoom = Math.max(0.6, this.zoom);
  }

  snapCamera(g: Game) {
    this.camX = g.px;
    this.camY = g.py;
    this.clampCam(g);
  }

  private clampCam(g: Game) {
    const vw = this.cssW / this.zoom;
    const vh = this.cssH / this.zoom;
    const mw = g.room.w * TILE;
    const mh = g.room.h * TILE;
    this.camX = vw >= mw ? mw / 2 : Math.max(vw / 2, Math.min(mw - vw / 2, this.camX));
    this.camY = vh >= mh ? mh / 2 : Math.max(vh / 2, Math.min(mh - vh / 2, this.camY));
  }

  // ------------------------------------------------------------------ prerender
  private buildRoom(g: Game) {
    const { w, h, walls } = g.room;
    const pal = PALETTES[g.def.theme];
    const RS = this.RS;
    const c = document.createElement('canvas');
    c.width = w * TILE * RS;
    c.height = h * TILE * RS;
    const x = c.getContext('2d')!;
    x.scale(RS, RS);
    let seed = 1234 + w * 7 + h * 13;
    const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
    const theme = g.def.theme;

    // floor
    for (let ty = 0; ty < h; ty++) {
      for (let tx = 0; tx < w; tx++) {
        const px = tx * TILE;
        const py = ty * TILE;
        if (theme === 'kitchen') {
          x.fillStyle = (tx + ty) % 2 ? pal.floorA : pal.floorB;
          x.fillRect(px, py, TILE, TILE);
        } else if (theme === 'attic') {
          // planks: horizontal boards, staggered joints
          x.fillStyle = ty % 2 ? pal.floorA : pal.floorB;
          x.fillRect(px, py, TILE, TILE);
          x.fillStyle = pal.line;
          x.fillRect(px, py + TILE / 2 - 0.5, TILE, 1);
          x.fillRect(px + ((ty % 3) * 13 + 5), py, 1, TILE / 2);
          x.fillRect(px + ((ty % 3) * 7 + 22) % TILE, py + TILE / 2, 1, TILE / 2);
        } else if (theme === 'hallway') {
          x.fillStyle = pal.floorA;
          x.fillRect(px, py, TILE, TILE);
          // runner rug diamond pattern
          x.strokeStyle = pal.line;
          x.lineWidth = 1;
          x.beginPath();
          x.moveTo(px + TILE / 2, py + 4);
          x.lineTo(px + TILE - 4, py + TILE / 2);
          x.lineTo(px + TILE / 2, py + TILE - 4);
          x.lineTo(px + 4, py + TILE / 2);
          x.closePath();
          x.stroke();
        } else {
          x.fillStyle = (tx * 3 + ty * 5) % 7 < 3 ? pal.floorA : pal.floorB;
          x.fillRect(px, py, TILE, TILE);
        }
      }
    }
    // floor speckle / deco
    for (let ty = 0; ty < h; ty++) {
      for (let tx = 0; tx < w; tx++) {
        if (walls[ty * w + tx]) continue;
        const n = theme === 'garden' ? 6 : 2;
        for (let i = 0; i < n; i++) {
          if (rnd() < 0.5) continue;
          x.fillStyle = pal.deco[Math.floor(rnd() * pal.deco.length)];
          const dx = tx * TILE + rnd() * TILE;
          const dy = ty * TILE + rnd() * TILE;
          if (theme === 'garden') {
            // grass blade
            x.globalAlpha = 0.7;
            x.fillRect(dx, dy, 1.2, 3 + rnd() * 4);
          } else {
            x.globalAlpha = 0.35;
            x.fillRect(dx, dy, 1 + rnd() * 2, 1 + rnd() * 2);
          }
          x.globalAlpha = 1;
        }
      }
    }
    // walls
    for (let ty = 0; ty < h; ty++) {
      for (let tx = 0; tx < w; tx++) {
        if (!walls[ty * w + tx]) continue;
        const px = tx * TILE;
        const py = ty * TILE;
        x.fillStyle = pal.wall;
        x.fillRect(px, py, TILE, TILE);
        const below = ty + 1 < h && !walls[(ty + 1) * w + tx];
        if (below) {
          // front face, gives a little top-down depth
          x.fillStyle = pal.wallFace;
          x.fillRect(px, py + TILE * 0.62, TILE, TILE * 0.38);
          x.fillStyle = 'rgba(0,0,0,0.25)';
          for (let i = 1; i < 4; i++) x.fillRect(px + i * 10, py + TILE * 0.62, 1, TILE * 0.38);
          x.fillStyle = pal.wallTop;
          x.fillRect(px, py, TILE, TILE * 0.62);
          // soft shadow on floor
          const gr = x.createLinearGradient(0, py + TILE, 0, py + TILE + 10);
          gr.addColorStop(0, 'rgba(0,0,0,0.45)');
          gr.addColorStop(1, 'rgba(0,0,0,0)');
          x.fillStyle = gr;
          x.fillRect(px, py + TILE, TILE, 10);
        }
      }
    }
    // draughts: faint floor arrows
    for (const d of g.room.draughts) {
      x.save();
      x.translate((d.tx + 0.5) * TILE, (d.ty + 0.5) * TILE);
      x.rotate(Math.atan2(d.dy, d.dx));
      x.strokeStyle = 'rgba(200,220,255,0.18)';
      x.lineWidth = 2;
      x.beginPath();
      x.moveTo(-8, -6);
      x.lineTo(2, 0);
      x.lineTo(-8, 6);
      x.stroke();
      x.restore();
    }
    // drip puddles
    for (const d of g.room.drips) {
      x.fillStyle = 'rgba(90,130,200,0.35)';
      x.beginPath();
      x.ellipse(d.x, d.y, 16, 10, 0, 0, Math.PI * 2);
      x.fill();
    }
    this.roomCanvas = c;
    this.roomFor = g;
  }

  // ------------------------------------------------------------------ frame
  draw(g: Game, input: Input | null, dt: number) {
    if (this.roomFor !== g) this.buildRoom(g);
    const ctx = this.ctx;
    const { dpr, zoom } = this;
    const t = g.time;

    // camera follow with slight look-ahead
    const lx = g.px + g.vx * 0.25;
    const ly = g.py + g.vy * 0.25;
    const k = Math.min(1, dt * 5);
    this.camX += (lx - this.camX) * k;
    this.camY += (ly - this.camY) * k;
    this.clampCam(g);
    this.shake = Math.max(0, this.shake - dt * 30);
    const sx = (Math.random() - 0.5) * this.shake;
    const sy = (Math.random() - 0.5) * this.shake;

    const ox = this.cssW / 2 - (this.camX + sx) * zoom;
    const oy = this.cssH / 2 - (this.camY + sy) * zoom;
    const toScreen = (wx: number, wy: number) => [wx * zoom + ox, wy * zoom + oy] as const;

    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.fillStyle = '#040308';
    ctx.fillRect(0, 0, this.canvas.width, this.canvas.height);

    // ---- world
    ctx.setTransform(dpr * zoom, 0, 0, dpr * zoom, dpr * ox, dpr * oy);
    ctx.imageSmoothingEnabled = true;
    ctx.drawImage(this.roomCanvas!, 0, 0, g.room.w * TILE, g.room.h * TILE);

    this.drawGates(ctx, g);
    this.drawDrips(ctx, g, t);
    this.drawCandles(ctx, g, t);
    this.drawFlowers(ctx, g, t);
    this.drawExit(ctx, g, t);
    this.drawShards(ctx, g, t);
    this.drawPetals(ctx, g, t);
    this.drawSpiders(ctx, g, t);
    this.drawMoths(ctx, g, t);
    this.drawPlayer(ctx, g, t);

    // ---- darkness
    this.drawDarkness(g, t, toScreen);
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.drawImage(this.light, 0, 0, this.canvas.width, this.canvas.height);

    // ---- additive glows (visible through the dark)
    ctx.setTransform(dpr * zoom, 0, 0, dpr * zoom, dpr * ox, dpr * oy);
    ctx.globalCompositeOperation = 'lighter';
    this.drawGlows(ctx, g, t);
    for (const p of g.particles) {
      const a = Math.max(0, p.life / p.max);
      ctx.globalAlpha = a;
      ctx.fillStyle = p.color;
      ctx.beginPath();
      ctx.arc(p.x, p.y, p.size * (0.5 + a * 0.5), 0, Math.PI * 2);
      ctx.fill();
    }
    ctx.globalAlpha = 1;
    for (const r of g.rings) {
      const f = r.t / r.max;
      ctx.strokeStyle = `rgba(${r.color},${(1 - f) * 0.8})`;
      ctx.lineWidth = 6 * (1 - f) + 1;
      ctx.beginPath();
      ctx.arc(r.x, r.y, r.radius * easeOut(f), 0, Math.PI * 2);
      ctx.stroke();
    }
    ctx.globalCompositeOperation = 'source-over';

    // ---- screen-space UI: joystick
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    if (input?.stick.active) {
      const s = input.stick;
      ctx.strokeStyle = 'rgba(255,220,150,0.25)';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(s.ox, s.oy, input.radius, 0, Math.PI * 2);
      ctx.stroke();
      let dx = s.x - s.ox;
      let dy = s.y - s.oy;
      const d = Math.hypot(dx, dy);
      if (d > input.radius) {
        dx = (dx / d) * input.radius;
        dy = (dy / d) * input.radius;
      }
      ctx.fillStyle = 'rgba(255,220,150,0.3)';
      ctx.beginPath();
      ctx.arc(s.ox + dx, s.oy + dy, 22, 0, Math.PI * 2);
      ctx.fill();
    }
    // red vignette when low on glow
    if (g.glow < 25 && g.state === 'playing') {
      const a = (1 - g.glow / 25) * (0.25 + 0.1 * Math.sin(t * 6));
      const vg = ctx.createRadialGradient(this.cssW / 2, this.cssH / 2, Math.min(this.cssW, this.cssH) * 0.3, this.cssW / 2, this.cssH / 2, Math.max(this.cssW, this.cssH) * 0.7);
      vg.addColorStop(0, 'rgba(120,20,20,0)');
      vg.addColorStop(1, `rgba(120,20,20,${a})`);
      ctx.fillStyle = vg;
      ctx.fillRect(0, 0, this.cssW, this.cssH);
    }
  }

  private drawDarkness(g: Game, t: number, toScreen: (x: number, y: number) => readonly [number, number]) {
    const l = this.lctx;
    const s = (this.light.width / this.cssW); // css px -> light px
    const z = this.zoom * s;
    l.globalCompositeOperation = 'source-over';
    l.fillStyle = 'rgba(4,3,9,0.975)';
    l.fillRect(0, 0, this.light.width, this.light.height);
    l.globalCompositeOperation = 'destination-out';

    const hole = (wx: number, wy: number, r: number, strength = 1) => {
      if (r <= 1) return;
      const [cx, cy] = toScreen(wx, wy);
      const x = cx * s;
      const y = cy * s;
      const rr = r * z;
      if (x + rr < 0 || y + rr < 0 || x - rr > this.light.width || y - rr > this.light.height) return;
      const gr = l.createRadialGradient(x, y, 0, x, y, rr);
      gr.addColorStop(0, `rgba(0,0,0,${strength})`);
      gr.addColorStop(0.55, `rgba(0,0,0,${strength * 0.75})`);
      gr.addColorStop(1, 'rgba(0,0,0,0)');
      l.fillStyle = gr;
      l.beginPath();
      l.arc(x, y, rr, 0, Math.PI * 2);
      l.fill();
    };

    const flick = 1 + Math.sin(t * 13) * 0.02 + Math.sin(t * 7.3) * 0.02;
    hole(g.px, g.py, g.lightR * flick);
    for (const c of g.candles) if (c.lit) hole(c.x, c.y - 8, 105 + Math.sin(c.flick * 11) * 4, 0.9);
    for (const sh of g.shards) if (!sh.taken) hole(sh.x, sh.y, 30 + Math.sin(t * 3) * 4, 0.55);
    for (const f of g.flowers) if (f.awake > 0) hole(f.x, f.y, 70, 0.7);
    hole(g.room.exit.x, g.room.exit.y, g.exitOpen ? 95 : 26, g.exitOpen ? 0.85 : 0.35);
    for (const r of g.rings) {
      const f = r.t / r.max;
      hole(r.x, r.y, r.radius * (0.6 + 0.6 * easeOut(f)), 0.8 * (1 - f));
    }
  }

  private drawGlows(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    const glow = (x: number, y: number, r: number, color: string, a: number) => {
      const gr = ctx.createRadialGradient(x, y, 0, x, y, r);
      gr.addColorStop(0, `rgba(${color},${a})`);
      gr.addColorStop(1, `rgba(${color},0)`);
      ctx.fillStyle = gr;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, Math.PI * 2);
      ctx.fill();
    };
    // player
    if (g.state !== 'fading' || g.stateT < 1) {
      const blink = g.invuln > 0 && Math.floor(t * 12) % 2 === 0 ? 0.4 : 1;
      const a = (g.dimmed ? 0.25 : 0.55) * blink * (g.state === 'fading' ? 1 - g.stateT : 1);
      glow(g.px, g.py, g.dimmed ? 14 : 30, '255,210,110', a);
    }
    for (const c of g.candles) if (c.lit) glow(c.x, c.y - 12, 22 + Math.sin(c.flick * 13) * 2, '255,170,80', 0.5);
    for (const sh of g.shards) if (!sh.taken) glow(sh.x, sh.y, 16 + Math.sin(t * 3) * 2, '140,230,255', 0.45);
    for (const f of g.flowers) if (f.awake > 0) glow(f.x, f.y, 24, GATE_COLORS[f.group], 0.4);
    if (g.exitOpen) glow(g.room.exit.x, g.room.exit.y, 40 + Math.sin(t * 2) * 5, '255,230,160', 0.4);
    // spider eyes: always faintly visible so they're readable in the dark
    for (const s of g.spiders) {
      ctx.fillStyle = 'rgba(255,40,40,0.85)';
      ctx.beginPath();
      ctx.arc(s.x - 3, s.y - 4, 1.4, 0, Math.PI * 2);
      ctx.arc(s.x + 3, s.y - 4, 1.4, 0, Math.PI * 2);
      ctx.fill();
      glow(s.x, s.y - 4, 8, '255,40,40', 0.25);
    }
  }

  // ------------------------------------------------------------------ entities
  private drawPlayer(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    if (g.state === 'fading' && g.stateT > 1) return;
    ctx.save();
    ctx.translate(g.px, g.py);
    ctx.rotate(g.facing + Math.PI / 2);
    const flap = Math.sin(t * 40) * 0.5 + 0.5;
    // wings
    ctx.fillStyle = 'rgba(210,230,255,0.55)';
    for (const side of [-1, 1]) {
      ctx.beginPath();
      ctx.ellipse(side * 6, -2, 7, 3 + flap * 2.5, side * (0.5 + flap * 0.4), 0, Math.PI * 2);
      ctx.fill();
    }
    // body & head
    ctx.fillStyle = '#2b2130';
    ctx.beginPath();
    ctx.ellipse(0, -3, 3.4, 5, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(0, -8.5, 2.6, 0, Math.PI * 2);
    ctx.fill();
    // antennae
    ctx.strokeStyle = '#2b2130';
    ctx.lineWidth = 0.8;
    ctx.beginPath();
    ctx.moveTo(-1, -10);
    ctx.quadraticCurveTo(-3, -14, -5, -14);
    ctx.moveTo(1, -10);
    ctx.quadraticCurveTo(3, -14, 5, -14);
    ctx.stroke();
    // glowing abdomen
    const pulse = 0.85 + Math.sin(t * 5) * 0.15;
    ctx.fillStyle = g.dimmed ? '#a8884a' : `rgba(255,${230 + 20 * pulse},${170 * pulse},1)`;
    ctx.beginPath();
    ctx.ellipse(0, 4, 4, 5.5, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  private drawMoths(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const m of g.moths) {
      ctx.save();
      ctx.translate(m.x, m.y);
      ctx.rotate(Math.atan2(m.vy, m.vx) + Math.PI / 2);
      const flap = Math.abs(Math.sin(t * (m.chasing ? 26 : 14) + m.phase));
      const stun = m.stun > 0;
      ctx.fillStyle = stun ? '#7c7468' : '#a89880';
      for (const side of [-1, 1]) {
        ctx.beginPath();
        ctx.ellipse(side * (5 + flap * 3), -1, 6 + flap * 2, 8, side * 0.35, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = stun ? '#5e574e' : '#7d6c56';
        ctx.beginPath();
        ctx.arc(side * (6 + flap * 3), -2, 2.2, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = stun ? '#7c7468' : '#a89880';
      }
      ctx.fillStyle = '#4a3f33';
      ctx.beginPath();
      ctx.ellipse(0, 0, 2.6, 7, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
      if (stun) {
        ctx.fillStyle = 'rgba(255,240,180,0.8)';
        for (let i = 0; i < 3; i++) {
          const a = t * 4 + (i * Math.PI * 2) / 3;
          ctx.beginPath();
          ctx.arc(m.x + Math.cos(a) * 12, m.y - 12 + Math.sin(a) * 4, 1.5, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    }
  }

  private drawSpiders(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const s of g.spiders) {
      // silk thread back to anchor
      ctx.strokeStyle = 'rgba(230,230,240,0.25)';
      ctx.lineWidth = 0.7;
      ctx.beginPath();
      ctx.moveTo(s.anchor.x, s.anchor.y);
      ctx.lineTo(s.x, s.y);
      ctx.stroke();
      ctx.save();
      ctx.translate(s.x, s.y);
      ctx.strokeStyle = '#120e14';
      ctx.lineWidth = 1.6;
      for (let i = 0; i < 4; i++) {
        for (const side of [-1, 1]) {
          const wig = Math.sin(t * 14 + i * 1.7 + (side > 0 ? 1 : 0)) * 2.5;
          const ay = -5 + i * 3.4;
          ctx.beginPath();
          ctx.moveTo(side * 3, ay);
          ctx.lineTo(side * 10, ay - 4 + wig);
          ctx.lineTo(side * 15, ay + 3 + wig);
          ctx.stroke();
        }
      }
      ctx.fillStyle = '#1b1420';
      ctx.beginPath();
      ctx.ellipse(0, 3, 6.5, 8, 0, 0, Math.PI * 2);
      ctx.fill();
      ctx.beginPath();
      ctx.arc(0, -5, 4.2, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillStyle = '#5a2030';
      ctx.fillRect(-1.5, 1, 3, 5);
      ctx.restore();
    }
  }

  private drawCandles(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const c of g.candles) {
      // saucer
      ctx.fillStyle = '#6a5a48';
      ctx.beginPath();
      ctx.ellipse(c.x, c.y + 6, 13, 6, 0, 0, Math.PI * 2);
      ctx.fill();
      // wax
      ctx.fillStyle = '#efe4c8';
      ctx.fillRect(c.x - 5, c.y - 10, 10, 16);
      ctx.fillStyle = '#d8caa8';
      ctx.fillRect(c.x + 2, c.y - 10, 3, 16);
      // wick
      ctx.fillStyle = '#222';
      ctx.fillRect(c.x - 0.5, c.y - 14, 1, 4);
      if (c.lit) {
        const f = Math.sin(c.flick * 17) * 1.2;
        ctx.fillStyle = '#ffb347';
        ctx.beginPath();
        ctx.ellipse(c.x + f * 0.3, c.y - 18, 3.4, 6 + f, 0, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#fff3c8';
        ctx.beginPath();
        ctx.ellipse(c.x + f * 0.3, c.y - 17, 1.6, 3, 0, 0, Math.PI * 2);
        ctx.fill();
      } else {
        // smoke wisp hint
        ctx.strokeStyle = `rgba(200,200,200,${0.15 + 0.1 * Math.sin(t * 2)})`;
        ctx.beginPath();
        ctx.moveTo(c.x, c.y - 14);
        ctx.quadraticCurveTo(c.x + 4, c.y - 20, c.x, c.y - 26);
        ctx.stroke();
      }
    }
  }

  private drawShards(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const s of g.shards) {
      if (s.taken) continue;
      const bob = Math.sin(t * 2.5 + s.x) * 2;
      ctx.save();
      ctx.translate(s.x, s.y + bob);
      ctx.rotate(Math.sin(t * 1.5) * 0.3);
      const sc = 0.75 + 0.25 * Math.abs(Math.cos(t * 1.8));
      ctx.scale(sc, 1);
      ctx.fillStyle = '#bff4ff';
      ctx.beginPath();
      ctx.moveTo(0, -11);
      ctx.lineTo(7, 0);
      ctx.lineTo(0, 11);
      ctx.lineTo(-7, 0);
      ctx.closePath();
      ctx.fill();
      ctx.fillStyle = '#6fd4f0';
      ctx.beginPath();
      ctx.moveTo(0, -11);
      ctx.lineTo(7, 0);
      ctx.lineTo(0, 11);
      ctx.closePath();
      ctx.fill();
      ctx.restore();
    }
  }

  private drawPetals(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const p of g.petals) {
      if (p.taken) continue;
      ctx.save();
      ctx.translate(p.x, p.y);
      ctx.rotate(t * 0.8);
      ctx.fillStyle = '#ff9cc8';
      for (let i = 0; i < 5; i++) {
        ctx.rotate((Math.PI * 2) / 5);
        ctx.beginPath();
        ctx.ellipse(0, -5, 2.6, 5, 0, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.fillStyle = '#ffe28a';
      ctx.beginPath();
      ctx.arc(0, 0, 2.2, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
    }
  }

  private drawFlowers(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const f of g.flowers) {
      const col = GATE_COLORS[f.group];
      const open = f.awake > 0 ? Math.min(1, (C.FLOWER_AWAKE - f.awake) * 4 + 0.2) : 0;
      // leaves
      ctx.fillStyle = '#2f6a3a';
      ctx.beginPath();
      ctx.ellipse(f.x - 7, f.y + 8, 6, 3, -0.5, 0, Math.PI * 2);
      ctx.ellipse(f.x + 7, f.y + 8, 6, 3, 0.5, 0, Math.PI * 2);
      ctx.fill();
      ctx.save();
      ctx.translate(f.x, f.y);
      const petals = 6;
      for (let i = 0; i < petals; i++) {
        ctx.rotate((Math.PI * 2) / petals);
        ctx.fillStyle = f.awake > 0 ? `rgba(${col},0.95)` : `rgba(${col},0.35)`;
        ctx.beginPath();
        ctx.ellipse(0, -4 - open * 5, 2.5 + open * 2, 4 + open * 3, 0, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.fillStyle = f.awake > 0 ? '#fff8d0' : '#556';
      ctx.beginPath();
      ctx.arc(0, 0, 3, 0, Math.PI * 2);
      ctx.fill();
      ctx.restore();
      // awake timer arc
      if (f.awake > 0) {
        ctx.strokeStyle = `rgba(${col},0.8)`;
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.arc(f.x, f.y, 17, -Math.PI / 2, -Math.PI / 2 + (Math.PI * 2 * f.awake) / C.FLOWER_AWAKE);
        ctx.stroke();
      } else {
        // idle "sleeping" shimmer, hinting it's interactive
        ctx.strokeStyle = `rgba(${col},${0.15 + 0.1 * Math.sin(t * 2 + f.x)})`;
        ctx.lineWidth = 1;
        ctx.beginPath();
        ctx.arc(f.x, f.y, 15, 0, Math.PI * 2);
        ctx.stroke();
      }
    }
  }

  private drawGates(ctx: CanvasRenderingContext2D, g: Game) {
    for (const gt of g.gates) {
      const x = gt.tx * TILE;
      const y = gt.ty * TILE;
      const col = GATE_COLORS[gt.group];
      const open = gt.open ? Math.min(1, gt.openT * 1.5) : 0;
      ctx.fillStyle = '#3a2a1c';
      ctx.fillRect(x, y + 2, 4, TILE - 4);
      ctx.fillRect(x + TILE - 4, y + 2, 4, TILE - 4);
      if (open >= 1) continue;
      ctx.globalAlpha = 1 - open;
      for (let i = 0; i < 4; i++) {
        const bx = x + 7 + i * 8.5;
        const h = (TILE - 4) * (1 - open);
        ctx.fillStyle = '#7a5a3a';
        ctx.fillRect(bx, y + 2, 4, h);
      }
      ctx.fillStyle = `rgba(${col},0.9)`;
      ctx.fillRect(x + 4, y + TILE / 2 - 2, TILE - 8, 4);
      ctx.globalAlpha = 1;
    }
  }

  private drawExit(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    const { x, y } = g.room.exit;
    // jar
    ctx.fillStyle = g.exitOpen ? 'rgba(255,230,170,0.35)' : 'rgba(180,200,220,0.18)';
    ctx.strokeStyle = g.exitOpen ? 'rgba(255,240,200,0.9)' : 'rgba(200,220,240,0.5)';
    ctx.lineWidth = 1.5;
    ctx.beginPath();
    ctx.roundRect(x - 11, y - 12, 22, 26, 6);
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = '#8a6a3a';
    ctx.fillRect(x - 9, y - 17, 18, 5);
    if (g.exitOpen) {
      for (let i = 0; i < 3; i++) {
        const a = t * 1.5 + i * 2.1;
        ctx.fillStyle = 'rgba(255,240,180,0.9)';
        ctx.beginPath();
        ctx.arc(x + Math.cos(a) * 6, y + 2 + Math.sin(a * 1.3) * 6, 1.6, 0, Math.PI * 2);
        ctx.fill();
      }
    }
  }

  private drawDrips(ctx: CanvasRenderingContext2D, g: Game, t: number) {
    for (const d of g.drips) {
      const ph = (t + d.offset) % C.DRIP_PERIOD;
      const warnStart = C.DRIP_PERIOD - C.DRIP_SPLASH - C.DRIP_WARN;
      if (ph > warnStart) {
        const f = Math.min(1, (ph - warnStart) / C.DRIP_WARN);
        // growing shadow = telegraph
        ctx.fillStyle = `rgba(0,0,20,${0.25 + f * 0.35})`;
        ctx.beginPath();
        ctx.ellipse(d.x, d.y, C.DRIP_R * f, C.DRIP_R * 0.6 * f, 0, 0, Math.PI * 2);
        ctx.fill();
        if (f < 1) {
          // falling drop
          ctx.fillStyle = 'rgba(160,200,255,0.9)';
          ctx.beginPath();
          ctx.ellipse(d.x, d.y - 60 * (1 - f), 2.5, 4, 0, 0, Math.PI * 2);
          ctx.fill();
        }
      }
    }
  }
}

function easeOut(f: number) {
  return 1 - (1 - f) * (1 - f);
}
