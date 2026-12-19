/**
 * Three.js renderer for Paper Sea: builds merged world meshes from the chapter grid,
 * draws the boat/crane, water, rain, hazards and pickups, and runs the chase camera.
 */
import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { Sim } from './sim';
import * as TX from './textures';
import { PHYS as P, surfaceY, type ParsedChapter } from './world';

const CRAYON_COLORS = [0xd8332e, 0x2f7fd0, 0xffd23f, 0x3fae5a, 0xa35bd6, 0xff8a3d];

// ------------------------------------------------------------------ geometry helpers
function box(w: number, h: number, d: number, x: number, y: number, z: number): THREE.BufferGeometry {
  const g = new THREE.BoxGeometry(w, h, d);
  // scale UVs so textures tile at 1 repeat per world unit
  const uv = g.attributes.uv as THREE.BufferAttribute;
  const dims: [number, number][] = [
    [d, h],
    [d, h],
    [w, d],
    [w, d],
    [w, h],
    [w, h],
  ];
  for (let f = 0; f < 6; f++) {
    for (let v = 0; v < 4; v++) {
      const i = f * 4 + v;
      uv.setXY(i, uv.getX(i) * dims[f][0], uv.getY(i) * dims[f][1]);
    }
  }
  g.translate(x, y, z);
  return g;
}

function tri(pos: number[], uvs: number[]): THREE.BufferGeometry {
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uvs, 2));
  g.computeVertexNormals();
  return g;
}

/** Paper boat, length along +X. UVs project the drawing from the side. */
function boatGeometry(): THREE.BufferGeometry {
  const P3 = (x: number, y: number, z: number) => [x, y, z];
  const pos: number[] = [];
  const uv: number[] = [];
  const side = (x: number, y: number) => [(x + 0.25) / 0.5, y / 0.34];
  const quad = (a: number[], b: number[], c: number[], d: number[], uvf: (p: number[]) => number[]) => {
    for (const p of [a, b, c, a, c, d]) {
      pos.push(...p);
      uv.push(...uvf(p));
    }
  };
  const s = (p: number[]) => side(p[0], p[1]);
  // long sides
  quad(P3(-0.15, 0, 0.035), P3(0.15, 0, 0.035), P3(0.25, 0.12, 0.09), P3(-0.25, 0.12, 0.09), s);
  quad(P3(0.15, 0, -0.035), P3(-0.15, 0, -0.035), P3(-0.25, 0.12, -0.09), P3(0.25, 0.12, -0.09), s);
  // bottom
  quad(P3(-0.15, 0, -0.035), P3(0.15, 0, -0.035), P3(0.15, 0, 0.035), P3(-0.15, 0, 0.035), (p) => [(p[0] + 0.25) / 0.5, (p[2] + 0.1) / 0.2]);
  // end caps
  quad(P3(0.15, 0, 0.035), P3(0.15, 0, -0.035), P3(0.25, 0.12, -0.09), P3(0.25, 0.12, 0.09), (p) => [0.9 + p[2], p[1] / 0.34]);
  quad(P3(-0.15, 0, -0.035), P3(-0.15, 0, 0.035), P3(-0.25, 0.12, 0.09), P3(-0.25, 0.12, -0.09), (p) => [0.1 + p[2], p[1] / 0.34]);
  // central sail ("hat"): two layers
  for (const z of [0.012, -0.012]) {
    const a = P3(-0.15, 0.1, z);
    const b = P3(0.15, 0.1, z);
    const c = P3(0, 0.34, 0);
    for (const p of z > 0 ? [a, b, c] : [b, a, c]) {
      pos.push(...p);
      uv.push(...s(p));
    }
  }
  return tri(pos, uv);
}

/** Origami crane: body + neck + tail (wings are separate so they can flap). */
function craneBodyGeometry(): THREE.BufferGeometry {
  const pos: number[] = [];
  const uv: number[] = [];
  const t = (a: number[], b: number[], c: number[]) => {
    for (const p of [a, b, c]) {
      pos.push(...p);
      uv.push((p[0] + 0.3) / 0.6, (p[1] + 0.05) / 0.35);
    }
  };
  const F = [0.1, 0.04, 0];
  const B = [-0.1, 0.04, 0];
  const T = [0, 0.11, 0];
  const D = [0, -0.02, 0];
  const L = [0, 0.04, 0.04];
  const R = [0, 0.04, -0.04];
  for (const side of [L, R]) {
    t(F, T, side);
    t(T, B, side);
    t(B, D, side);
    t(D, F, side);
  }
  // neck + head
  t([0.06, 0.03, 0.012], [0.1, 0.06, -0.012], [0.27, 0.24, 0]);
  t([0.27, 0.24, 0], [0.32, 0.21, 0.005], [0.26, 0.2, -0.005]);
  // tail
  t([-0.06, 0.03, 0.012], [-0.1, 0.06, -0.012], [-0.28, 0.22, 0]);
  return tri(pos, uv);
}

