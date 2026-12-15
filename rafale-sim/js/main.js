import * as THREE from 'three';
import { buildWorld, terrainHeight } from './world.js';
import { buildRafale } from './aircraft.js';
import { Controls } from './controls.js';
import { HUD } from './hud.js';
import { EngineSound } from './sound.js';

const MAX_ACCEL = 28;
const AB_BOOST = 14;
const DRAG = 0.0003;
const STALL_SPEED = 65;
const PITCH_RATE = 1.15;
const ROLL_RATE = 2.4;
const YAW_RATE = 0.45;
const GRAVITY = 9.81;
const BOUNDARY = 11000;

const START_POS = new THREE.Vector3(0, 350, 3000);
const START_SPEED = 200;

const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(62, window.innerWidth / window.innerHeight, 0.3, 30000);
const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.domElement.classList.add('webgl');
document.body.appendChild(renderer.domElement);

const { sky } = buildWorld(scene);
const plane = buildRafale();
plane.position.copy(START_POS);
scene.add(plane);

const controls = new Controls();
const hud = new HUD();
const sound = new EngineSound();

let started = false;
let crashed = false;
let camMode = 'chase';
let speed = START_SPEED;
let drop = 0;
let gForce = 1;
let vsSmoothed = 0;
let prevY = plane.position.y;

const camPos = new THREE.Vector3(0, 354, 3022);
const camUp = new THREE.Vector3(0, 1, 0);
const forward = new THREE.Vector3();
const right = new THREE.Vector3();
const up = new THREE.Vector3();
const vel = new THREE.Vector3();
const tmpV = new THREE.Vector3();
const Y_AXIS = new THREE.Vector3(0, 1, 0);

controls.onToggleCamera = () => {
  camMode = camMode === 'chase' ? 'cockpit' : 'chase';
};
controls.onReset = reset;
window.addEventListener('keydown', (e) => {
  if (e.code === 'KeyM' && started) {
    const on = sound.toggle();
    flash(on ? 'SON ON' : 'SON OFF');
  }
});

const flashEl = document.createElement('div');
flashEl.style.cssText =
  'position:absolute;top:90px;left:50%;transform:translateX(-50%);z-index:8;color:#d7e6f5;' +
  'font:600 14px "Segoe UI",sans-serif;background:rgba(8,18,32,0.8);border:1px solid rgba(90,160,220,0.4);' +
  'border-radius:6px;padding:6px 16px;pointer-events:none;opacity:0;transition:opacity 0.3s;';
document.body.appendChild(flashEl);
let flashTimer = null;
function flash(text) {
  flashEl.textContent = text;
  flashEl.style.opacity = '1';
  clearTimeout(flashTimer);
  flashTimer = setTimeout(() => (flashEl.style.opacity = '0'), 1200);
}

document.getElementById('startBtn').addEventListener('click', () => {
  document.getElementById('overlay').classList.add('hidden');
  started = true;
  sound.start();
});

function reset() {
  plane.position.copy(START_POS);
  plane.quaternion.identity();
  speed = START_SPEED;
  drop = 0;
  gForce = 1;
  vsSmoothed = 0;
  prevY = START_POS.y;
  controls.throttle = 0.7;
  crashed = false;
  document.getElementById('crash').classList.add('hidden');
  camPos.copy(START_POS).add(new THREE.Vector3(0, 4, 22));
}

function crash() {
  crashed = true;
  document.getElementById('crash').classList.remove('hidden');
}

