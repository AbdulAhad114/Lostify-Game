import './style.css';
import { App as CapApp } from '@capacitor/app';
import { Capacitor } from '@capacitor/core';
import { Sound } from './audio';
import { Game } from './game';
import { Input } from './input';
import { ROOMS } from './levels';
import { haptic, setupNative } from './native';
import { Renderer } from './render';
import { clearSave, loadSave, writeSave } from './save';

const $ = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T;

const canvas = $<HTMLCanvasElement>('game');
const renderer = new Renderer(canvas);
const input = new Input(canvas, $('btn-pulse'), $('btn-dim'));
const sound = new Sound();
let save = loadSave();
sound.setMuted(save.muted);

type Screen = 'title' | 'select' | 'play' | 'pause' | 'complete';
let screen: Screen = 'title';
let game: Game | null = null;
let roomIndex = 0;
let backdrop: Game = new Game(ROOMS[0]); // animated background behind menus

// --------------------------------------------------------------- screens
const screens: Record<Exclude<Screen, 'play'>, HTMLElement> = {
  title: $('screen-title'),
  select: $('screen-select'),
  pause: $('screen-pause'),
  complete: $('screen-complete'),
};

function show(s: Screen) {
  screen = s;
  for (const [k, el] of Object.entries(screens)) el.classList.toggle('hidden', k !== s);
  $('hud').classList.toggle('hidden', !(s === 'play' || s === 'pause'));
  if (s === 'select') buildRoomList();
  input.reset();
}

function buildRoomList() {
  const list = $('room-list');
  list.innerHTML = '';
  ROOMS.forEach((r, i) => {
    const locked = i >= save.unlocked;
    const best = save.best[r.id];
    const b = document.createElement('button');
    b.className = 'room' + (locked ? ' locked' : '');
    const petalsTotal = r.map.join('').split('*').length - 1;
    b.innerHTML = `<span>${i + 1}. ${r.name}<small>${locked ? 'Locked' : r.subtitle}</small></span>` +
      `<span class="petals">${best ? '✿'.repeat(best.petals) + '·'.repeat(petalsTotal - best.petals) : ''}</span>`;
    if (!locked) b.addEventListener('click', () => startRoom(i));
    list.appendChild(b);
  });
}

function startRoom(i: number) {
  sound.unlock();
  roomIndex = i;
  game = new Game(ROOMS[i]);
  renderer.snapCamera(game);
  toasts.length = 0;
  toastT = 0;
  hideToast();
  const def = ROOMS[i];
  queueToast(`${def.name}`, 'memory', 2.2);
  def.hints.forEach((h) => queueToast(h, 'hint', 3.6));
  updateHud();
  show('play');
}

function completeRoom(time: number, petals: number) {
  const def = ROOMS[roomIndex];
  const prev = save.best[def.id];
  save.best[def.id] = {
    petals: Math.max(petals, prev?.petals ?? 0),
    time: prev ? Math.min(prev.time, time) : time,
  };
  save.unlocked = Math.max(save.unlocked, Math.min(ROOMS.length, roomIndex + 2));
  writeSave(save);

  $('mem-title').textContent = `“${def.memoryTitle}”`;
  $('mem-lines').innerHTML = def.memories.map((m) => `<p>${m}</p>`).join('');
  $('mem-coda').textContent = def.coda;
  const totalPetals = game!.petals.length;
  $('mem-stats').textContent = `${def.name} · ${fmtTime(time)} · petals ${petals}/${totalPetals}`;
  const last = roomIndex === ROOMS.length - 1;
  $('btn-next').textContent = last ? 'The End' : 'Next room';
  setTimeout(() => show('complete'), 1200);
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
      game = null;
      show('select');
      break;
    case 'resume':
      show('play');
      break;
    case 'restart':
      startRoom(roomIndex);
      break;
    case 'next':
      if (roomIndex < ROOMS.length - 1) startRoom(roomIndex + 1);
      else {
        game = null;
        show('title');
      }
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

// app lifecycle: pause when backgrounded, Android back button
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
    else if (screen === 'select' || screen === 'complete') show('title');
    else void CapApp.exitApp();
  });
}

// --------------------------------------------------------------- toasts
type ToastKind = 'hint' | 'memory';
const toasts: { text: string; kind: ToastKind; dur: number }[] = [];
let toastT = 0;
const toastEl = $('toast');

