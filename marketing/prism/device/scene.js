import * as THREE from "three";

const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setSize(1920, 1080);
renderer.setClearColor(0x000000);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.04;
document.body.appendChild(renderer.domElement);
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(29, 16 / 9, .025, 40);
const device = new THREE.Group();
scene.add(device);

// Measured iPhone 17 Pro envelope, in units of 100 mm.
const width = .7185;
const height = 1.5001;
const radius = .086;
const screenWidth = .6657;
const screenHeight = 1.4473;
const screenRadius = .0686;
const screenZ = .04375;

const studioWidth = 512;
const studioHeight = 256;
const radiance = new Float32Array(studioWidth * studioHeight * 4);
const softboxes = [
  { at: [-.8, .32, .54], axis: [-.3, -.95, .2], sx: .095, sy: .68, color: [4.2, 4.6, 5.4] },
  { at: [.84, .22, .62], axis: [.10, -.97, .19], sx: .18, sy: .57, color: [2.4, 2.5, 2.7] },
  { at: [.36, .88, -.33], axis: [.90, -.42, -.13], sx: .13, sy: .32, color: [3.2, 3.05, 2.8] },
  { at: [-.66, -.32, -.75], axis: [.45, -.85, .11], sx: .045, sy: .62, color: [3.3, 3.5, 4.1] },
  { at: [.24, -.88, .55], axis: [.95, .27, .06], sx: .14, sy: .35, color: [.43, .49, .65] },
].map(card => {
  const at = new THREE.Vector3(...card.at).normalize();
  const axis = new THREE.Vector3(...card.axis).normalize();
  const side = new THREE.Vector3().crossVectors(axis, at).normalize();
  axis.crossVectors(at, side);
  return { ...card, at, axis, side };
});
const direction = new THREE.Vector3();
for (let y = 0; y < studioHeight; y++) {
  const theta = Math.PI * (y + .5) / studioHeight;
  for (let x = 0; x < studioWidth; x++) {
    const phi = Math.PI * 2 * ((x + .5) / studioWidth - .5);
    direction.set(Math.cos(phi) * Math.sin(theta), -Math.cos(theta), Math.sin(phi) * Math.sin(theta));
    const pixel = (y * studioWidth + x) * 4;
    radiance[pixel] = .024;
    radiance[pixel + 1] = .028;
    radiance[pixel + 2] = .035;
    radiance[pixel + 3] = 1;
    for (const card of softboxes) {
      const forward = direction.dot(card.at);
      if (forward <= 0) continue;
      const u = direction.dot(card.side) / (forward * card.sx);
      const v = direction.dot(card.axis) / (forward * card.sy);
      const light = Math.exp(-.8 * (u ** 4 + v ** 4));
      for (let c = 0; c < 3; c++) radiance[pixel + c] += card.color[c] * light;
    }
  }
}
const studio = new THREE.DataTexture(radiance, studioWidth, studioHeight, THREE.RGBAFormat, THREE.FloatType);
studio.mapping = THREE.EquirectangularReflectionMapping;
studio.colorSpace = THREE.LinearSRGBColorSpace;
studio.needsUpdate = true;
scene.environment = new THREE.PMREMGenerator(renderer).fromEquirectangular(studio).texture;
scene.environmentIntensity = .88;

function contour(w, h, r) {
  const points = [];
  for (let corner = 0; corner < 4; corner++) {
    const centerAngle = corner * Math.PI / 2 + Math.PI / 4;
    const cx = Math.sign(Math.cos(centerAngle)) * (w / 2 - r);
    const cy = Math.sign(Math.sin(centerAngle)) * (h / 2 - r);
    for (let i = 0; i <= 22; i++) {
      const angle = (corner + i / 22) * Math.PI / 2;
      const nx = Math.cos(angle);
      const ny = Math.sin(angle);
      points.push({ x: cx + r * nx, y: cy + r * ny, nx, ny });
    }
  }
  return points;
}

function face(w, h, r) {
  const points = contour(w, h, r);
  const positions = [0, 0, 0];
  const uv = [.5, .5];
  const indices = [];
  points.forEach(({ x, y }, i) => {
    positions.push(x, y, 0);
    uv.push(.5 + x / w, .5 + y / h);
    indices.push(0, i + 1, (i + 1) % points.length + 1);
  });
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute("uv", new THREE.Float32BufferAttribute(uv, 2));
  geometry.setIndex(indices);
  geometry.computeVertexNormals();
  return geometry;
}