function updateFlight(dt) {
  const input = controls.update(dt);

  const authority = THREE.MathUtils.clamp((speed - 40) / 120, 0.15, 1);
  const appliedPitch = input.pitch * PITCH_RATE * authority;
  plane.rotateX(appliedPitch * dt);
  plane.rotateZ(input.roll * ROLL_RATE * authority * dt);
  plane.rotateY(input.yaw * YAW_RATE * authority * dt);

  forward.set(0, 0, -1).applyQuaternion(plane.quaternion);
  right.set(1, 0, 0).applyQuaternion(plane.quaternion);

  const turn = (GRAVITY * right.y * 1.4 / Math.max(speed, 50)) * dt;
  plane.rotateOnWorldAxis(Y_AXIS, turn);

  let accel = input.throttle * MAX_ACCEL - DRAG * speed * speed - GRAVITY * forward.y;
  if (input.throttle > 0.92) accel += AB_BOOST;
  speed = Math.max(0, speed + accel * dt);

  const stallDeficit = Math.max(0, STALL_SPEED - speed);
  drop = THREE.MathUtils.lerp(drop, stallDeficit * 0.35, 1 - Math.exp(-1.5 * dt));

  vel.copy(forward).multiplyScalar(speed);
  vel.y -= drop;
  plane.position.addScaledVector(vel, dt);

  gForce = THREE.MathUtils.lerp(gForce, 1 + (speed * appliedPitch) / GRAVITY, 1 - Math.exp(-4 * dt));

  const ground = terrainHeight(plane.position.x, plane.position.z);
  const floor = Math.max(ground, -27.5);
  if (plane.position.y < floor + 1.5) crash();

  const flamesVisible = input.throttle > 0.04;
  for (const f of plane.userData.flames) {
    f.visible = flamesVisible;
  }
  if (flamesVisible) {
    const flick = 0.9 + Math.random() * 0.25;
    plane.userData.flames[0].scale.set(1, 1, (1 + input.throttle * 3.2) * flick);
    plane.userData.flames[1].scale.set(1, 1, (0.8 + input.throttle * 1.6) * flick);
    plane.userData.flames[2].scale.set(1, 1, (1 + input.throttle * 3.2) * flick);
    plane.userData.flames[3].scale.set(1, 1, (0.8 + input.throttle * 1.6) * flick);
  }

  const vs = (plane.position.y - prevY) / dt;
  vsSmoothed = THREE.MathUtils.lerp(vsSmoothed, vs, 1 - Math.exp(-3 * dt));
  prevY = plane.position.y;
}

function updateCamera(dt) {
  if (camMode === 'cockpit') {
    camera.position.copy(plane.localToWorld(tmpV.set(0, 1.0, -4.8)));
    camera.quaternion.copy(plane.quaternion);
    return;
  }

  tmpV.set(0, 3.5, 20).applyQuaternion(plane.quaternion).add(plane.position);
  camPos.lerp(tmpV, 1 - Math.exp(-4 * dt));
  camera.position.copy(camPos);

  up.set(0, 1, 0).applyQuaternion(plane.quaternion);
  camUp.lerp(up, 1 - Math.exp(-2.5 * dt)).normalize();
  camera.up.copy(camUp);

  tmpV.set(0, 0, -1).applyQuaternion(plane.quaternion).multiplyScalar(30).add(plane.position);
  camera.lookAt(tmpV);
}

function updateHud(dt) {
  forward.set(0, 0, -1).applyQuaternion(plane.quaternion);
  right.set(1, 0, 0).applyQuaternion(plane.quaternion);
  up.set(0, 1, 0).applyQuaternion(plane.quaternion);

  const pitchDeg = THREE.MathUtils.radToDeg(Math.asin(THREE.MathUtils.clamp(forward.y, -1, 1)));
  const rollRad = Math.atan2(right.y, up.y);
  const headingDeg = THREE.MathUtils.radToDeg(Math.atan2(forward.x, -forward.z));
  const dist = Math.hypot(plane.position.x, plane.position.z);
  const aboveGround = plane.position.y - terrainHeight(plane.position.x, plane.position.z);

  let warning = null;
  if (dist > BOUNDARY) warning = 'LIMITE DE ZONE — DEMI-TOUR';
  else if (speed < STALL_SPEED + 15) warning = 'VITESSE BASSE';
  else if (aboveGround < 60 && vsSmoothed < -5) warning = 'ALTITUDE';

  hud.draw({
    speedKmh: speed * 3.6,
    altM: plane.position.y,
    vsMps: vsSmoothed,
    headingDeg,
    pitchDeg,
    rollRad,
    throttle: controls.throttle,
    afterburner: controls.throttle > 0.92,
    mach: speed / 340,
    gForce,
    warning,
  });
}

const clock = new THREE.Clock();

function animate() {
  requestAnimationFrame(animate);
  const dt = Math.min(clock.getDelta(), 0.05);

  if (started && !crashed) updateFlight(dt);

  updateCamera(dt);
  sky.position.copy(camera.position);
  sound.update(controls.throttle, speed);
  updateHud(dt);
  renderer.render(scene, camera);
}

animate();
