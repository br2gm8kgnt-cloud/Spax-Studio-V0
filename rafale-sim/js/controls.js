const SMOOTHING = 8;

export class Controls {
  constructor() {
    this.keys = new Set();
    this.pitch = 0;
    this.roll = 0;
    this.yaw = 0;
    this.throttle = 0.7;
    this.onToggleCamera = null;
    this.onReset = null;

    window.addEventListener('keydown', (e) => {
      if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(e.code)) {
        e.preventDefault();
      }
      if (e.repeat) return;
      this.keys.add(e.code);
      if (e.code === 'KeyC' && this.onToggleCamera) this.onToggleCamera();
      if (e.code === 'KeyR' && this.onReset) this.onReset();
      if (['ShiftLeft', 'ShiftRight', 'ControlLeft', 'ControlRight'].includes(e.code)) e.preventDefault();
    });
    window.addEventListener('keyup', (e) => this.keys.delete(e.code));
    window.addEventListener('blur', () => this.keys.clear());
  }

  ease(current, target, dt) {
    const rate = 1 - Math.exp(-SMOOTHING * dt);
    return current + (target - current) * rate;
  }

  update(dt) {
    const k = this.keys;
    const held = (...codes) => codes.some((c) => k.has(c));

    const pitchTarget = (held('KeyS', 'ArrowDown') ? 1 : 0) - (held('KeyW', 'ArrowUp') ? 1 : 0);
    const rollTarget = (held('KeyA', 'ArrowLeft') ? 1 : 0) - (held('KeyD', 'ArrowRight') ? 1 : 0);
    const yawTarget = (held('KeyQ') ? 1 : 0) - (held('KeyE') ? 1 : 0);

    this.pitch = this.ease(this.pitch, pitchTarget, dt);
    this.roll = this.ease(this.roll, rollTarget, dt);
    this.yaw = this.ease(this.yaw, yawTarget, dt);

    if (held('ShiftLeft', 'ShiftRight')) this.throttle = Math.min(1, this.throttle + 0.35 * dt);
    if (held('ControlLeft', 'ControlRight')) this.throttle = Math.max(0, this.throttle - 0.35 * dt);

    return this;
  }
}
