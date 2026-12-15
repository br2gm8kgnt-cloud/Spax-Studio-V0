import * as THREE from 'three';

function hillNoise(x, z) {
  return (
    70 * Math.sin(x * 0.00042) * Math.cos(z * 0.00038) +
    45 * Math.sin(x * 0.0011 + 1.7) * Math.cos(z * 0.0009 - 0.6) +
    18 * Math.sin(x * 0.0031 - 2.1) * Math.cos(z * 0.0027 + 1.3) +
    6 * Math.sin(x * 0.009 + 0.4) * Math.cos(z * 0.0083 - 2.2)
  );
}

export function terrainHeight(x, z) {
  const d = Math.hypot(x, z);
  const flat = THREE.MathUtils.smoothstep(d, 600, 2500);
  return hillNoise(x, z) * flat;
}

function buildGround() {
  const size = 40000;
  const segs = 220;
  const geo = new THREE.PlaneGeometry(size, size, segs, segs);
  geo.rotateX(-Math.PI / 2);
  const pos = geo.attributes.position;
  const colors = new Float32Array(pos.count * 3);

  const grass = new THREE.Color(0x4a7c3f);
  const grassLow = new THREE.Color(0x3e6b35);
  const rock = new THREE.Color(0x8c8268);
  const peak = new THREE.Color(0xbdb6a4);
  const tmp = new THREE.Color();

  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i);
    const z = pos.getZ(i);
    const h = terrainHeight(x, z);
    pos.setY(i, h);

    tmp.copy(grass);
    if (h > 20) tmp.lerp(rock, THREE.MathUtils.clamp((h - 20) / 60, 0, 1));
    if (h > 80) tmp.lerp(peak, THREE.MathUtils.clamp((h - 80) / 50, 0, 1));
    if (h < -10) tmp.lerp(grassLow, THREE.MathUtils.clamp(-h / 40, 0, 1));
    colors[i * 3] = tmp.r;
    colors[i * 3 + 1] = tmp.g;
    colors[i * 3 + 2] = tmp.b;
  }

  geo.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  geo.computeVertexNormals();

  return new THREE.Mesh(
    geo,
    new THREE.MeshLambertMaterial({ vertexColors: true })
  );
}

function buildRunway() {
  const group = new THREE.Group();

  const strip = new THREE.Mesh(
    new THREE.PlaneGeometry(2800, 45),
    new THREE.MeshLambertMaterial({ color: 0x3a3d42 })
  );
  strip.rotation.x = -Math.PI / 2;
  strip.position.y = 0.25;
  group.add(strip);

  const dashMat = new THREE.MeshBasicMaterial({ color: 0xe8e8e8 });
  for (let i = -13; i <= 13; i++) {
    const dash = new THREE.Mesh(new THREE.PlaneGeometry(30, 1.4), dashMat);
    dash.rotation.x = -Math.PI / 2;
    dash.position.set(i * 100, 0.3, 0);
    group.add(dash);
  }

  for (const side of [-1, 1]) {
    const edge = new THREE.Mesh(new THREE.PlaneGeometry(2800, 1.2), dashMat);
    edge.rotation.x = -Math.PI / 2;
    edge.position.set(0, 0.3, side * 21);
    group.add(edge);
  }

  const tower = new THREE.Group();
  const shaft = new THREE.Mesh(
    new THREE.BoxGeometry(8, 22, 8),
    new THREE.MeshLambertMaterial({ color: 0x9aa3ab })
  );
  shaft.position.y = 11;
  tower.add(shaft);
  const cabin = new THREE.Mesh(
    new THREE.BoxGeometry(14, 5, 14),
    new THREE.MeshLambertMaterial({ color: 0x35495e })
  );
  cabin.position.y = 24;
  tower.add(cabin);
  tower.position.set(120, 0, -60);
  group.add(tower);

  const hangarMat = new THREE.MeshLambertMaterial({ color: 0x6f7a72 });
  for (let i = 0; i < 3; i++) {
    const hangar = new THREE.Mesh(new THREE.BoxGeometry(50, 12, 35), hangarMat);
    hangar.position.set(160, 6, 80 + i * 55);
    group.add(hangar);
  }

  return group;
}

function cloudTexture() {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 128;
  const ctx = canvas.getContext('2d');
  const grad = ctx.createRadialGradient(64, 64, 8, 64, 64, 62);
  grad.addColorStop(0, 'rgba(255,255,255,0.95)');
  grad.addColorStop(0.6, 'rgba(255,255,255,0.55)');
  grad.addColorStop(1, 'rgba(255,255,255,0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 128, 128);
  return new THREE.CanvasTexture(canvas);
}

function buildClouds() {
  const tex = cloudTexture();
  const group = new THREE.Group();
  for (let i = 0; i < 45; i++) {
    const mat = new THREE.SpriteMaterial({
      map: tex,
      transparent: true,
      opacity: 0.65 + Math.random() * 0.25,
      depthWrite: false,
    });
    const sprite = new THREE.Sprite(mat);
    const s = 500 + Math.random() * 900;
    sprite.scale.set(s, s * 0.45, 1);
    sprite.position.set(
      (Math.random() - 0.5) * 24000,
      900 + Math.random() * 900,
      (Math.random() - 0.5) * 24000
    );
    group.add(sprite);
  }
  return group;
}

function buildSky() {
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: {
      topColor: { value: new THREE.Color(0x1c4f8f) },
      bottomColor: { value: new THREE.Color(0xbfd9f2) },
    },
    vertexShader: `
      varying vec3 vPos;
      void main() {
        vPos = position;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: `
      uniform vec3 topColor;
      uniform vec3 bottomColor;
      varying vec3 vPos;
      void main() {
        float h = normalize(vPos).y * 0.5 + 0.5;
        gl_FragColor = vec4(mix(bottomColor, topColor, pow(max(h, 0.0), 0.6)), 1.0);
      }
    `,
  });
  return new THREE.Mesh(new THREE.SphereGeometry(20000, 24, 12), mat);
}

export function buildWorld(scene) {
  scene.add(buildGround());
  scene.add(buildRunway());
  scene.add(buildClouds());
  const sky = buildSky();
  scene.add(sky);

  const water = new THREE.Mesh(
    new THREE.PlaneGeometry(40000, 40000),
    new THREE.MeshLambertMaterial({ color: 0x2a5d8f, transparent: true, opacity: 0.95 })
  );
  water.rotation.x = -Math.PI / 2;
  water.position.y = -28;
  scene.add(water);

  scene.fog = new THREE.Fog(0xbfd9f2, 3000, 16000);

  scene.add(new THREE.HemisphereLight(0xbfd9ff, 0x51603f, 0.9));
  const sun = new THREE.DirectionalLight(0xfff2d9, 1.5);
  sun.position.set(8000, 12000, 5000);
  scene.add(sun);

  return { sky };
}
