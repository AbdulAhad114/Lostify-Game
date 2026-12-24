/**
 * Procedural textures (canvas-generated at startup), so the game ships almost no image files.
 */
import * as THREE from 'three';

function canvas(size: number, draw: (g: CanvasRenderingContext2D, s: number) => void, w = size, h = size) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  draw(c.getContext('2d')!, size);
  return c;
}

function tex(c: HTMLCanvasElement, repeat = true, srgb = true) {
  const t = new THREE.CanvasTexture(c);
  if (repeat) t.wrapS = t.wrapT = THREE.RepeatWrapping;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  return t;
}

let seed = 7;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);

export function concreteTexture() {
  return tex(
    canvas(128, (g, s) => {
      g.fillStyle = '#6d6f72';
      g.fillRect(0, 0, s, s);
      for (let i = 0; i < 900; i++) {
        const v = 80 + Math.floor(rnd() * 60);
        g.fillStyle = `rgba(${v},${v},${v + 4},${0.25 + rnd() * 0.3})`;
        g.fillRect(rnd() * s, rnd() * s, 1 + rnd() * 2, 1 + rnd() * 2);
      }
      // wet dark patches
      for (let i = 0; i < 6; i++) {
        const gr = g.createRadialGradient(rnd() * s, rnd() * s, 0, rnd() * s, rnd() * s, 30 + rnd() * 30);
        gr.addColorStop(0, 'rgba(30,35,45,0.25)');
        gr.addColorStop(1, 'rgba(30,35,45,0)');
        g.fillStyle = gr;
        g.fillRect(0, 0, s, s);
      }
      g.strokeStyle = 'rgba(30,30,34,0.6)';
      g.lineWidth = 2;
      g.strokeRect(1, 1, s - 2, s - 2);
    }),
  );
}

export function brickTexture() {
  return tex(
    canvas(256, (g, s) => {
      g.fillStyle = '#3b2f2c';
      g.fillRect(0, 0, s, s);
      const bh = 16;
      const bw = 42;
      for (let row = 0; row < s / bh; row++) {
        const off = (row % 2) * (bw / 2);
        for (let x = -bw; x < s + bw; x += bw) {
          const v = rnd();
          g.fillStyle = `rgb(${92 + v * 40},${52 + v * 22},${44 + v * 16})`;
          g.fillRect(x + off + 1.5, row * bh + 1.5, bw - 3, bh - 3);
        }
      }
      // rain streaks / grime
      for (let i = 0; i < 40; i++) {
        g.fillStyle = `rgba(20,22,30,${0.08 + rnd() * 0.12})`;
        const x = rnd() * s;
        g.fillRect(x, 0, 2 + rnd() * 4, s);
      }
    }),
  );
}

export function metalTexture() {
  return tex(
    canvas(64, (g, s) => {
      const gr = g.createLinearGradient(0, 0, 0, s);
      gr.addColorStop(0, '#8b9399');
      gr.addColorStop(1, '#5d656c');
      g.fillStyle = gr;
      g.fillRect(0, 0, s, s);
      g.fillStyle = 'rgba(40,44,50,0.5)';
      g.fillRect(0, s - 4, s, 4);
      g.fillStyle = 'rgba(200,210,220,0.5)';
      for (const x of [8, s - 8]) {
        g.beginPath();
        g.arc(x, 8, 2, 0, Math.PI * 2);
        g.fill();
      }
      g.fillStyle = 'rgba(120,70,40,0.25)';
      for (let i = 0; i < 20; i++) g.fillRect(rnd() * s, rnd() * s, 2 + rnd() * 4, 2 + rnd() * 6);
    }),
  );
}

export function awningTexture() {
  return tex(
    canvas(64, (g, s) => {
      for (let i = 0; i < 8; i++) {
        g.fillStyle = i % 2 ? '#e9e0cc' : '#b8473c';
        g.fillRect((i * s) / 8, 0, s / 8, s);
      }
      g.fillStyle = 'rgba(0,0,0,0.15)';
      g.fillRect(0, s - 6, s, 6);
    }),
  );
}

export function foamTexture() {
  return tex(
    canvas(64, (g, s) => {
      g.fillStyle = 'rgba(0,0,0,0)';
      g.clearRect(0, 0, s, s);
      for (let i = 0; i < 26; i++) {
        g.fillStyle = `rgba(230,240,255,${0.25 + rnd() * 0.4})`;
        g.fillRect(rnd() * s, rnd() * s, 1.5, 6 + rnd() * 14);
      }
    }),
  );
}

