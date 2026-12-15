import * as THREE from 'three';

const FUSELAGE_COLOR = 0x7e8c99;
const WING_COLOR = 0x71808d;
const DARK_COLOR = 0x2e343b;

function skin(color, extra = {}) {
  return new THREE.MeshStandardMaterial({
    color,
    metalness: 0.35,
    roughness: 0.55,
    side: THREE.DoubleSide,
    ...extra,
  });
}

function wingGeometry(points, thickness = 0.15) {
  const shape = new THREE.Shape();
  shape.moveTo(points[0][0], points[0][1]);
  for (let i = 1; i < points.length; i++) shape.lineTo(points[i][0], points[i][1]);
  shape.closePath();
  const geo = new THREE.ExtrudeGeometry(shape, { depth: thickness, bevelEnabled: false });
  geo.rotateX(Math.PI / 2);
  return geo;
}

function buildWing(material) {
  const geo = wingGeometry([
    [0.6, -2.2],
    [5.45, 2.6],
    [5.45, 3.6],
    [0.6, 5.2],
  ]);
  const mesh = new THREE.Mesh(geo, material);
  mesh.position.y = 0.12;
  return mesh;
}

function buildCanard(material) {
  const geo = wingGeometry([
    [0.7, -4.0],
    [2.35, -3.15],
    [2.35, -2.85],
    [0.7, -3.15],
  ], 0.1);
  const mesh = new THREE.Mesh(geo, material);
  mesh.position.y = 0.28;
  return mesh;
}

function buildTail(material) {
  const shape = new THREE.Shape();
  shape.moveTo(2.6, 0);
  shape.lineTo(5.4, 0);
  shape.lineTo(6.3, 2.2);
  shape.lineTo(5.7, 2.2);
  shape.closePath();
  const geo = new THREE.ExtrudeGeometry(shape, { depth: 0.12, bevelEnabled: false });
  geo.rotateY(-Math.PI / 2);
  const mesh = new THREE.Mesh(geo, material);
  mesh.position.x = 0.85;
  mesh.position.y = 0.35;
  mesh.rotation.z = -0.28;
  return mesh;
}

function buildTricolorStripe() {
  const group = new THREE.Group();
  const colors = [0x0055a4, 0xf4f4f4, 0xef4135];
  colors.forEach((c, i) => {
    const box = new THREE.Mesh(
      new THREE.BoxGeometry(0.08, 0.55, 0.5),
      new THREE.MeshBasicMaterial({ color: c })
    );
    box.position.set(0, 0, i * 0.5);
    group.add(box);
  });
  return group;
}

export function buildRafale() {
  const plane = new THREE.Group();

  const bodyMat = skin(FUSELAGE_COLOR);
  const wingMat = skin(WING_COLOR);
  const darkMat = skin(DARK_COLOR, { metalness: 0.6, roughness: 0.4, side: THREE.FrontSide });

  const fuselage = new THREE.Mesh(new THREE.CapsuleGeometry(0.85, 8.5, 6, 16), bodyMat);
  fuselage.rotation.x = Math.PI / 2;
  fuselage.position.z = 0.3;
  plane.add(fuselage);

  const nose = new THREE.Mesh(new THREE.ConeGeometry(0.85, 3.6, 16), bodyMat);
  nose.rotation.x = -Math.PI / 2;
  nose.position.z = -6.6;
  plane.add(nose);

  const tailCone = new THREE.Mesh(new THREE.CylinderGeometry(0.25, 0.85, 2.2, 16), bodyMat);
  tailCone.rotation.x = Math.PI / 2;
  tailCone.position.z = 6.5;
  plane.add(tailCone);

  const canopy = new THREE.Mesh(
    new THREE.SphereGeometry(0.75, 20, 14),
    new THREE.MeshPhysicalMaterial({
      color: 0x1d3a55,
      metalness: 0.1,
      roughness: 0.08,
      transparent: true,
      opacity: 0.85,
      side: THREE.DoubleSide,
    })
  );
  canopy.scale.set(0.85, 0.75, 2.0);
  canopy.position.set(0, 0.72, -2.9);
  plane.add(canopy);

  for (const side of [-1, 1]) {
    const intake = new THREE.Mesh(new THREE.BoxGeometry(0.9, 1.0, 3.4), darkMat);
    intake.position.set(side * 0.95, -0.3, -1.2);
    plane.add(intake);

    const nozzle = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.48, 1.0, 14), darkMat);
    nozzle.rotation.x = Math.PI / 2;
    nozzle.position.set(side * 0.55, 0, 6.9);
    plane.add(nozzle);
  }

  const rightWing = buildWing(wingMat);
  plane.add(rightWing);
  const leftWing = buildWing(wingMat);
  leftWing.scale.x = -1;
  plane.add(leftWing);

  const rightCanard = buildCanard(wingMat);
  plane.add(rightCanard);
  const leftCanard = buildCanard(wingMat);
  leftCanard.scale.x = -1;
  plane.add(leftCanard);

  const rightTail = buildTail(wingMat);
  plane.add(rightTail);
  const leftTail = buildTail(wingMat);
  leftTail.scale.x = -1;
  leftTail.position.x = -0.85;
  leftTail.rotation.z = 0.28;
  plane.add(leftTail);

  for (const side of [-1, 1]) {
    const flameMat = new THREE.MeshBasicMaterial({
      color: 0xff8c2e,
      transparent: true,
      opacity: 0.85,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const flame = new THREE.Mesh(new THREE.ConeGeometry(0.36, 1, 12), flameMat);
    flame.rotation.x = Math.PI / 2;
    flame.position.set(side * 0.55, 0, 7.5);
    plane.add(flame);

    const coreMat = new THREE.MeshBasicMaterial({
      color: 0xffe9b0,
      transparent: true,
      opacity: 0.9,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const core = new THREE.Mesh(new THREE.ConeGeometry(0.2, 0.7, 10), coreMat);
    core.rotation.x = Math.PI / 2;
    core.position.set(side * 0.55, 0, 7.3);
    plane.add(core);

    (plane.userData.flames ??= []).push(flame, core);
  }

  for (const [side, color] of [[-1, 0xff3333], [1, 0x33ff55]]) {
    const light = new THREE.Mesh(
      new THREE.SphereGeometry(0.09, 8, 8),
      new THREE.MeshBasicMaterial({ color })
    );
    light.position.set(side * 5.45, 0.05, 3.3);
    plane.add(light);
  }

  const stripe = buildTricolorStripe();
  stripe.position.set(1.0, 1.15, 4.4);
  stripe.rotation.z = -0.28;
  plane.add(stripe);

  return plane;
}