function wingGeometry(sign: number): THREE.BufferGeometry {
  const pos = [-0.07, 0, 0, 0.08, 0, 0, -0.03, 0.03, 0.34 * sign];
  const uv = [0.2, 0.3, 0.6, 0.3, 0.4, 0.9];
  if (sign < 0) {
    // keep winding consistent for normals
    return tri([pos[3], pos[4], pos[5], pos[0], pos[1], pos[2], pos[6], pos[7], pos[8]], [uv[2], uv[3], uv[0], uv[1], uv[4], uv[5]]);
  }
  return tri(pos, uv);
}

// ------------------------------------------------------------------ the scene
interface GushView {
  pipe: THREE.Group;
  stream: THREE.Mesh;
  x: number;
  z: number;
  base: number;
}

export class GameScene {
  readonly renderer: THREE.WebGLRenderer;
  readonly scene = new THREE.Scene();
  readonly camera = new THREE.PerspectiveCamera(62, 1, 0.05, 80);

  // camera state
  camYaw = -Math.PI / 2;
  camPitch = 0.42;
  private camDist = 2.4;
  private camPos = new THREE.Vector3();
  private camLook = new THREE.Vector3();
  private pitchSmooth = 0.42;

  private sim: Sim | null = null;
  private world = new THREE.Group();
  private hemi: THREE.HemisphereLight;
  private key: THREE.DirectionalLight;
  private flash = 0;
  private nextLightning = 6;
  onThunder: ((delay: number) => void) | null = null;

  // hero
  private hero = new THREE.Group();
  private boat: THREE.Mesh;
  private crane = new THREE.Group();
  private wingL: THREE.Mesh;
  private wingR: THREE.Mesh;
  private heroMat: THREE.MeshLambertMaterial;
  private keyMat: THREE.MeshLambertMaterial;
  private heroShadow: THREE.Mesh;

  // dynamic pieces
  private waterMat: THREE.MeshPhongMaterial;
  private fallMat: THREE.MeshBasicMaterial;
  private whirls: THREE.Mesh[] = [];
  private gushes: GushView[] = [];
  private crayons: THREE.Group[] = [];
  private debris: THREE.Mesh[] = [];
  private keyPickup: THREE.Group | null = null;
  private goalGlow: THREE.Sprite | null = null;
  private wick: THREE.Sprite | null = null;
  private ventPuffs: { s: THREE.Sprite; x: number; z: number; base: number; t: number }[] = [];

  private rain: THREE.LineSegments;
  private rainPos: Float32Array;
  private readonly RAIN_N = 650;
  private foam: THREE.InstancedMesh;
  private foamData: { x: number; z: number; y: number; dx: number; dz: number; life: number }[] = [];
  private ripples: THREE.InstancedMesh;
  private rippleData: { x: number; y: number; z: number; t: number }[] = [];
  private splash: THREE.Points;
  private splashData: { x: number; y: number; z: number; vx: number; vy: number; vz: number; life: number }[] = [];
  private splashPos: Float32Array;
  private tmpM = new THREE.Matrix4();
  private tmpQ = new THREE.Quaternion();
  private tmpS = new THREE.Vector3();
  private tmpV = new THREE.Vector3();
  private tmpC = new THREE.Color();
  private glowTex = TX.glowTexture();

