const COLOR = 'rgba(130, 255, 150, 0.92)';
const COLOR_DIM = 'rgba(130, 255, 150, 0.55)';
const PX_PER_DEG = 8;
const LADDER_RADIUS = 175;

export class HUD {
  constructor() {
    this.canvas = document.getElementById('hud');
    this.ctx = this.canvas.getContext('2d');
    this.resize();
    window.addEventListener('resize', () => this.resize());
  }

  resize() {
    this.canvas.width = window.innerWidth;
    this.canvas.height = window.innerHeight;
  }

  draw(state) {
    const { ctx } = this;
    const w = this.canvas.width;
    const h = this.canvas.height;
    ctx.clearRect(0, 0, w, h);
    ctx.strokeStyle = COLOR;
    ctx.fillStyle = COLOR;
    ctx.lineWidth = 1.6;
    ctx.font = '600 15px "Courier New", monospace';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';

    const cx = w / 2;
    const cy = h / 2;

    this.drawPitchLadder(cx, cy, state);
    this.drawWaterline(cx, cy);
    this.drawBankScale(cx, cy, state);
    this.drawSpeed(cx, cy, state);
    this.drawAltitude(cx, cy, state);
    this.drawHeading(cx, state);
    this.drawStatus(cx, h, state);

    if (state.warning) {
      ctx.fillStyle = 'rgba(255, 90, 70, 0.95)';
      ctx.font = '700 20px "Courier New", monospace';
      ctx.fillText(state.warning, cx, cy - LADDER_RADIUS - 30);
    }
  }

  drawWaterline(cx, cy) {
    const { ctx } = this;
    ctx.strokeStyle = COLOR;
    ctx.lineWidth = 2.2;
    ctx.beginPath();
    ctx.moveTo(cx - 28, cy);
    ctx.lineTo(cx - 10, cy);
    ctx.lineTo(cx - 5, cy + 7);
    ctx.lineTo(cx, cy);
    ctx.lineTo(cx + 5, cy + 7);
    ctx.lineTo(cx + 10, cy);
    ctx.lineTo(cx + 28, cy);
    ctx.stroke();
    ctx.lineWidth = 1.6;
  }

  drawPitchLadder(cx, cy, state) {
    const { ctx } = this;
    ctx.save();
    ctx.beginPath();
    ctx.arc(cx, cy, LADDER_RADIUS, 0, Math.PI * 2);
    ctx.clip();

    ctx.translate(cx, cy);
    ctx.rotate(state.rollRad);
    ctx.translate(0, state.pitchDeg * PX_PER_DEG);

    for (let deg = -90; deg <= 90; deg += 10) {
      const y = -deg * PX_PER_DEG;
      if (Math.abs(y - state.pitchDeg * PX_PER_DEG) > LADDER_RADIUS + 60) continue;
      const major = deg % 20 === 0;
      const half = major ? 90 : 60;
      ctx.strokeStyle = deg === 0 ? COLOR : COLOR_DIM;
      ctx.beginPath();
      if (deg === 0) {
        ctx.moveTo(-170, y);
        ctx.lineTo(-25, y);
        ctx.moveTo(25, y);
        ctx.lineTo(170, y);
      } else if (deg > 0) {
        ctx.moveTo(-half, y);
        ctx.lineTo(-25, y);
        ctx.moveTo(25, y);
        ctx.lineTo(half, y);
      } else {
        ctx.setLineDash([10, 7]);
        ctx.moveTo(-half, y);
        ctx.lineTo(-25, y);
        ctx.moveTo(25, y);
        ctx.lineTo(half, y);
        ctx.setLineDash([]);
      }
      ctx.stroke();
      if (deg !== 0) {
        ctx.fillStyle = COLOR_DIM;
        ctx.textAlign = 'right';
        ctx.fillText(String(Math.abs(deg)), -half - 6, y);
        ctx.textAlign = 'left';
        ctx.fillText(String(Math.abs(deg)), half + 6, y);
        ctx.fillStyle = COLOR;
        ctx.textAlign = 'center';
      }
    }
    ctx.restore();
  }

  drawBankScale(cx, cy, state) {
    const { ctx } = this;
    const r = LADDER_RADIUS + 14;
    ctx.save();
    ctx.translate(cx, cy);
    ctx.strokeStyle = COLOR_DIM;
    for (const deg of [-60, -45, -30, -20, -10, 0, 10, 20, 30, 45, 60]) {
      const a = -Math.PI / 2 + THREE_DEG * deg;
      const len = deg % 30 === 0 ? 14 : 8;
      ctx.beginPath();
      ctx.moveTo(Math.cos(a) * r, Math.sin(a) * r);
      ctx.lineTo(Math.cos(a) * (r + len), Math.sin(a) * (r + len));
      ctx.stroke();
    }
    ctx.rotate(state.rollRad);
    ctx.fillStyle = COLOR;
    ctx.beginPath();
    ctx.moveTo(0, -r + 2);
    ctx.lineTo(-6, -r + 14);
    ctx.lineTo(6, -r + 14);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  }

