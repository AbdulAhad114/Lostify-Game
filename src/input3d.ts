/**
 * Mobile third-person controls:
 *  - left half of the screen: floating joystick (move, camera-relative)
 *  - right half: drag to orbit the camera
 *  - PULSE (tap) and DIM (hold) buttons
 * Keyboard/mouse fallback: WASD/arrows move, Q/E or mouse-drag rotate, Space pulse, Shift dim.
 */
export interface Stick {
  active: boolean;
  ox: number; // origin (CSS px)
  oy: number;
  x: number; // current
  y: number;
}

export class Input {
  /** stick vector in screen space (x right, y down), length 0..1 */
  sx = 0;
  sy = 0;
  /** accumulated camera yaw/pitch drag since last read (radians) */
  lookYaw = 0;
  lookPitch = 0;
  lastLookTime = -10;
  dim = false;
  stick: Stick = { active: false, ox: 0, oy: 0, x: 0, y: 0 };
  readonly radius = 60;

  private pulseQueued = false;
  private stickId: number | null = null;
  private lookId: number | null = null;
  private lookX = 0;
  private lookY = 0;
  private keys = new Set<string>();
  private dimTouch = false;

  constructor(surface: HTMLElement, pulseBtn: HTMLElement, dimBtn: HTMLElement) {
    surface.addEventListener('pointerdown', (e) => {
      const leftSide = e.clientX < window.innerWidth * 0.5;
      if (leftSide && this.stickId === null) {
        this.stickId = e.pointerId;
        this.stick = { active: true, ox: e.clientX, oy: e.clientY, x: e.clientX, y: e.clientY };
      } else if (!leftSide && this.lookId === null) {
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
        this.lastLookTime = performance.now() / 1000;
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

    pulseBtn.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      e.stopPropagation();
      this.pulseQueued = true;
      pulseBtn.classList.add('active');
    });
    const pulseUp = () => pulseBtn.classList.remove('active');
    pulseBtn.addEventListener('pointerup', pulseUp);
    pulseBtn.addEventListener('pointerleave', pulseUp);
    pulseBtn.addEventListener('pointercancel', pulseUp);

    dimBtn.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      e.stopPropagation();
      dimBtn.setPointerCapture(e.pointerId);
      this.dimTouch = true;
      dimBtn.classList.add('active');
    });
    const dimUp = () => {
      this.dimTouch = false;
      dimBtn.classList.remove('active');
    };
    dimBtn.addEventListener('pointerup', dimUp);
    dimBtn.addEventListener('pointercancel', dimUp);

    window.addEventListener('keydown', (e) => {
      this.keys.add(e.code);
      if (e.code === 'Space') this.pulseQueued = true;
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
    if (k.has('KeyQ')) {
      this.lookYaw -= dt * 2.2;
      this.lastLookTime = performance.now() / 1000;
    }
    if (k.has('KeyE')) {
      this.lookYaw += dt * 2.2;
      this.lastLookTime = performance.now() / 1000;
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
    this.dim = this.dimTouch || k.has('ShiftLeft') || k.has('ShiftRight');
  }

  takeLook(): [number, number] {
    const r: [number, number] = [this.lookYaw, this.lookPitch];
    this.lookYaw = 0;
    this.lookPitch = 0;
    return r;
  }

  consumePulse(): boolean {
    const p = this.pulseQueued;
    this.pulseQueued = false;
    return p;
  }

  reset() {
    this.keys.clear();
    this.pulseQueued = false;
    this.stickId = null;
    this.lookId = null;
    this.stick.active = false;
    this.dimTouch = false;
  }
}