/** tangent-space normal map from a sum-of-sines height field */
export function waterNormalTexture() {
  const s = 128;
  const hgt = new Float32Array(s * s);
  const waves = Array.from({ length: 7 }, () => ({
    kx: Math.round((rnd() - 0.5) * 10),
    ky: Math.round((rnd() - 0.5) * 10),
    a: 0.3 + rnd() * 0.7,
    p: rnd() * Math.PI * 2,
  }));
  for (let y = 0; y < s; y++)
    for (let x = 0; x < s; x++) {
      let v = 0;
      for (const w of waves) v += w.a * Math.sin(((w.kx * x + w.ky * y) / s) * Math.PI * 2 + w.p);
      hgt[y * s + x] = v;
    }
  const c = canvas(s, (g) => {
    const img = g.createImageData(s, s);
    for (let y = 0; y < s; y++)
      for (let x = 0; x < s; x++) {
        const dx = hgt[y * s + ((x + 1) % s)] - hgt[y * s + ((x - 1 + s) % s)];
        const dy = hgt[((y + 1) % s) * s + x] - hgt[((y - 1 + s) % s) * s + x];
        const nx = -dx * 0.5;
        const ny = -dy * 0.5;
        const l = Math.hypot(nx, ny, 1);
        const i = (y * s + x) * 4;
        img.data[i] = ((nx / l) * 0.5 + 0.5) * 255;
        img.data[i + 1] = ((ny / l) * 0.5 + 0.5) * 255;
        img.data[i + 2] = ((1 / l) * 0.5 + 0.5) * 255;
        img.data[i + 3] = 255;
      }
    g.putImageData(img, 0, 0);
  });
  return tex(c, true, false);
}

export function whirlTexture() {
  return tex(
    canvas(256, (g, s) => {
      g.clearRect(0, 0, s, s);
      g.translate(s / 2, s / 2);
      for (let arm = 0; arm < 5; arm++) {
        g.beginPath();
        for (let t = 0; t < 1; t += 0.01) {
          const a = arm * ((Math.PI * 2) / 5) + t * 7;
          const r = (1 - t) * s * 0.48;
          if (t === 0) g.moveTo(Math.cos(a) * r, Math.sin(a) * r);
          else g.lineTo(Math.cos(a) * r, Math.sin(a) * r);
        }
        g.strokeStyle = 'rgba(210,230,255,0.55)';
        g.lineWidth = 5;
        g.stroke();
      }
      const gr = g.createRadialGradient(0, 0, 0, 0, 0, s * 0.2);
      gr.addColorStop(0, 'rgba(0,0,10,0.95)');
      gr.addColorStop(1, 'rgba(0,0,10,0)');
      g.fillStyle = gr;
      g.beginPath();
      g.arc(0, 0, s * 0.2, 0, Math.PI * 2);
      g.fill();
    }),
    false,
  );
}

export function glowTexture() {
  return tex(
    canvas(64, (g, s) => {
      const gr = g.createRadialGradient(s / 2, s / 2, 0, s / 2, s / 2, s / 2);
      gr.addColorStop(0, 'rgba(255,255,255,1)');
      gr.addColorStop(0.25, 'rgba(255,255,255,0.5)');
      gr.addColorStop(1, 'rgba(255,255,255,0)');
      g.fillStyle = gr;
      g.fillRect(0, 0, s, s);
    }),
    false,
  );
}

export function grateTexture() {
  return tex(
    canvas(64, (g, s) => {
      g.fillStyle = '#ff9a3c';
      g.fillRect(0, 0, s, s);
      g.fillStyle = '#2a2420';
      for (let i = 0; i < 6; i++) g.fillRect(0, i * 11 + 2, s, 5);
      g.strokeStyle = '#2a2420';
      g.lineWidth = 6;
      g.strokeRect(0, 0, s, s);
    }),
    false,
  );
}