  drawSpeed(cx, cy, state) {
    const { ctx } = this;
    const x = cx - LADDER_RADIUS - 75;
    this.box(x, cy, String(Math.round(state.speedKmh)));
    ctx.fillStyle = COLOR_DIM;
    ctx.font = '600 12px "Courier New", monospace';
    ctx.fillText('KM/H', x, cy + 22);
    this.tape(x, cy, state.speedKmh, 50, (v) => String(Math.round(v)));
  }

  drawAltitude(cx, cy, state) {
    const { ctx } = this;
    const x = cx + LADDER_RADIUS + 75;
    this.box(x, cy, String(Math.round(state.altM)));
    ctx.fillStyle = COLOR_DIM;
    ctx.font = '600 12px "Courier New", monospace';
    ctx.fillText('M', x, cy + 22);
    this.tape(x, cy, state.altM, 100, (v) => String(Math.round(v)));
    ctx.fillStyle = COLOR;
    ctx.font = '600 14px "Courier New", monospace';
    const vs = state.vsMps >= 0 ? '+' : '';
    ctx.fillText(`VS ${vs}${state.vsMps.toFixed(1)}`, x, cy + 44);
  }

  box(x, y, text) {
    const { ctx } = this;
    ctx.fillStyle = 'rgba(0, 20, 8, 0.55)';
    ctx.strokeStyle = COLOR;
    const w = 78;
    const h = 26;
    ctx.fillRect(x - w / 2, y - h / 2, w, h);
    ctx.strokeRect(x - w / 2, y - h / 2, w, h);
    ctx.fillStyle = COLOR;
    ctx.font = '700 17px "Courier New", monospace';
    ctx.textAlign = 'center';
    ctx.fillText(text, x, y);
  }

  tape(x, cy, value, step, fmt) {
    const { ctx } = this;
    ctx.strokeStyle = COLOR_DIM;
    ctx.fillStyle = COLOR_DIM;
    ctx.font = '600 12px "Courier New", monospace';
    const pxPerUnit = 0.28;
    const first = Math.ceil((value - 60 / pxPerUnit) / step) * step;
    for (let v = first; v <= value + 60 / pxPerUnit; v += step) {
      if (v < 0) continue;
      const y = cy - (v - value) * pxPerUnit;
      ctx.beginPath();
      ctx.moveTo(x - 46, y);
      ctx.lineTo(x - 38, y);
      ctx.stroke();
      ctx.textAlign = 'right';
      ctx.fillText(fmt(v), x - 50, y);
    }
    ctx.textAlign = 'center';
    ctx.fillStyle = COLOR;
  }

  drawHeading(cx, state) {
    const { ctx } = this;
    const y = 34;
    const pxPerDeg = 4;
    ctx.save();
    ctx.beginPath();
    ctx.rect(cx - 180, y - 18, 360, 36);
    ctx.clip();
    ctx.strokeStyle = COLOR_DIM;
    ctx.fillStyle = COLOR_DIM;
    ctx.font = '600 13px "Courier New", monospace';
    const start = Math.floor((state.headingDeg - 45) / 5) * 5;
    for (let d = start; d <= state.headingDeg + 45; d += 5) {
      const x = cx + (d - state.headingDeg) * pxPerDeg;
      const norm = ((d % 360) + 360) % 360;
      const major = norm % 10 === 0;
      ctx.beginPath();
      ctx.moveTo(x, y + 8);
      ctx.lineTo(x, y + (major ? 0 : 4));
      ctx.stroke();
      if (norm % 30 === 0) {
        const card = { 0: 'N', 90: 'E', 180: 'S', 270: 'O' }[norm];
        ctx.fillText(card ?? String(norm).padStart(3, '0'), x, y - 9);
      }
    }
    ctx.restore();
    ctx.fillStyle = COLOR;
    ctx.beginPath();
    ctx.moveTo(cx, y + 14);
    ctx.lineTo(cx - 6, y + 22);
    ctx.lineTo(cx + 6, y + 22);
    ctx.closePath();
    ctx.fill();
    this.box(cx, y + 40, String(Math.round(((state.headingDeg % 360) + 360) % 360)).padStart(3, '0'));
  }

  drawStatus(cx, h, state) {
    const { ctx } = this;
    ctx.fillStyle = COLOR;
    ctx.font = '600 15px "Courier New", monospace';
    ctx.textAlign = 'left';
    const x = 40;
    ctx.fillText(`GAZ ${Math.round(state.throttle * 100)} %`, x, h - 80);
    if (state.afterburner) {
      ctx.fillStyle = 'rgba(255, 170, 60, 0.95)';
      ctx.fillText('PC ▶▶▶', x, h - 58);
    }
    ctx.fillStyle = COLOR;
    ctx.textAlign = 'right';
    const xr = this.canvas.width - 40;
    ctx.fillText(`MACH ${state.mach.toFixed(2)}`, xr, h - 80);
    ctx.fillText(`G ${state.gForce.toFixed(1)}`, xr, h - 58);
    ctx.textAlign = 'center';
  }
}

const THREE_DEG = Math.PI / 180;
