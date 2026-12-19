import './style.css';
import { App as CapApp } from '@capacitor/app';
import { Capacitor } from '@capacitor/core';
import { Sound } from './audio';
import { Input } from './input';
import { haptic, setupNative } from './native';
import { clearSave, loadSave, writeSave } from './save';
import { GameScene } from './scene';
import { Sim } from './sim';
import { CHAPTERS, PHYS } from './world';

const $ = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T;

const canvas = $<HTMLCanvasElement>('game');
const scene = new GameScene(canvas);
const input = new Input(canvas, $('btn-paddle'), $('btn-fold'));
const sound = new Sound();
let save = loadSave();
sound.setMuted(save.muted);
scene.onThunder = (d) => sound.thunder(d);

/** Upcoming chapters from the plan, shown locked in the chapter list. */
const UPCOMING = ['Underneath', 'The Pond', 'The Market Canal', 'The Harbour', 'The Open Sea', 'The Lamp Room'];

type Screen = 'title' | 'select' | 'intro' | 'play' | 'pause' | 'complete';
let screen: Screen = 'title';
let sim = new Sim(CHAPTERS[0]); // also serves as the animated menu backdrop
let chapterIndex = 0;
scene.setSim(sim);

// --------------------------------------------------------------- screens
const screens: Partial<Record<Screen, HTMLElement>> = {
  title: $('screen-title'),
  select: $('screen-select'),
  pause: $('screen-pause'),
  complete: $('screen-complete'),
};

function show(s: Screen) {
  screen = s;
  for (const [k, el] of Object.entries(screens)) el!.classList.toggle('hidden', k !== s);
  $('hud').classList.toggle('hidden', !(s === 'play' || s === 'pause'));
  if (s === 'select') buildChapterList();
  if (s !== 'intro') hideCaption();
  sound.setRain(s === 'play' ? 'open' : 'menu');
  input.reset();
}

function buildChapterList() {
  const list = $('chapter-list');
  list.innerHTML = '';
  CHAPTERS.forEach((c, i) => {
    const locked = i >= save.unlocked;
    const best = save.best[c.id];
    const total = c.map.join('').split('c').length - 1;
    const b = document.createElement('button');
    b.className = 'chapter' + (locked ? ' locked' : '');
    b.innerHTML = `<span>${c.subtitle}: ${c.name}<small>${locked ? 'Locked' : best ? `Best ${fmtTime(best.time)}` : 'New'}</small></span>` +
      `<span class="crayons">${best ? `✎ ${best.crayons}/${total}` : ''}</span>`;
    if (!locked) b.addEventListener('click', () => startChapter(i));
    list.appendChild(b);
  });
  UPCOMING.forEach((name, j) => {
    const b = document.createElement('button');
    b.className = 'chapter locked';
    b.innerHTML = `<span>Chapter ${CHAPTERS.length + j + 1}: ${name}<small>Coming soon</small></span>`;
    list.appendChild(b);
  });
}

function startChapter(i: number) {
  sound.unlock();
  chapterIndex = i;
  sim = new Sim(CHAPTERS[i]);
  scene.setSim(sim);
  toasts.length = 0;
  toastT = 0;
  hideToast();
  updateHud();
  if (!save.seenIntro && i === 0) playIntro();
  else {
    show('play');
    queueToast(`${CHAPTERS[i].subtitle}: ${CHAPTERS[i].name}`, 2.2);
  }
}

// --------------------------------------------------------------- prologue captions
const captionEl = $('caption');
let introLines: string[] = [];
let introT = 0;
let introIdx = -1;
const INTRO_LINE = 3.4;

function playIntro() {
  introLines = CHAPTERS[chapterIndex].intro;
  introT = 0;
  introIdx = -1;
  show('intro');
  sound.miraTune();
}
function hideCaption() {
  captionEl.classList.remove('show');
}
function updateIntro(dt: number) {
  introT += dt;
  const idx = Math.floor(introT / INTRO_LINE);
  if (idx !== introIdx) {
    introIdx = idx;
    if (idx >= introLines.length) return endIntro();
    captionEl.textContent = introLines[idx];
    captionEl.classList.add('show');
  }
  if (introT % INTRO_LINE > INTRO_LINE - 0.6) hideCaption();
}
function endIntro() {
  save.seenIntro = true;
  writeSave(save);
  hideCaption();
  show('play');
  queueToast(`${CHAPTERS[chapterIndex].subtitle}: ${CHAPTERS[chapterIndex].name}`, 2.2);
}
canvas.addEventListener('pointerdown', () => {
  if (screen === 'intro' && introT > 0.6) endIntro();
});