  constructor(canvas: HTMLCanvasElement) {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: dpr < 2, powerPreference: 'high-performance' });
    this.renderer.setPixelRatio(dpr);
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.15;

    const sky = new THREE.Color(0x1f2b3a);
    this.scene.background = sky;
    this.scene.fog = new THREE.FogExp2(sky, 0.075);

    this.hemi = new THREE.HemisphereLight(0x9bb2d0, 0x2a2622, 1.25);
    this.scene.add(this.hemi);
    this.key = new THREE.DirectionalLight(0xcfdcff, 1.1);
    this.key.castShadow = true;
    this.key.shadow.mapSize.set(1024, 1024);
    const sc = this.key.shadow.camera;
    sc.left = sc.bottom = -3;
    sc.right = sc.top = 3;
    sc.near = 0.5;
    sc.far = 20;
    this.key.shadow.bias = -0.0015;
    this.scene.add(this.key, this.key.target);
    this.scene.add(this.world);

    // hero
    const drawing = new THREE.CanvasTexture(TX.drawingCanvas());
    drawing.colorSpace = THREE.SRGBColorSpace;
    // slightly self-lit so the hero is always the brightest, most readable thing on screen
    this.heroMat = new THREE.MeshLambertMaterial({
      map: drawing,
      emissive: 0xffffff,
      emissiveMap: drawing,
      emissiveIntensity: 0.32,
      side: THREE.DoubleSide,
      transparent: true,
    });
    this.boat = new THREE.Mesh(boatGeometry(), this.heroMat);
    this.boat.castShadow = true;
    const craneBody = new THREE.Mesh(craneBodyGeometry(), this.heroMat);
    this.wingL = new THREE.Mesh(wingGeometry(1), this.heroMat);
    this.wingR = new THREE.Mesh(wingGeometry(-1), this.heroMat);
    for (const m of [craneBody, this.wingL, this.wingR]) m.castShadow = true;
    this.wingL.position.y = this.wingR.position.y = 0.06;
    this.crane.add(craneBody, this.wingL, this.wingR);
    this.crane.scale.setScalar(1.25);
    this.hero.add(this.boat, this.crane);
    this.scene.add(this.hero);
    // blob shadow shown under the crane while gliding (helps judge height)
    this.heroShadow = new THREE.Mesh(
      new THREE.CircleGeometry(0.16, 16),
      new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity: 0.35, depthWrite: false }),
    );
    this.heroShadow.rotation.x = -Math.PI / 2;
    this.scene.add(this.heroShadow);
    this.keyMat = new THREE.MeshLambertMaterial({ color: 0xffd76a, emissive: 0x8a6a10, side: THREE.DoubleSide });

    // water material: animated normal map + specular sheen
    const nrm = TX.waterNormalTexture();
    this.waterMat = new THREE.MeshPhongMaterial({
      color: 0x2c4a60,
      specular: 0x3d566b,
      shininess: 30,
      normalMap: nrm,
      normalScale: new THREE.Vector2(0.45, 0.45),
      transparent: true,
      opacity: 0.9,
    });
    const foamTex = TX.foamTexture();
    this.fallMat = new THREE.MeshBasicMaterial({ map: foamTex, transparent: true, opacity: 0.75, side: THREE.DoubleSide, depthWrite: false });

    // rain
    this.rainPos = new Float32Array(this.RAIN_N * 6);
    const rg = new THREE.BufferGeometry();
    rg.setAttribute('position', new THREE.BufferAttribute(this.rainPos, 3));
    this.rain = new THREE.LineSegments(rg, new THREE.LineBasicMaterial({ color: 0xa9bed6, transparent: true, opacity: 0.38 }));
    this.rain.frustumCulled = false;
    this.scene.add(this.rain);
    for (let i = 0; i < this.RAIN_N; i++) this.resetDrop(i, true);

    // foam streaks along currents
    const fg = new THREE.PlaneGeometry(0.22, 0.03);
    fg.rotateX(-Math.PI / 2);
    this.foam = new THREE.InstancedMesh(
      fg,
      new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.55, blending: THREE.AdditiveBlending, depthWrite: false }),
      160,
    );
    this.foam.frustumCulled = false;
    this.scene.add(this.foam);

    // rain ripples
    const rgeo = new THREE.RingGeometry(0.8, 1, 20);
    rgeo.rotateX(-Math.PI / 2);
    this.ripples = new THREE.InstancedMesh(
      rgeo,
      new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.35, blending: THREE.AdditiveBlending, depthWrite: false }),
      40,
    );
    this.ripples.frustumCulled = false;
    this.scene.add(this.ripples);

    // splash particles
    this.splashPos = new Float32Array(300 * 3);
    const sg = new THREE.BufferGeometry();
    sg.setAttribute('position', new THREE.BufferAttribute(this.splashPos, 3));
    this.splash = new THREE.Points(
      sg,
      new THREE.PointsMaterial({ color: 0xcfe6ff, size: 0.05, map: this.glowTex, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false }),
    );
    this.splash.frustumCulled = false;
    this.scene.add(this.splash);
  }

  resize(w: number, h: number) {
    this.renderer.setSize(w, h, false);
    this.camera.aspect = w / h;
    // wider view in portrait so the world doesn't feel cramped
    this.camera.fov = w < h ? 74 : 60;
    this.camera.updateProjectionMatrix();
  }

  // ------------------------------------------------------------------ build
  setSim(sim: Sim) {
    this.sim = sim;
    this.clearWorld();
    this.buildWorld(sim.ch);
    this.camYaw = -Math.PI / 2;
    this.snapCamera();
  }

  private clearWorld() {
    this.world.traverse((o) => {
      const m = o as THREE.Mesh;
      if (m.geometry) m.geometry.dispose();
    });
    this.world.clear();
    this.whirls = [];
    this.gushes = [];
    this.crayons = [];
    this.debris = [];
    this.keyPickup = null;
    this.goalGlow = null;
    this.wick = null;
    this.ventPuffs = [];
    this.foamData = [];
    this.rippleData = [];
    this.splashData = [];
  }

  private buildWorld(ch: ParsedChapter) {
    const walls: THREE.BufferGeometry[] = [];
    const land: THREE.BufferGeometry[] = [];
    const channel: THREE.BufferGeometry[] = [];
    const water: THREE.BufferGeometry[] = [];
    const falls: THREE.BufferGeometry[] = [];
    const T = (x: number, z: number) => (x < 0 || z < 0 || x >= ch.w || z >= ch.h ? null : ch.tiles[z * ch.w + x]);

    for (let z = 0; z < ch.h; z++) {
      for (let x = 0; x < ch.w; x++) {
        const t = ch.tiles[z * ch.w + x];
        const s = surfaceY(t);
        if (t.kind === 'wall') {
          // only build walls that touch the playable area (saves triangles)
          let near = false;
          for (let dz = -1; dz <= 1; dz++) for (let dx = -1; dx <= 1; dx++) if (T(x + dx, z + dz) && T(x + dx, z + dz)!.kind !== 'wall') near = true;
          if (near) walls.push(box(1, P.WALL_H + 0.5, 1, x + 0.5, (P.WALL_H - 0.5) / 2, z + 0.5));
        } else if (t.kind === 'land') {
          land.push(box(1, s + 0.5, 1, x + 0.5, (s - 0.5) / 2, z + 0.5));
        } else {
          const bottom = s - 0.12;
          channel.push(box(1, bottom + 0.5, 1, x + 0.5, (bottom - 0.5) / 2, z + 0.5));
          const pg = new THREE.PlaneGeometry(1, 1);
          pg.rotateX(-Math.PI / 2);
          pg.translate(x + 0.5, s - 0.01, z + 0.5);
          const uv = pg.attributes.uv as THREE.BufferAttribute;
          const p = pg.attributes.position as THREE.BufferAttribute;
          for (let i = 0; i < uv.count; i++) uv.setXY(i, p.getX(i) * 0.6, p.getZ(i) * 0.6);
          water.push(pg);
          // waterfalls into lower neighbours
          for (const [dx, dz] of [
            [1, 0],
            [-1, 0],
            [0, 1],
            [0, -1],
          ]) {
            const n = T(x + dx, z + dz);
            if (!n || n.kind !== 'water') continue;
            const ns = surfaceY(n);
            if (ns >= s - 0.01) continue;
            const hgt = s - ns;
            const fp = new THREE.PlaneGeometry(1, hgt);
            if (dx !== 0) fp.rotateY(Math.PI / 2);
            fp.translate(x + 0.5 + dx * 0.5, ns + hgt / 2, z + 0.5 + dz * 0.5);
            falls.push(fp);
          }
        }
      }
    }

    const mk = (geos: THREE.BufferGeometry[], mat: THREE.Material, receive = true) => {
      if (!geos.length) return null;
      const g = mergeGeometries(geos);
      geos.forEach((x) => x.dispose());
      const m = new THREE.Mesh(g, mat);
      m.receiveShadow = receive;
      this.world.add(m);
      return m;
    };
    mk(walls, new THREE.MeshLambertMaterial({ map: TX.brickTexture() }));
    mk(land, new THREE.MeshLambertMaterial({ map: TX.concreteTexture() }));
    mk(channel, new THREE.MeshLambertMaterial({ map: TX.metalTexture() }));
    mk(water, this.waterMat);
    mk(falls, this.fallMat, false);

    // awnings with warm shop lights
    const awnMat = new THREE.MeshLambertMaterial({ map: TX.awningTexture(), side: THREE.DoubleSide });
    const poleMat = new THREE.MeshLambertMaterial({ color: 0x3a3a40 });
    for (const a of ch.awnings) {
      const s = surfaceY(T(Math.floor(a.x), Math.floor(a.z))!);
      const g = new THREE.Group();
      const canopy = new THREE.Mesh(new THREE.BoxGeometry(1.15, 0.03, 0.95), awnMat);
      canopy.position.set(0, 1.05, 0);
      canopy.rotation.x = 0.18;
      canopy.castShadow = true;
      g.add(canopy);
      for (const px of [-0.52, 0.52]) {
        const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.015, 1.2, 6), poleMat);
        pole.position.set(px, 0.5, 0.42);
        g.add(pole);
      }
      const light = new THREE.PointLight(0xffb062, 2.4, 3.2, 1.4);
      light.position.set(0, 0.85, 0);
      g.add(light);
      const glow = this.sprite(0xffb062, 0.9, 0.5);
      glow.position.set(0, 0.95, 0);
      g.add(glow);
      g.position.set(a.x, s, a.z);
      this.world.add(g);
    }

    // downpipes + gush streams
    const pipeMat = new THREE.MeshLambertMaterial({ color: 0x55606a });
    const streamMat = new THREE.MeshBasicMaterial({ color: 0xcfe2f5, transparent: true, opacity: 0.6, depthWrite: false });
    for (const gp of ch.gushes) {
      const base = surfaceY(T(Math.floor(gp.x), Math.floor(gp.z))!);
      const pipe = new THREE.Group();
      const top = P.WALL_H + 0.3;
      const mouth = base + 1.6;
      const vertical = new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.09, top - mouth, 10), pipeMat);
      vertical.position.y = (top + mouth) / 2;
      vertical.castShadow = true;
      const lip = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.1, 0.12, 10), pipeMat);
      lip.position.y = mouth;
      pipe.add(vertical, lip);
      pipe.position.set(gp.x, 0, gp.z);
      this.world.add(pipe);
      const stream = new THREE.Mesh(new THREE.CylinderGeometry(0.1, 0.16, 1, 10, 1, true), streamMat);
      stream.position.set(gp.x, base + 0.8, gp.z);
      stream.scale.set(1, 1.6, 1);
      this.world.add(stream);
      this.gushes.push({ pipe, stream, x: gp.x, z: gp.z, base });
    }

    // whirlpools
    const wtex = TX.whirlTexture();
    for (const wp of ch.whirls) {
      const s = surfaceY(T(Math.floor(wp.x), Math.floor(wp.z))!);
      const m = new THREE.Mesh(
        new THREE.CircleGeometry(P.WHIRL_R, 40),
        new THREE.MeshBasicMaterial({ map: wtex, transparent: true, depthWrite: false }),
      );
      m.rotation.x = -Math.PI / 2;
      m.position.set(wp.x, s + 0.005, wp.z);
      this.world.add(m);
      this.whirls.push(m);
    }

    // warm vents
    const grate = new THREE.MeshBasicMaterial({ map: TX.grateTexture() });
    for (const v of ch.vents) {
      const s = surfaceY(T(Math.floor(v.x), Math.floor(v.z))!);
      const m = new THREE.Mesh(new THREE.BoxGeometry(0.8, 0.04, 0.8), grate);
      m.position.set(v.x, s + 0.01, v.z);
      this.world.add(m);
      const glow = this.sprite(0xff8a3c, 1.4, 0.55);
      glow.position.set(v.x, s + 0.2, v.z);
      this.world.add(glow);
      for (let i = 0; i < 6; i++) {
        const puff = this.sprite(0xffc89a, 0.35, 0.25);
        this.world.add(puff);
        this.ventPuffs.push({ s: puff, x: v.x, z: v.z, base: s, t: i / 6 });
      }
    }

    // crayons
    ch.crayons.forEach((c, i) => {
      const s = surfaceY(T(Math.floor(c.x), Math.floor(c.z))!);
      const g = new THREE.Group();
      const col = CRAYON_COLORS[i % CRAYON_COLORS.length];
      const mat = new THREE.MeshLambertMaterial({ color: col, emissive: col, emissiveIntensity: 0.35 });
      const body = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.035, 0.2, 8), mat);
      const tip = new THREE.Mesh(new THREE.ConeGeometry(0.035, 0.07, 8), mat);
      tip.position.y = 0.135;
      const wrap = new THREE.Mesh(new THREE.CylinderGeometry(0.037, 0.037, 0.08, 8), new THREE.MeshLambertMaterial({ color: 0xf2ead8 }));
      g.add(body, tip, wrap);
      g.rotation.z = 0.5;
      const glow = this.sprite(col, 0.55, 0.6);
      const holder = new THREE.Group();
      holder.add(g, glow);
      holder.position.set(c.x, s + 0.25, c.z);
      this.world.add(holder);
      this.crayons.push(holder);
    });

    // crane fold pickup
    if (ch.key) {
      const s = surfaceY(T(Math.floor(ch.key.x), Math.floor(ch.key.z))!);
      const g = new THREE.Group();
      const body = new THREE.Mesh(craneBodyGeometry(), this.keyMat);
      const wl = new THREE.Mesh(wingGeometry(1), this.keyMat);
      const wr = new THREE.Mesh(wingGeometry(-1), this.keyMat);
      wl.position.y = wr.position.y = 0.06;
      wl.rotation.x = -0.3;
      wr.rotation.x = 0.3;
      g.add(body, wl, wr);
      g.scale.setScalar(1.3);
      const glow = this.sprite(0xffd76a, 1.1, 0.7);
      const holder = new THREE.Group();
      holder.add(g, glow);
      holder.position.set(ch.key.x, s + 0.35, ch.key.z);
      this.world.add(holder);
      this.keyPickup = holder;
    }

    // goal: storm drain mouth in the north wall, with a firefly
    {
      const s = surfaceY(T(Math.floor(ch.goal.x), Math.floor(ch.goal.z))!);
      const mouth = new THREE.Mesh(
        new THREE.CircleGeometry(0.5, 24, 0, Math.PI),
        new THREE.MeshBasicMaterial({ color: 0x020205 }),
      );
      mouth.position.set(ch.goal.x, s - 0.02, Math.floor(ch.goal.z) - 0.005 + 0.01);
      this.world.add(mouth);
      this.goalGlow = this.sprite(0x8fe7ff, 1.6, 0.35);
      this.goalGlow.position.set(ch.goal.x, s + 0.2, ch.goal.z - 0.2);
      this.world.add(this.goalGlow);
      this.wick = this.sprite(0xffe680, 0.25, 1);
      this.world.add(this.wick);
    }

    // floating bottle caps
    const capMat = new THREE.MeshLambertMaterial({ color: 0xc8312b });
    for (let i = 0; i < ch.debris.length; i++) {
      const m = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.2, 0.07, 14), capMat);
      m.castShadow = true;
      this.world.add(m);
      this.debris.push(m);
    }
  }

  private sprite(color: number, size: number, opacity: number): THREE.Sprite {
    const s = new THREE.Sprite(
      new THREE.SpriteMaterial({ map: this.glowTex, color, transparent: true, opacity, blending: THREE.AdditiveBlending, depthWrite: false }),
    );
    s.scale.setScalar(size);
    return s;
  }

  // ------------------------------------------------------------------ camera
  /** forward (on the ground plane) the camera is looking along */
  camForward(): [number, number] {
    return [Math.cos(this.camYaw), Math.sin(this.camYaw)];
  }

  /** convert screen-space stick (x right, y down) to a world move vector */
  stickToWorld(sx: number, sy: number): [number, number] {
    const [fx, fz] = this.camForward();
    const rx = -fz;
    const rz = fx;
    return [rx * sx + fx * -sy, rz * sx + fz * -sy];
  }

  rotateCamera(dyaw: number, dpitch: number) {
    this.camYaw += dyaw;
    this.camPitch = Math.max(0.12, Math.min(1.15, this.camPitch + dpitch));
  }

  snapCamera() {
    if (!this.sim) return;
    this.updateCamera(0, true, 999);
  }

  private updateCamera(dt: number, snap: boolean, sinceLook: number) {
    const s = this.sim!;
    // auto-follow behind the hero's heading when the player isn't steering the camera
    const sp = Math.hypot(s.vx, s.vz);
    if (sinceLook > 1.5 && sp > 0.4 && s.mode !== 'dissolve') {
      const [fx, fz] = this.camForward();
      const dot = (s.vx * fx + s.vz * fz) / sp;
      if (dot > -0.35) {
        let d = s.heading - this.camYaw;
        while (d > Math.PI) d -= Math.PI * 2;
        while (d < -Math.PI) d += Math.PI * 2;
        this.camYaw += d * Math.min(1, dt * 1.3 * (dot + 0.4));
      }
    }
    const target = new THREE.Vector3(s.x, s.y + 0.18, s.z);
    const [fx, fz] = this.camForward();
    // if a wall blocks the view, first tilt the camera up (more top-down), then pull it in
    const clearance = (pitch: number) => {
      const horiz = Math.cos(pitch);
      const vert = Math.sin(pitch);
      for (let t = 0.3; t < this.camDist; t += 0.08) {
        const tile = this.sim!.tile(target.x - fx * horiz * t, target.z - fz * horiz * t);
        if (!tile || surfaceY(tile) > target.y + vert * t - 0.12) return Math.max(0.55, t - 0.2);
      }
      return this.camDist;
    };
    let pitch = this.camPitch;
    let dist = clearance(pitch);
    while (dist < 1.7 && pitch < 1.2) {
      pitch += 0.08;
      dist = clearance(pitch);
    }
    this.pitchSmooth += (pitch - this.pitchSmooth) * (snap ? 1 : Math.min(1, dt * 4));
    const horiz = Math.cos(this.pitchSmooth);
    const vert = Math.sin(this.pitchSmooth);
    const want = new THREE.Vector3(target.x - fx * horiz * dist, target.y + vert * dist, target.z - fz * horiz * dist);
    const floor = s.surfaceAt(want.x, want.z) + 0.15;
    if (want.y < floor) want.y = floor;
    if (snap) {
      this.camPos.copy(want);
      this.camLook.copy(target);
    } else {
      this.camPos.lerp(want, Math.min(1, dt * 7));
      this.camLook.lerp(target, Math.min(1, dt * 10));
    }
    this.camera.position.copy(this.camPos);
    this.camera.lookAt(this.camLook);
  }

  // ------------------------------------------------------------------ frame
  render(dt: number, sinceLook: number, opts: { intro?: boolean } = {}) {
    const s = this.sim;
    if (!s) return;
    const t = s.time;

    // hero
    const wet = 1 - s.integrity / P.INTEGRITY_MAX;
    this.heroMat.color.setRGB(1 - wet * 0.45, 1 - wet * 0.4, 1 - wet * 0.3);
    const isCrane = s.form === 'crane';
    this.boat.visible = !isCrane;
    this.crane.visible = isCrane;
    let bob = 0;
    if (s.mode === 'float') bob = Math.sin(t * 3.1) * 0.012;
    this.hero.position.set(s.x, s.y + bob, s.z);
    this.hero.rotation.set(0, -s.heading, 0);
    if (!isCrane) {
      this.boat.rotation.x = Math.sin(t * 2.3) * 0.06 * (s.mode === 'float' ? 1 : 0);
      this.boat.rotation.z = Math.sin(t * 1.7) * 0.05;
      this.boat.scale.set(1, 0.7 + 0.3 * (1 - wet), 1); // sags as it soaks
    } else {
      const flap = Math.sin(t * (s.overVent ? 7 : 3)) * (s.overVent ? 0.5 : 0.18);
      this.wingL.rotation.x = -0.15 - flap;
      this.wingR.rotation.x = 0.15 + flap;
      this.crane.rotation.z = -0.08;
    }
    if (s.mode === 'dissolve') {
      const k = Math.max(0, 1 - s.modeT / 1.2);
      this.hero.scale.set(1, k, 1);
      this.hero.position.y -= (1 - k) * 0.1;
      this.heroMat.opacity = k;
    } else {
      this.hero.scale.set(1, 1, 1);
      this.heroMat.opacity = 1;
    }
    // ground shadow under the crane
    this.heroShadow.visible = isCrane || s.mode === 'fall';
    if (this.heroShadow.visible) {
      const gy = s.surfaceAt(s.x, s.z);
      this.heroShadow.position.set(s.x, gy + 0.01, s.z);
      const h = Math.max(0, s.y - gy);
      (this.heroShadow.material as THREE.MeshBasicMaterial).opacity = Math.max(0.1, 0.4 - h * 0.08);
    }

    // light follows hero (shadow area stays small)
    this.key.position.set(s.x - 2, s.y + 6, s.z + 1.5);
    this.key.target.position.set(s.x, s.y, s.z);

    // water animation
    const nm = this.waterMat.normalMap!;
    nm.offset.set(t * 0.03, t * -0.05);
    if (this.fallMat.map) this.fallMat.map.offset.y = t * 1.6;

    // gushes
    this.gushes.forEach((g, i) => {
      const active = s.gushActive(i);
      const warn = s.gushWarning(i);
      g.stream.visible = active || warn;
      const r = active ? 1 : 0.3;
      g.stream.scale.set(r, 1.6, r);
      if (active && Math.random() < dt * 30) this.spawnSplash(g.x, g.base + 0.02, g.z, 2, 1.5);
    });
    for (const w of this.whirls) w.rotation.z += dt * 1.8;
    this.crayons.forEach((c, i) => {
      c.visible = !s.crayonTaken[i];
      c.children[0].rotation.y = t * 1.5 + i;
      c.position.y += Math.sin(t * 2 + i) * 0.002;
    });
    if (this.keyPickup) {
      this.keyPickup.visible = !s.keyTaken;
      this.keyPickup.children[0].rotation.y = t * 1.2;
    }
    if (this.wick && this.goalGlow) {
      const g = s.ch.goal;
      this.wick.position.set(g.x + Math.sin(t * 1.3) * 0.35, this.goalGlow.position.y + 0.25 + Math.sin(t * 2.1) * 0.12, g.z - 0.1 + Math.cos(t * 1.7) * 0.2);
      this.wick.material.opacity = 0.7 + 0.3 * Math.sin(t * 9);
    }
    for (const p of this.ventPuffs) {
      p.t = (p.t + dt * 0.45) % 1;
      p.s.position.set(p.x + Math.sin(p.t * 9 + p.x) * 0.15, p.base + 0.2 + p.t * 2.6, p.z + Math.cos(p.t * 7) * 0.15);
      p.s.material.opacity = 0.22 * Math.sin(p.t * Math.PI);
    }
    s.debris.forEach((d, i) => {
      const m = this.debris[i];
      m.position.set(d.x, s.surfaceAt(d.x, d.z) + 0.02 + Math.sin(t * 2 + i) * 0.01, d.z);
      m.rotation.y = d.spin;
    });

    this.updateRain(dt, s);
    this.updateFoam(dt, s);
    this.updateRipples(dt, s);
    this.updateSplash(dt);
    this.updateLightning(dt, opts.intro ?? false);

    if (opts.intro) {
      // slow orbit around the start during the prologue captions
      this.camYaw += dt * 0.12;
      this.updateCamera(dt, false, 0);
    } else this.updateCamera(dt, false, sinceLook);
    this.renderer.render(this.scene, this.camera);
  }

  // ------------------------------------------------------------------ effects
  splashAt(size: number) {
    const s = this.sim!;
    this.spawnSplash(s.x, s.y + 0.02, s.z, Math.round(12 + size * 14), 1.5 + size);
  }

  private spawnSplash(x: number, y: number, z: number, n: number, speed: number) {
    for (let i = 0; i < n && this.splashData.length < 300; i++) {
      const a = Math.random() * Math.PI * 2;
      const v = Math.random() * speed * 0.6;
      this.splashData.push({ x, y, z, vx: Math.cos(a) * v, vy: 0.8 + Math.random() * speed, vz: Math.sin(a) * v, life: 0.5 + Math.random() * 0.4 });
    }
  }

  private updateSplash(dt: number) {
    for (const p of this.splashData) {
      p.vy -= 9 * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.z += p.vz * dt;
      p.life -= dt;
    }
    this.splashData = this.splashData.filter((p) => p.life > 0);
    const n = this.splashData.length;
    for (let i = 0; i < 300; i++) {
      const p = this.splashData[i];
      this.splashPos[i * 3] = p ? p.x : 0;
      this.splashPos[i * 3 + 1] = p ? p.y : -99;
      this.splashPos[i * 3 + 2] = p ? p.z : 0;
    }
    this.splash.geometry.attributes.position.needsUpdate = true;
    this.splash.geometry.setDrawRange(0, Math.max(1, n));
  }

  private resetDrop(i: number, anywhere: boolean) {
    const c = this.camera.position;
    const x = c.x + (Math.random() - 0.5) * 9;
    const z = c.z + (Math.random() - 0.5) * 9;
    const y = anywhere ? c.y - 2 + Math.random() * 7 : c.y + 4 + Math.random() * 2;
    const o = i * 6;
    this.rainPos[o] = x;
    this.rainPos[o + 1] = y;
    this.rainPos[o + 2] = z;
    this.rainPos[o + 3] = x + 0.03;
    this.rainPos[o + 4] = y - 0.28;
    this.rainPos[o + 5] = z + 0.01;
  }

  private updateRain(dt: number, s: Sim) {
    const fall = 11 * dt;
    const c = this.camera.position;
    for (let i = 0; i < this.RAIN_N; i++) {
      const o = i * 6;
      this.rainPos[o + 1] -= fall;
      this.rainPos[o + 4] -= fall;
      this.rainPos[o] += 0.6 * dt;
      this.rainPos[o + 3] += 0.6 * dt;
      const x = this.rainPos[o];
      const z = this.rainPos[o + 2];
      if (this.rainPos[o + 4] < s.surfaceAt(x, z) || this.rainPos[o + 1] < c.y - 3 || Math.abs(x - c.x) > 5 || Math.abs(z - c.z) > 5) this.resetDrop(i, false);
    }
    this.rain.geometry.attributes.position.needsUpdate = true;
  }

  private updateFoam(dt: number, s: Sim) {
    const ch = s.ch;
    // spawn near the hero on current tiles
    for (let k = 0; k < 6 && this.foamData.length < 160; k++) {
      const x = s.x + (Math.random() - 0.5) * 10;
      const z = s.z + (Math.random() - 0.5) * 10;
      const t = s.tile(x, z);
      if (!t || t.kind !== 'water' || (t.cx === 0 && t.cz === 0)) continue;
      this.foamData.push({ x, z, y: surfaceY(t) + 0.005, dx: t.cx, dz: t.cz, life: 1 + Math.random() * 1.2 });
    }
    for (const f of this.foamData) {
      f.x += f.dx * P.CURRENT * dt;
      f.z += f.dz * P.CURRENT * dt;
      f.life -= dt;
      const t = s.tile(f.x, f.z);
      if (!t || t.kind !== 'water' || Math.abs(surfaceY(t) + 0.005 - f.y) > 0.01) f.life = 0;
    }
    this.foamData = this.foamData.filter((f) => f.life > 0);
    for (let i = 0; i < 160; i++) {
      const f = this.foamData[i];
      if (!f) {
        this.tmpS.set(0, 0, 0);
        this.tmpM.compose(this.tmpV.set(0, -99, 0), this.tmpQ.identity(), this.tmpS);
      } else {
        this.tmpQ.setFromAxisAngle(this.tmpV.set(0, 1, 0), -Math.atan2(f.dz, f.dx));
        this.tmpS.setScalar(Math.min(1, f.life * 2));
        this.tmpM.compose(this.tmpV.set(f.x, f.y, f.z), this.tmpQ, this.tmpS);
      }
      this.foam.setMatrixAt(i, this.tmpM);
    }
    this.foam.instanceMatrix.needsUpdate = true;
    void ch;
  }

  private updateRipples(dt: number, s: Sim) {
    for (let k = 0; k < 3; k++) {
      if (this.rippleData.length >= 40 || Math.random() > dt * 60) continue;
      const x = s.x + (Math.random() - 0.5) * 5;
      const z = s.z + (Math.random() - 0.5) * 5;
      const t = s.tile(x, z);
      if (!t || t.kind !== 'water' || t.awning) continue;
      this.rippleData.push({ x, y: surfaceY(t) + 0.006, z, t: 0 });
    }
    for (const r of this.rippleData) r.t += dt;
    this.rippleData = this.rippleData.filter((r) => r.t < 0.6);
    for (let i = 0; i < 40; i++) {
      const r = this.rippleData[i];
      if (!r) {
        this.tmpM.compose(this.tmpV.set(0, -99, 0), this.tmpQ.identity(), this.tmpS.set(0, 0, 0));
        this.ripples.setMatrixAt(i, this.tmpM);
        continue;
      }
      const sc = 0.02 + r.t * 0.16;
      this.tmpM.compose(this.tmpV.set(r.x, r.y, r.z), this.tmpQ.identity(), this.tmpS.set(sc, 1, sc));
      this.ripples.setMatrixAt(i, this.tmpM);
      this.ripples.setColorAt(i, this.tmpC.setScalar(1 - r.t / 0.6));
    }
    this.ripples.instanceMatrix.needsUpdate = true;
    if (this.ripples.instanceColor) this.ripples.instanceColor.needsUpdate = true;
  }

  private updateLightning(dt: number, intro: boolean) {
    this.nextLightning -= dt;
    if (this.nextLightning <= 0) {
      this.flash = 1;
      this.nextLightning = (intro ? 4 : 9) + Math.random() * 12;
      this.onThunder?.(0.4 + Math.random() * 1.2);
    }
    this.flash = Math.max(0, this.flash - dt * 3.5);
    const flicker = this.flash > 0.5 ? 1 : this.flash > 0.2 ? 0.3 : this.flash;
    this.hemi.intensity = 1.25 + flicker * 3;
  }
}
