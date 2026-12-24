/**
 * Mobile third-person controls:
 *  - left half of the screen: floating joystick (steer, camera-relative)
 *  - right half: drag to orbit the camera
 *  - PADDLE (tap) and FOLD (tap) buttons
 * Keyboard fallback: WASD/arrows steer, Q/E rotate camera, Space paddle, F fold.
 */
export interface Stick {
  active: boolean;
  ox: number;
  oy: number;
  x: number;
  y: number;
}

export class Input {
  /** stick vector in screen space (x right, y down), length 0..1 */
  sx = 0;
  sy = 0;
  lookYaw = 0;
  lookPitch = 0;
  lastLook = -10; // seconds (performance clock)
  stick: Stick = { active: false, ox: 0, oy: 0, x: 0, y: 0 };
  readonly radius = 60;

  private paddleQ = false;
  private foldQ = false;
  private stickId: number | null = null;
  private lookId: number | null = null;
  private lookX = 0;
  private lookY = 0;
  private keys = new Set<string>();

  constructor(surface: HTMLElement, paddleBtn: HTMLElement, foldBtn: HTMLElement) {
    surface.addEventListener('pointerdown', (e) => {
      const left = e.clientX < window.innerWidth * 0.5;
      if (left && this.stickId === null) {
        this.stickId = e.pointerId;
        this.stick = { active: true, ox: e.clientX, oy: e.clientY, x: e.clientX, y: e.clientY };
      } else if (!left && this.lookId === null) {
        this.lookId = e.pointerId;
        this.lookX = e.clientX;
        this.lookY = e.clientY;
      } else return;
      surface.setPointerCapture(e.pointerId);
    });
    surface.addEventListener('pointermove', (e) => {
      if (e.pointerId === this.stickId) {
        this.stick.x = e.clientX;
        this.stick.y = e.clientY;
        const dx = this.stick.x - this.stick.ox;
        const dy = this.stick.y - this.stick.oy;
        const d = Math.hypot(dx, dy);
        if (d > this.radius * 1.4) {
          const k = (d - this.radius * 1.4) / d;
          this.stick.ox += dx * k;
          this.stick.oy += dy * k;
        }
      } else if (e.pointerId === this.lookId) {
        this.lookYaw += (e.clientX - this.lookX) * 0.008;
        this.lookPitch += (e.clientY - this.lookY) * 0.005;
        this.lookX = e.clientX;
        this.lookY = e.clientY;
        this.lastLook = performance.now() / 1000;
      }
    });
    const end = (e: PointerEvent) => {
      if (e.pointerId === this.stickId) {
        this.stickId = null;
        this.stick.active = false;
      }
      if (e.pointerId === this.lookId) this.lookId = null;
    };
    surface.addEventListener('pointerup', end);
    surface.addEventListener('pointercancel', end);

    const button = (el: HTMLElement, on: () => void) => {
      el.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        e.stopPropagation();
        on();
        el.classList.add('active');
      });
      const up = () => el.classList.remove('active');
      el.addEventListener('pointerup', up);
      el.addEventListener('pointerleave', up);
      el.addEventListener('pointercancel', up);
    };
    button(paddleBtn, () => (this.paddleQ = true));
    button(foldBtn, () => (this.foldQ = true));

    window.addEventListener('keydown', (e) => {
      this.keys.add(e.code);
      if (e.code === 'Space') this.paddleQ = true;
      if (e.code === 'KeyF') this.foldQ = true;
    });
    window.addEventListener('keyup', (e) => this.keys.delete(e.code));
    window.addEventListener('blur', () => this.reset());
  }

  update(dt: number) {
    let x = 0;
    let y = 0;
    const k = this.keys;
    if (k.has('KeyA') || k.has('ArrowLeft')) x -= 1;
    if (k.has('KeyD') || k.has('ArrowRight')) x += 1;
    if (k.has('KeyW') || k.has('ArrowUp')) y -= 1;
    if (k.has('KeyS') || k.has('ArrowDown')) y += 1;
    if (k.has('KeyQ') || k.has('KeyE')) {
      this.lookYaw += (k.has('KeyE') ? 1 : -1) * dt * 2.2;
      this.lastLook = performance.now() / 1000;
    }
    if (x || y) {
      const l = Math.hypot(x, y);
      x /= l;
      y /= l;
    } else if (this.stick.active) {
      const dx = this.stick.x - this.stick.ox;
      const dy = this.stick.y - this.stick.oy;
      const d = Math.hypot(dx, dy);
      if (d > 6) {
        const m = Math.min(1, d / this.radius);
        x = (dx / d) * m;
        y = (dy / d) * m;
      }
    }
    this.sx = x;
    this.sy = y;
  }

  takeLook(): [number, number] {
    const r: [number, number] = [this.lookYaw, this.lookPitch];
    this.lookYaw = 0;
    this.lookPitch = 0;
    return r;
  }
  consumePaddle() {
    const p = this.paddleQ;
    this.paddleQ = false;
    return p;
  }
  consumeFold() {
    const p = this.foldQ;
    this.foldQ = false;
    return p;
  }
  sinceLook() {
    return performance.now() / 1000 - this.lastLook;
  }
  reset() {
    this.keys.clear();
    this.paddleQ = this.foldQ = false;
    this.stickId = this.lookId = null;
    this.stick.active = false;
  }
}