function completeChapter(time: number, crayons: number) {
  const def = CHAPTERS[chapterIndex];
  const prev = save.best[def.id];
  save.best[def.id] = { crayons: Math.max(crayons, prev?.crayons ?? 0), time: prev ? Math.min(prev.time, time) : time };
  save.unlocked = Math.max(save.unlocked, Math.min(CHAPTERS.length, chapterIndex + 2));
  writeSave(save);
  $('done-kicker').textContent = `${def.subtitle} complete`;
  $('done-title').textContent = def.name;
  $('done-text').textContent = def.outro;
  $('done-stats').textContent = `Crayons ${crayons}/${sim.ch.crayons.length} · ${fmtTime(time)}`;
  sound.miraTune(true);
  setTimeout(() => show('complete'), 1400);
}

document.body.addEventListener('click', (e) => {
  const t = (e.target as HTMLElement).closest('[data-action]') as HTMLElement | null;
  if (!t) return;
  sound.unlock();
  switch (t.dataset.action) {
    case 'play':
      show('select');
      break;
    case 'title':
      show('title');
      break;
    case 'select':
      show('select');
      break;
    case 'resume':
      show('play');
      break;
    case 'restart':
      startChapter(chapterIndex);
      break;
    case 'mute':
      save.muted = !save.muted;
      sound.setMuted(save.muted);
      writeSave(save);
      updateMuteLabel();
      break;
    case 'reset':
      if (confirm('Erase all progress?')) {
        clearSave();
        save = loadSave();
      }
      break;
  }
});

$('btn-pause').addEventListener('click', () => pause());
function pause() {
  if (screen === 'play') show('pause');
}
function updateMuteLabel() {
  $('btn-mute').textContent = `Sound: ${save.muted ? 'off' : 'on'}`;
}
updateMuteLabel();

document.addEventListener('visibilitychange', () => {
  if (document.hidden) {
    pause();
    sound.suspend();
  } else sound.resume();
});
if (Capacitor.isNativePlatform()) {
  void CapApp.addListener('backButton', () => {
    if (screen === 'play') pause();
    else if (screen === 'pause') show('play');
    else if (screen === 'intro') endIntro();
    else if (screen === 'select' || screen === 'complete') show('title');
    else void CapApp.exitApp();
  });
}

// --------------------------------------------------------------- toasts
const toasts: { text: string; dur: number }[] = [];
let toastT = 0;
const toastEl = $('toast');
function queueToast(text: string, dur = 3.6, priority = false) {
  if (priority) {
    toasts.unshift({ text, dur });
    toastT = 0;
  } else toasts.push({ text, dur });
}
function hideToast() {
  toastEl.className = 'toast';
}
function updateToasts(dt: number) {
  if (!toasts.length) return;
  if (toastT === 0) {
    toastEl.textContent = toasts[0].text;
    toastEl.className = 'toast show';
  }
  toastT += dt;
  if (toastT > toasts[0].dur) {
    toasts.shift();
    hideToast();
    toastT = -0.4;
  }
  if (toastT < 0) toastT = Math.min(0, toastT + dt);
}

