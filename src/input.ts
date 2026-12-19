/**
 * Touch-first input: floating joystick (touch & drag anywhere on canvas),
 * PULSE (tap) and DIM (hold) buttons; keyboard fallback for desktop.
 */
export interface Stick {
  active: boolean;
  ox: number; // origin (CSS px)
  oy: number;
  x: number; // current
  y: number;
}

export class Input {
  /** movement vector, length 0..1 */
  mx = 0;
  my = 0;
  dim = false;
  stick: Stick = { active: false, ox: 0, oy: 0, x: 0, y: 0 };
  readonly radius = 60; // joystick radius in CSS px

  private pulseQueued = false;
  private stickId: number | null = null;
  private keys = new Set<string>();
  private dimTouch = false;

  constructor(canvas: HTMLCanvasElement, pulseBtn: HTMLElement, dimBtn: HTMLElement) {
    canvas.addEventListener('pointerdown', (e) => {
      if (this.stickId !== null) return;
      this.stickId = e.pointerId;
      canvas.setPointerCapture(e.pointerId);
      this.stick = { active: true, ox: e.clientX, oy: e.clientY, x: e.clientX, y: e.clientY };
    });
    canvas.addEventListener('pointermove', (e) => {
      if (e.pointerId !== this.stickId) return;
      this.stick.x = e.clientX;
      this.stick.y = e.clientY;
      // drag the origin along if the finger runs past the radius (feels better on phones)
      const dx = this.stick.x - this.stick.ox;
      const dy = this.stick.y - this.stick.oy;
      const d = Math.hypot(dx, dy);
      if (d > this.radius * 1.4) {
        const k = (d - this.radius * 1.4) / d;
        this.stick.ox += dx * k;
        this.stick.oy += dy * k;
      }
    });
    const end = (e: PointerEvent) => {
      if (e.pointerId !== this.stickId) return;
      this.stickId = null;
      this.stick.active = false;
    };
    canvas.addEventListener('pointerup', end);
    canvas.addEventListener('pointercancel', end);

    pulseBtn.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      this.pulseQueued = true;
      pulseBtn.classList.add('active');
    });
    const pulseUp = () => pulseBtn.classList.remove('active');
    pulseBtn.addEventListener('pointerup', pulseUp);
    pulseBtn.addEventListener('pointerleave', pulseUp);
    pulseBtn.addEventListener('pointercancel', pulseUp);

    dimBtn.addEventListener('pointerdown', (e) => {
      e.preventDefault();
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
    window.addEventListener('blur', () => {
      this.keys.clear();
      this.dimTouch = false;
      this.stickId = null;
      this.stick.active = false;
    });
  }

  update() {
    let x = 0;
    let y = 0;
    const k = this.keys;
    if (k.has('KeyA') || k.has('ArrowLeft')) x -= 1;
    if (k.has('KeyD') || k.has('ArrowRight')) x += 1;
    if (k.has('KeyW') || k.has('ArrowUp')) y -= 1;
    if (k.has('KeyS') || k.has('ArrowDown')) y += 1;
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
    this.mx = x;
    this.my = y;
    this.dim = this.dimTouch || k.has('ShiftLeft') || k.has('ShiftRight');
  }

  consumePulse(): boolean {
    const p = this.pulseQueued;
    this.pulseQueued = false;
    return p;
  }

  reset() {
    this.pulseQueued = false;
    this.stickId = null;
    this.stick.active = false;
    this.dimTouch = false;
  }
}
