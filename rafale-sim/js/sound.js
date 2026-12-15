export class EngineSound {
  constructor() {
    this.ctx = null;
    this.enabled = true;
    this.volume = 0.14;
  }

  start() {
    if (this.ctx) return;
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    const ctx = (this.ctx = new AC());

    this.master = ctx.createGain();
    this.master.gain.value = this.volume;
    this.master.connect(ctx.destination);

    this.filter = ctx.createBiquadFilter();
    this.filter.type = 'lowpass';
    this.filter.frequency.value = 400;
    this.filter.connect(this.master);

    this.gain = ctx.createGain();
    this.gain.gain.value = 0;
    this.gain.connect(this.filter);

    this.osc1 = ctx.createOscillator();
    this.osc1.type = 'sawtooth';
    this.osc1.frequency.value = 90;
    this.osc1.connect(this.gain);
    this.osc1.start();

    this.osc2 = ctx.createOscillator();
    this.osc2.type = 'square';
    this.osc2.frequency.value = 45;
    this.osc2.detune.value = 9;
    const osc2Gain = ctx.createGain();
    osc2Gain.gain.value = 0.4;
    this.osc2.connect(osc2Gain);
    osc2Gain.connect(this.gain);
    this.osc2.start();

    const len = ctx.sampleRate * 2;
    const buf = ctx.createBuffer(1, len, ctx.sampleRate);
    const data = buf.getChannelData(0);
    for (let i = 0; i < len; i++) data[i] = Math.random() * 2 - 1;

    this.noise = ctx.createBufferSource();
    this.noise.buffer = buf;
    this.noise.loop = true;
    this.noiseFilter = ctx.createBiquadFilter();
    this.noiseFilter.type = 'bandpass';
    this.noiseFilter.frequency.value = 700;
    this.noiseFilter.Q.value = 0.6;
    this.noiseGain = ctx.createGain();
    this.noiseGain.gain.value = 0;
    this.noise.connect(this.noiseFilter);
    this.noiseFilter.connect(this.noiseGain);
    this.noiseGain.connect(this.master);
    this.noise.start();
  }

  update(throttle, speed) {
    if (!this.ctx || !this.enabled) return;
    const t = this.ctx.currentTime;
    const f = 80 + throttle * 240;
    this.osc1.frequency.setTargetAtTime(f, t, 0.1);
    this.osc2.frequency.setTargetAtTime(f * 0.5, t, 0.1);
    this.filter.frequency.setTargetAtTime(300 + throttle * 2600, t, 0.1);
    this.gain.gain.setTargetAtTime(0.25 + throttle * 0.55, t, 0.1);
    this.noiseGain.gain.setTargetAtTime(
      Math.min(0.5, Math.max(0, (speed - 80) / 500)),
      t,
      0.15
    );
    this.noiseFilter.frequency.setTargetAtTime(400 + speed * 4, t, 0.15);
  }

  toggle() {
    this.enabled = !this.enabled;
    if (this.ctx) {
      this.master.gain.setTargetAtTime(this.enabled ? this.volume : 0, this.ctx.currentTime, 0.05);
    }
    return this.enabled;
  }
}