// --------------------------------------------------------------- HUD
const paperFill = $('paper-fill');
const hudCrayons = $('hud-crayons');
const foldBtn = $('btn-fold');
const paddleBtn = $('btn-paddle');
const wetEl = $('wet');
const stickEl = $('stick');
const knobEl = $('stick-knob');
function updateHud() {
  paperFill.style.width = `${Math.max(0, (sim.integrity / PHYS.INTEGRITY_MAX) * 100)}%`;
  hudCrayons.textContent = `✎ ${sim.crayonCount}/${sim.ch.crayons.length}`;
  foldBtn.classList.toggle('hidden', !sim.craneUnlocked);
  foldBtn.textContent = sim.form === 'boat' ? 'CRANE' : 'BOAT';
  foldBtn.classList.toggle('cooldown', sim.foldCd > 0);
  paddleBtn.classList.toggle('cooldown', sim.paddleCd > 0 || sim.mode !== 'float');
  wetEl.style.opacity = screen === 'play' && sim.integrity < 35 ? String((1 - sim.integrity / 35) * 0.9) : '0';
  const st = input.stick;
  stickEl.classList.toggle('hidden', !(st.active && screen === 'play'));
  if (st.active) {
    stickEl.style.left = `${st.ox}px`;
    stickEl.style.top = `${st.oy}px`;
    let dx = st.x - st.ox;
    let dy = st.y - st.oy;
    const d = Math.hypot(dx, dy);
    if (d > input.radius) {
      dx = (dx / d) * input.radius;
      dy = (dy / d) * input.radius;
    }
    knobEl.style.transform = `translate(${dx}px, ${dy}px)`;
  }
}

function handleEvents() {
  for (const e of sim.drainEvents()) {
    switch (e.type) {
      case 'hint':
        queueToast(e.text, 4);
        break;
      case 'crayon':
        sound.crayon();
        haptic('medium');
        queueToast(`A crayon! The drawing remembers a colour. (${e.count}/${e.total})`, 2.6, true);
        break;
      case 'key':
        sound.key();
        haptic('heavy');
        break;
      case 'shelter':
        sound.shelter();
        break;
      case 'fold':
        sound.fold();
        haptic('light');
        break;
      case 'paddle':
        sound.paddle();
        haptic('light');
        scene.splashAt(0.3);
        break;
      case 'splash':
        sound.splash(e.size);
        haptic(e.size > 1 ? 'medium' : 'light');
        scene.splashAt(e.size);
        break;
      case 'bump':
        sound.bump();
        haptic('light');
        break;
      case 'gush':
        sound.gush();
        haptic('medium');
        break;
      case 'crash':
        sound.crash();
        haptic('heavy');
        queueToast('Soggy landing! Cranes need water to land on.', 2.6, true);
        break;
      case 'whirl':
        sound.whirl();
        haptic('heavy');
        break;
      case 'dissolve':
        sound.dissolve();
        haptic('heavy');
        break;
      case 'respawn':
        queueToast('Dried off under the last shelter.', 2.2, true);
        break;
      case 'goal':
        haptic('medium');
        completeChapter(e.time, e.crayons);
        break;
    }
  }
}

function fmtTime(s: number) {
  return `${Math.floor(s / 60)}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
}

// --------------------------------------------------------------- loop
function resize() {
  scene.resize(window.innerWidth, window.innerHeight);
}
window.addEventListener('resize', resize);
resize();

let last = performance.now();
function frame(now: number) {
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  input.update(dt);
  const [ly, lp] = input.takeLook();

  if (screen === 'play' || screen === 'complete') {
    if (screen === 'play') scene.rotateCamera(ly, lp);
    const [wx, wz] = scene.stickToWorld(input.sx, input.sy);
    const playing = screen === 'play';
    sim.update(dt, playing ? wx : 0, playing ? wz : 0, playing && input.consumePaddle(), playing && input.consumeFold());
    handleEvents();
    updateHud();
    updateToasts(dt);
    sound.setRain(sim.sheltered ? 'shelter' : sim.mode === 'glide' ? 'air' : 'open');
    scene.render(dt, input.sinceLook());
  } else if (screen === 'pause') {
    scene.render(0, 99);
  } else {
    // menus and prologue: the boat bobs at the start while the camera slowly circles
    if (screen === 'intro') updateIntro(dt);
    sim.update(dt, 0, 0, false, false);
    sim.drainEvents();
    sim.integrity = PHYS.INTEGRITY_MAX;
    scene.render(dt, 0, { intro: true });
  }
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
void setupNative();

// test/debug hook (used by automated smoke tests)
(window as unknown as { __papersea: unknown }).__papersea = {
  get sim() {
    return sim;
  },
  get screen() {
    return screen;
  },
  scene,
  startChapter,
};