function queueToast(text: string, kind: ToastKind, dur: number, priority = false) {
  const item = { text, kind, dur };
  if (priority) {
    // memories interrupt hints
    toasts.unshift(item);
    toastT = 0;
    showToast(item);
  } else toasts.push(item);
}
function showToast(t: { text: string; kind: ToastKind }) {
  toastEl.textContent = t.text;
  toastEl.className = 'toast show ' + t.kind;
}
function hideToast() {
  toastEl.className = 'toast';
}
function updateToasts(dt: number) {
  if (!toasts.length) return;
  if (toastT === 0) showToast(toasts[0]);
  toastT += dt;
  if (toastT > toasts[0].dur) {
    toasts.shift();
    toastT = 0;
    hideToast();
    if (toasts.length) toastT = -0.4; // short gap between toasts
  }
  if (toastT < 0) {
    toastT = Math.min(0, toastT + dt);
    if (toastT === 0 && toasts.length) showToast(toasts[0]);
  }
}

// --------------------------------------------------------------- HUD
const glowFill = $('glow-fill');
const hudShards = $('hud-shards');
const hudPetals = $('hud-petals');
const pulseBtn = $('btn-pulse');
function updateHud() {
  if (!game) return;
  glowFill.style.width = `${Math.max(0, game.glow)}%`;
  hudShards.textContent = `◆ ${game.shardsTaken}/${game.shards.length}`;
  hudPetals.textContent = `✿ ${game.petalsTaken}/${game.petals.length}`;
  pulseBtn.classList.toggle('cooldown', game.pulseCd > 0 || game.glow < 6);
}

function handleEvents(g: Game) {
  for (const e of g.drainEvents()) {
    switch (e.type) {
      case 'shard':
        sound.shard();
        haptic('medium');
        queueToast(e.text, 'memory', 5, true);
        break;
      case 'exitOpen':
        sound.chord();
        queueToast('All memories found. Return to the jar.', 'hint', 3.5);
        break;
      case 'petal':
        sound.petal();
        haptic('light');
        break;
      case 'hit':
        sound.hit();
        haptic('heavy');
        renderer.shake = 10;
        break;
      case 'pulse':
        sound.pulse();
        haptic('light');
        break;
      case 'candle':
        sound.candle();
        queueToast('The candle is lit. You will return here if your light goes out.', 'hint', 3);
        break;
      case 'flower':
        sound.flower();
        break;
      case 'gate':
        sound.gate();
        haptic('medium');
        break;
      case 'fade':
        sound.fade();
        haptic('heavy');
        break;
      case 'respawn':
        break;
      case 'complete':
        sound.complete();
        haptic('medium');
        completeRoom(e.time, e.petals);
        break;
    }
  }
}

function fmtTime(s: number) {
  const m = Math.floor(s / 60);
  return `${m}:${String(Math.floor(s % 60)).padStart(2, '0')}`;
}

// --------------------------------------------------------------- loop
function resize() {
  renderer.resize();
  if (game) renderer.snapCamera(game);
}
window.addEventListener('resize', resize);
resize();

let last = performance.now();
let demoA = 0;
function frame(now: number) {
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  input.update();

  if (game && (screen === 'play' || screen === 'complete')) {
    game.update(dt, input.mx, input.my, input.dim, screen === 'play' && input.consumePulse());
    handleEvents(game);
    updateHud();
    updateToasts(dt);
    renderer.draw(game, screen === 'play' ? input : null, dt);
  } else if (game && screen === 'pause') {
    renderer.draw(game, null, 0);
  } else {
    // menu backdrop: Lumi drifts in lazy circles through the attic
    demoA += dt * 0.5;
    backdrop.glow = 100;
    backdrop.update(dt, Math.cos(demoA), Math.sin(demoA * 0.7), false, false);
    backdrop.drainEvents();
    if (backdrop.state !== 'playing') backdrop = new Game(ROOMS[0]);
    renderer.draw(backdrop, null, dt);
  }
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
void setupNative();

// test/debug hook (used by automated smoke tests)
(window as unknown as { __lostify: unknown }).__lostify = {
  get game() {
    return game;
  },
  get screen() {
    return screen;
  },
  startRoom,
};