/** Mira's crayon drawing: lighthouse, beam, sea, "PAPA". Mapped across the boat's folds. */
export function drawingCanvas(): HTMLCanvasElement {
  return canvas(512, (g, s) => {
    // paper
    g.fillStyle = '#f4ecd8';
    g.fillRect(0, 0, s, s);
    for (let i = 0; i < 2000; i++) {
      g.fillStyle = `rgba(150,130,100,${rnd() * 0.06})`;
      g.fillRect(rnd() * s, rnd() * s, 2, 2);
    }
    // crayon stroke helper: jittery, multi-pass
    const crayon = (color: string, width: number, pts: [number, number][], passes = 3) => {
      g.strokeStyle = color;
      g.lineCap = 'round';
      g.lineJoin = 'round';
      for (let p = 0; p < passes; p++) {
        g.globalAlpha = 0.55;
        g.lineWidth = width * (0.7 + rnd() * 0.5);
        g.beginPath();
        pts.forEach(([x, y], i) => {
          const jx = x + (rnd() - 0.5) * width * 0.6;
          const jy = y + (rnd() - 0.5) * width * 0.6;
          if (i === 0) g.moveTo(jx, jy);
          else g.lineTo(jx, jy);
        });
        g.stroke();
      }
      g.globalAlpha = 1;
    };
    const scribbleFill = (color: string, x0: number, y0: number, x1: number, y1: number, step = 7) => {
      for (let y = y0; y < y1; y += step) crayon(color, step * 1.2, [[x0, y], [x1, y + (rnd() - 0.5) * 6]], 1);
    };
    // night sky
    scribbleFill('#2c3f7a', 0, 0, s, s * 0.55, 9);
    // moon + stars
    g.fillStyle = '#f7e38a';
    g.beginPath();
    g.arc(s * 0.82, s * 0.14, 28, 0, Math.PI * 2);
    g.fill();
    for (let i = 0; i < 14; i++) crayon('#fff1a8', 4, [[rnd() * s, rnd() * s * 0.45], [rnd() * s, rnd() * s * 0.45]].map(([x, y], j) => [x + j * 6, y] as [number, number]), 1);
    // sea
    scribbleFill('#2f7fd0', 0, s * 0.55, s, s, 8);
    for (let row = 0; row < 5; row++) {
      const y = s * 0.6 + row * 40;
      const pts: [number, number][] = [];
      for (let x = 0; x <= s; x += 32) pts.push([x, y + ((x / 32) % 2 ? -10 : 10)]);
      crayon('#8fd0ff', 5, pts, 2);
    }
    // lighthouse beam
    g.globalAlpha = 0.6;
    g.fillStyle = '#ffe14a';
    g.beginPath();
    g.moveTo(s * 0.3, s * 0.2);
    g.lineTo(s * 0.98, s * 0.05);
    g.lineTo(s * 0.98, s * 0.38);
    g.closePath();
    g.fill();
    g.globalAlpha = 1;
    // rock
    scribbleFill('#5b5048', s * 0.14, s * 0.6, s * 0.46, s * 0.7, 7);
    // lighthouse body, red & white bands
    for (let i = 0; i < 5; i++) {
      const y0 = s * 0.27 + i * s * 0.066;
      scribbleFill(i % 2 ? '#f6f2ea' : '#d8332e', s * 0.24 + i * 2, y0, s * 0.36 - i * 2, y0 + s * 0.066, 6);
    }
    scribbleFill('#ffe14a', s * 0.25, s * 0.2, s * 0.35, s * 0.27, 6);
    crayon('#222', 4, [[s * 0.22, s * 0.2], [s * 0.38, s * 0.2]]);
    crayon('#222', 4, [[s * 0.24, s * 0.17], [s * 0.3, s * 0.12], [s * 0.36, s * 0.17]]);
    // little boat
    crayon('#7a4a2a', 8, [[s * 0.58, s * 0.74], [s * 0.78, s * 0.74], [s * 0.74, s * 0.8], [s * 0.62, s * 0.8], [s * 0.58, s * 0.74]]);
    crayon('#7a4a2a', 4, [[s * 0.68, s * 0.74], [s * 0.68, s * 0.62]]);
    crayon('#ffffff', 5, [[s * 0.68, s * 0.63], [s * 0.76, s * 0.7], [s * 0.68, s * 0.7]]);
    // PAPA
    g.save();
    g.font = 'bold 86px "Comic Sans MS", "Chalkboard SE", cursive';
    g.textAlign = 'center';
    g.lineWidth = 6;
    g.strokeStyle = '#c0202a';
    g.globalAlpha = 0.85;
    g.strokeText('PAPA', s * 0.62, s * 0.95);
    g.restore();
  });
}