function edge(w, h, r, profile) {
  const positions = [];
  const normals = [];
  const indices = [];
  let count;
  profile.forEach(([inset, z, angle]) => {
    const points = contour(w - inset * 2, h - inset * 2, r - inset);
    count = points.length;
    for (const { x, y, nx, ny } of points) {
      positions.push(x, y, z);
      normals.push(nx * Math.cos(angle), ny * Math.cos(angle), Math.sin(angle));
    }
  });
  for (let ring = 0; ring < profile.length - 1; ring++) {
    for (let i = 0; i < count; i++) {
      const a = ring * count + i;
      const b = ring * count + ((i + 1) % count);
      indices.push(a, b, b + count, a, b + count, a + count);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute("normal", new THREE.Float32BufferAttribute(normals, 3));
  geometry.setIndex(indices);
  return geometry;
}

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const object = new THREE.Mesh(geometry, material);
  object.position.set(x, y, z);
  device.add(object);
  return object;
}

const silver = new THREE.MeshPhysicalMaterial({ color: 0xc0bbc0, metalness: .86, roughness: .285, clearcoat: .22, clearcoatRoughness: .25 });
const lip = new THREE.MeshPhysicalMaterial({ color: 0x929aa6, metalness: .95, roughness: .17 });
const ceramic = new THREE.MeshPhysicalMaterial({ color: 0xb2b7c0, metalness: .45, roughness: .31 });
const inset = new THREE.MeshPhysicalMaterial({ color: 0x090a0c, metalness: .15, roughness: .3 });
const pi = Math.PI;
const sideProfile = [[.0174, -.0437, -pi / 2], [.0110, -.0418, -1.25], [.005, -.0375, -.84], [.0016, -.0314, -.43], [0, -.023, 0], [0, .025, 0], [.0015, .032, .41], [.0045, .0379, .82], [.008, .041, 1.13]];
mesh(edge(width, height, radius, sideProfile), silver);
mesh(edge(width, height, radius, [[.008, .041, 1.13], [.0105, .04245, 1.35], [.0120, .0432, 1.48], [.0140, .04365, pi / 2]]), lip);
const back = mesh(face(width - .0348, height - .0348, radius - .0174), ceramic, 0, 0, -.0437);
back.rotation.y = pi;
const glass = mesh(face(width - .0279, height - .0279, radius - .01395), inset, 0, 0, .0437);

const screenTexture = new THREE.Texture();
screenTexture.colorSpace = THREE.SRGBColorSpace;
screenTexture.anisotropy = 8;
screenTexture.generateMipmaps = true;
screenTexture.minFilter = THREE.LinearMipmapLinearFilter;
mesh(face(screenWidth, screenHeight, screenRadius),
  new THREE.MeshBasicMaterial({ map: screenTexture, toneMapped: false }), 0, 0, screenZ + .0005);

const windowCoat = new THREE.ShaderMaterial({
  transparent: true, depthWrite: false, uniforms: { sheen: { value: 0 }, roll: { value: 0 } },
  vertexShader: `
    varying vec2 p;
    void main(){p=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}
  `,
  fragmentShader: `
    uniform float sheen;
    uniform float roll;
    varying vec2 p;
    void main(){
      float band=smoothstep(0.0,.045,p.x-.26*p.y-roll)*(1.-smoothstep(.11,.36,p.x-.26*p.y-roll));
      float reflected=band*sheen;
      gl_FragColor=vec4(.79,.86,1.,reflected);
      #include <colorspace_fragment>
    }
  `
});
mesh(glass.geometry, windowCoat, 0, 0, screenZ + .001);

function control(side, y, length, cameraControl = false) {
  const padding = cameraControl ? .0008 : .0016;
  const tall = length + padding * 2;
  const socket = mesh(face(.034, tall, .010), inset, side * (width / 2 + .0005), y, -.001);
  socket.rotation.y = side * pi / 2;
  const button = mesh(edge(.029, length, .010, [[0, 0, 0], [.0012, .003, .67], [.0038, .005, 1.55]]), silver, side * (width / 2 + .0008), y, -.001);
  button.rotation.y = side * pi / 2;
  const top = mesh(face(.0214, length - .0076, .0062), cameraControl ? ceramic : silver, side * (width / 2 + .0058), y, -.001);
  top.rotation.y = side * pi / 2;
}
control(-1, .475, .089);
control(-1, .345, .123);
control(-1, .205, .123);
control(1, .30, .172);
control(1, -.410, .170, true);
const antenna = new THREE.MeshPhysicalMaterial({ color: 0x6f737c, roughness: .37, metalness: .25 });
for (const side of [-1, 1]) {
  for (const y of [-.625, .625]) {
    const seam = mesh(face(.052, .009, .0038), antenna, side * (width / 2 + .00007), y, .0005);
    seam.rotation.y = side * pi / 2;
  }
}

const plateauWidth = .675;
const plateauHeight = .338;
const plateauY = .547;
mesh(edge(plateauWidth, plateauHeight, .067, [[.009, -.069, -1.55], [.0025, -.065, -.7], [0, -.057, -.1], [0, -.044, 0]]), ceramic, 0, plateauY);
mesh(face(plateauWidth - .018, plateauHeight - .018, .058), ceramic, 0, plateauY, -.069).rotation.y = pi;
for (const [x, y] of [[-.193, .616],[-.193, .475],[-.057, .545]]) {
  const flange = mesh(new THREE.CylinderGeometry(.062, .067, .018, 64), lip, x, y, -.074);
  flange.rotation.x = pi / 2;
  const optics = mesh(new THREE.SphereGeometry(.050, 32, 24), new THREE.MeshPhysicalMaterial({ color: 0x071529, clearcoat: 1, roughness: .13, metalness: .48 }), x, y, -.084);
  optics.scale.z = .15;
}

const hermite = (a, b, x) => {
  const t = Math.max(0, Math.min(1, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
};
const mix = THREE.MathUtils.lerp;
window.draw = async index => {
  const t = index / 30;
  const unveil = hermite(-.1, 2.23, t);
  const push = hermite(2.12, 4, t);
  const distance = mix(3.65, 3.36, unveil) * Math.exp(-1.8837 * push);
  device.rotation.set(mix(.16, 0, unveil), mix(.99, 0, unveil), mix(-.32, 0, unveil));
  const focalY = mix(.053, .004, unveil);
  const focalX = mix(.050, 0, unveil);
  camera.position.set(focalX, focalY, screenZ + distance);
  camera.lookAt(focalX, focalY, 0);
  windowCoat.uniforms.sheen.value = .23 * (1 - unveil);
  windowCoat.uniforms.roll.value = mix(-.04, .94, unveil);
  const plate = new Image();
  plate.src = "./plate/" + String(index).padStart(3, "0") + ".jpg";
  await plate.decode();
  screenTexture.image = plate;
  screenTexture.needsUpdate = true;
  renderer.render(scene, camera);
  return renderer.domElement.toDataURL("image/jpeg", .99).split(",")[1];
};
window.ready = true;
