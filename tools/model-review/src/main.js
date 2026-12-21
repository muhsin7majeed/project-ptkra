import * as THREE from "three";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { OrbitControls } from "three/addons/controls/OrbitControls.js";
import "./style.css";

const models = [
  {
    id: "kenney-sedan",
    name: "Everyday Sedan",
    category: "LOW-POLY / KENNEY",
    path: "/models/kenney-sedan.glb",
    size: "169 KB",
    source: "https://kenney.nl/assets/car-kit",
    license: "/licenses/kenney-cc0.txt",
    summary: "A plain, readable four-door shape that leaves the visual spotlight on Kerala’s roads, weather, vegetation, and light.",
    note: "Strongest low-poly taxi baseline. Four wheels are separate nodes with useful names. Its compressed cartoon proportions are intentional; physics dimensions should be authored separately rather than uniformly enlarging the mesh.",
    verdict: "STYLIZED SCALE",
  },
  {
    id: "kenney-hatchback",
    name: "Sport Hatch",
    category: "LOW-POLY / KENNEY",
    path: "/models/kenney-hatchback-sports.glb",
    size: "194 KB",
    source: "https://kenney.nl/assets/car-kit",
    license: "/licenses/kenney-cc0.txt",
    summary: "Compact proportions suit narrow coastal roads and make the car feel personal without forcing a toy-like world.",
    note: "Technically clean with separate wheel nodes. Its sporty silhouette may conflict with the humble second-hand taxi opening. The compressed cartoon proportions need physics dimensions chosen independently.",
    verdict: "STYLIZED SCALE",
  },
  {
    id: "kenney-suv",
    name: "Compact SUV",
    category: "LOW-POLY / KENNEY",
    path: "/models/kenney-suv-luxury.glb",
    size: "172 KB",
    source: "https://kenney.nl/assets/car-kit",
    license: "/licenses/kenney-cc0.txt",
    summary: "A taller, heavier-looking body that would emphasize suspension movement and rough-road capability.",
    note: "Separate wheel nodes and a tiny render cost. The body supports a heavier driving fantasy, though it weakens the first-time taxi-owner premise. Its stylized proportions should not define the physics dimensions directly.",
    verdict: "STYLIZED SCALE",
  },
  {
    id: "zuujis-quickstep",
    name: "Quickstep",
    category: "DETAILED STYLIZED / ZUUJIS",
    path: "/models/zuujis-quickstep.glb",
    size: "645 KB",
    source: "https://github.com/zuujis-cc0/free-game-assets-cars",
    license: "/licenses/zuujis-cc0.txt",
    summary: "A rounded road car with richer panels, lights, glass, wheels, and interior materials while retaining a stylized silhouette.",
    note: "Four named wheel nodes have centered pivots. Multiple semantic materials make working lights and repainting straightforward. The racing stance needs visual restraint for taxi use.",
    verdict: "GOOD FIT",
  },
  {
    id: "zuujis-skipjack",
    name: "Skipjack",
    category: "DETAILED STYLIZED / ZUUJIS",
    path: "/models/zuujis-skipjack.glb",
    size: "682 KB",
    source: "https://github.com/zuujis-cc0/free-game-assets-cars",
    license: "/licenses/zuujis-cc0.txt",
    summary: "A practical hatchback/wagon profile with enough surface detail for close cameras and an ordinary enough shape for taxi work.",
    note: "Best detailed candidate for the current premise. Wheels, lamps, glass, trim, paint, and interior are separate. The rear spoiler can be removed with minor Blender cleanup.",
    verdict: "BEST FIT",
  },
  {
    id: "zuujis-broadside",
    name: "Broadside",
    category: "DETAILED STYLIZED / ZUUJIS",
    path: "/models/zuujis-broadside.glb",
    size: "683 KB",
    source: "https://github.com/zuujis-cc0/free-game-assets-cars",
    license: "/licenses/zuujis-cc0.txt",
    summary: "A long, squared-off utility body that suggests weight clearly and could push the world toward a tougher coastal-work aesthetic.",
    note: "Technically strong with named wheel pivots and semantic materials. It is closer to a pickup/ute than a conventional taxi, so choosing it changes the opening story and passenger-car fantasy.",
    verdict: "STYLE SHIFT",
  },
];

const viewer = document.querySelector("#viewer");
const status = document.querySelector("#viewer-status");
const scene = new THREE.Scene();
const camera = new THREE.PerspectiveCamera(36, 1, 0.05, 250);
camera.position.set(5.6, 3.1, 6.5);

const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.setSize(viewer.clientWidth, viewer.clientHeight);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.15;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
viewer.prepend(renderer.domElement);

const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.06;
controls.autoRotate = !window.matchMedia("(prefers-reduced-motion: reduce)").matches;
controls.autoRotateSpeed = 0.65;
controls.target.set(0, 0.8, 0);
controls.maxPolarAngle = Math.PI * 0.49;

scene.add(new THREE.HemisphereLight(0xdce8cf, 0x283528, 2.4));
const keyLight = new THREE.DirectionalLight(0xffd5ad, 4.2);
keyLight.position.set(-5, 8, 4);
keyLight.castShadow = true;
keyLight.shadow.mapSize.set(2048, 2048);
keyLight.shadow.normalBias = 0.025;
keyLight.shadow.bias = -0.0002;
scene.add(keyLight);
const rimLight = new THREE.DirectionalLight(0x7ea8d7, 2.2);
rimLight.position.set(5, 3, -5);
scene.add(rimLight);

const ground = new THREE.Mesh(
  new THREE.CircleGeometry(7, 80),
  new THREE.MeshStandardMaterial({ color: 0x263027, roughness: 0.92, metalness: 0.02 }),
);
ground.rotation.x = -Math.PI / 2;
ground.receiveShadow = true;
scene.add(ground);

const rings = new THREE.LineSegments(
  new THREE.EdgesGeometry(new THREE.RingGeometry(3.65, 3.68, 80)),
  new THREE.LineBasicMaterial({ color: 0x5f715f, transparent: true, opacity: 0.45 }),
);
rings.rotation.x = -Math.PI / 2;
rings.position.y = 0.006;
scene.add(rings);

const human = createHumanReference();
scene.add(human);

const loader = new GLTFLoader();
const cache = new Map();
let activeIndex = 0;
let activeRoot = null;
let activeStats = null;
let loadRequestId = 0;
let wireframe = false;
let wheelFocus = false;
const decisions = loadDecisions();

function createHumanReference() {
  const group = new THREE.Group();
  const material = new THREE.MeshStandardMaterial({ color: 0xd3c6a3, roughness: 0.95 });
  const torso = new THREE.Mesh(new THREE.CapsuleGeometry(0.18, 0.72, 5, 10), material);
  torso.position.y = 1.0;
  const head = new THREE.Mesh(new THREE.SphereGeometry(0.16, 18, 12), material);
  head.position.y = 1.62;
  const legs = [-0.1, 0.1].map((x) => {
    const leg = new THREE.Mesh(new THREE.CapsuleGeometry(0.065, 0.62, 4, 8), material);
    leg.position.set(x, 0.36, 0);
    return leg;
  });
  group.add(torso, head, ...legs);
  group.traverse((node) => { if (node.isMesh) node.castShadow = true; });
  return group;
}

function loadDecisions() {
  try { return JSON.parse(localStorage.getItem("ptkr-model-decisions")) || {}; }
  catch { return {}; }
}

function saveDecisions() {
  localStorage.setItem("ptkr-model-decisions", JSON.stringify(decisions));
}

const modelActions = document.querySelectorAll(".decision-button, #reset-view");
function enableModelActions(enabled) {
  modelActions.forEach((button) => { button.disabled = !enabled; });
}

async function loadModel(index) {
  const requestId = ++loadRequestId;
  enableModelActions(false);
  const model = models[index];
  status.textContent = `Loading ${model.name}…`;
  status.classList.remove("hidden");
  if (activeRoot) scene.remove(activeRoot);

  try {
    let entry = cache.get(model.id);
    if (!entry) {
      const gltf = await loader.loadAsync(model.path);
      const root = gltf.scene;
      const stats = inspectModel(root);
      root.traverse((node) => {
        if (!node.isMesh) return;
        node.castShadow = true;
        node.receiveShadow = true;
        node.userData.originalMaterial = node.material;
        node.material = Array.isArray(node.material)
          ? node.material.map((material) => material.clone())
          : node.material.clone();
      });
      entry = { root, stats };
      cache.set(model.id, entry);
    }

    if (requestId !== loadRequestId) return;

    activeIndex = index;
    activeRoot = entry.root;
    activeStats = entry.stats;
    scene.add(activeRoot);
    positionModel(activeRoot, activeStats.box);
    applyMaterialModes();
    updateDetails(model, activeStats);
    updateCards();
    status.classList.add("hidden");
    enableModelActions(true);
  } catch (error) {
    if (requestId !== loadRequestId) return;
    console.error(error);
    status.textContent = `Could not load ${model.name}`;
  }
}

function inspectModel(root) {
  let triangles = 0;
  let meshes = 0;
  const materials = new Set();
  const wheelNodes = new Set();

  root.traverse((node) => {
    if (/^(?:wheel[-_](?:front|back)[-_](?:left|right)|wheel_(?:fl|fr|rl|rr))$/i.test(node.name)) wheelNodes.add(node.name);
    if (!node.isMesh) return;
    meshes += 1;
    const geometry = node.geometry;
    triangles += geometry.index ? geometry.index.count / 3 : geometry.attributes.position.count / 3;
    const nodeMaterials = Array.isArray(node.material) ? node.material : [node.material];
    nodeMaterials.forEach((material) => materials.add(material.uuid));
  });

  const box = new THREE.Box3().setFromObject(root);
  const size = box.getSize(new THREE.Vector3());
  return { triangles: Math.round(triangles), meshes, materials: materials.size, wheels: wheelNodes.size, box, size };
}

function nodePath(node) {
  const names = [];
  let current = node;
  while (current) { names.push(current.name || ""); current = current.parent; }
  return names.join("/");
}

function positionModel(root, originalBox) {
  root.position.set(0, 0, 0);
  const center = originalBox.getCenter(new THREE.Vector3());
  root.position.x -= center.x;
  root.position.z -= center.z;
  root.position.y -= originalBox.min.y;

  const box = new THREE.Box3().setFromObject(root);
  const size = box.getSize(new THREE.Vector3());
  const length = Math.max(size.x, size.z);
  human.position.set(-(size.x / 2 + 0.65), 0, 0);

  controls.target.set(0, Math.max(0.65, size.y * 0.42), 0);
  const fitDistance = Math.max(length * 1.42, 5.1);
  camera.position.set(fitDistance * 0.72, Math.max(size.y * 1.35, 2.5), fitDistance);
  camera.near = Math.max(fitDistance / 100, 0.03);
  camera.far = fitDistance * 25;
  camera.updateProjectionMatrix();
  controls.minDistance = Math.max(length * 0.55, 2.1);
  controls.maxDistance = length * 4.5;
  controls.update();
}

function updateDetails(model, stats) {
  document.querySelector("#active-index").textContent = String(activeIndex + 1).padStart(2, "0");
  document.querySelector("#model-category").textContent = model.category;
  document.querySelector("#model-name").textContent = model.name;
  document.querySelector("#model-summary").textContent = model.summary;
  document.querySelector("#model-note").textContent = model.note;
  document.querySelector("#technical-verdict").textContent = model.verdict;
  document.querySelector("#metric-triangles").textContent = stats.triangles.toLocaleString();
  document.querySelector("#metric-materials").textContent = stats.materials;
  document.querySelector("#metric-meshes").textContent = stats.meshes;
  document.querySelector("#metric-wheels").textContent = stats.wheels;
  const length = Math.max(stats.size.x, stats.size.z);
  const width = Math.min(stats.size.x, stats.size.z);
  document.querySelector("#metric-dimensions").textContent = `${length.toFixed(2)} × ${width.toFixed(2)} × ${stats.size.y.toFixed(2)} m`;
  document.querySelector("#metric-size").textContent = model.size;
  document.querySelector("#source-link").href = model.source;
  document.querySelector("#license-link").href = model.license;
  updateDecisionButtons();
}

function applyMaterialModes() {
  if (!activeRoot) return;
  activeRoot.traverse((node) => {
    if (!node.isMesh) return;
    const isWheel = nodePath(node).toLowerCase().match(/wheel|tyre|tire/);
    const materials = Array.isArray(node.material) ? node.material : [node.material];
    materials.forEach((material) => {
      material.wireframe = wireframe;
      material.transparent = wheelFocus && !isWheel;
      material.opacity = wheelFocus && !isWheel ? 0.14 : 1;
      material.depthWrite = !(wheelFocus && !isWheel);
      if ("emissive" in material) {
        material.emissive.set(wheelFocus && isWheel ? 0xe6793f : 0x000000);
        material.emissiveIntensity = wheelFocus && isWheel ? 0.55 : 0;
      }
      material.needsUpdate = true;
    });
  });
}

function renderCandidateCards() {
  const grid = document.querySelector("#candidate-grid");
  grid.innerHTML = models.map((model, index) => `
    <button class="candidate-card" type="button" data-index="${index}" aria-label="Inspect ${model.name}">
      <span class="candidate-number">${String(index + 1).padStart(2, "0")}</span>
      <span class="card-state" aria-hidden="true"></span>
      <h3>${model.name}</h3>
      <p>${model.category.replace(" / ", " · ")}</p>
    </button>
  `).join("");
  grid.addEventListener("click", (event) => {
    const card = event.target.closest(".candidate-card");
    if (card) loadModel(Number(card.dataset.index));
  });
  updateCards();
}

function updateCards() {
  document.querySelectorAll(".candidate-card").forEach((card, index) => {
    card.classList.toggle("active", index === activeIndex);
    const decision = decisions[models[index].id] || "undecided";
    card.setAttribute("aria-label", `Inspect ${models[index].name}. Review status: ${decision}.`);
    const state = card.querySelector(".card-state");
    state.className = `card-state ${decision === "undecided" ? "" : decision}`;
  });
}

function setDecision(value) {
  const model = models[activeIndex];
  if (decisions[model.id] === value) {
    delete decisions[model.id];
  } else {
    if (value === "approve") {
      Object.keys(decisions).forEach((id) => { if (decisions[id] === "approve") decisions[id] = "shortlist"; });
    }
    decisions[model.id] = value;
  }
  saveDecisions();
  updateDecisionButtons();
  updateCards();
  const label = decisions[model.id] ? `${model.name}: ${decisions[model.id]}` : `${model.name}: decision cleared`;
  const saved = document.querySelector("#saved-state");
  saved.textContent = label;
  setTimeout(() => { saved.textContent = "Your decisions stay in this browser."; }, 1800);
}

function updateDecisionButtons() {
  const value = decisions[models[activeIndex].id];
  const buttons = [
    [document.querySelector("#reject-model"), "reject"],
    [document.querySelector("#shortlist-model"), "shortlist"],
    [document.querySelector("#approve-model"), "approve"],
  ];
  buttons.forEach(([button, decision]) => {
    const selected = value === decision;
    button.classList.toggle("selected", selected);
    button.setAttribute("aria-pressed", String(selected));
  });
}

function toggleButton(button, active) {
  button.classList.toggle("active", active);
  button.setAttribute("aria-pressed", String(active));
}

function moveCameraFromKeyboard(event) {
  const orbitKeys = ["a", "d", "w", "s", "+", "=", "-", "_"];
  if (!orbitKeys.includes(event.key.toLowerCase())) return;
  event.preventDefault();
  controls.autoRotate = false;
  toggleButton(document.querySelector("#toggle-rotate"), false);

  const offset = camera.position.clone().sub(controls.target);
  const spherical = new THREE.Spherical().setFromVector3(offset);
  if (event.key.toLowerCase() === "a") spherical.theta += 0.12;
  if (event.key.toLowerCase() === "d") spherical.theta -= 0.12;
  if (event.key.toLowerCase() === "w") spherical.phi -= 0.08;
  if (event.key.toLowerCase() === "s") spherical.phi += 0.08;
  if (["+", "="].includes(event.key)) spherical.radius *= 0.9;
  if (["-", "_"].includes(event.key)) spherical.radius *= 1.1;
  spherical.phi = THREE.MathUtils.clamp(spherical.phi, 0.2, Math.PI * 0.49);
  spherical.radius = THREE.MathUtils.clamp(spherical.radius, controls.minDistance, controls.maxDistance);
  camera.position.copy(controls.target).add(new THREE.Vector3().setFromSpherical(spherical));
  controls.update();
}

toggleButton(document.querySelector("#toggle-rotate"), controls.autoRotate);
viewer.addEventListener("keydown", moveCameraFromKeyboard);

document.querySelector("#toggle-rotate").addEventListener("click", (event) => {
  controls.autoRotate = !controls.autoRotate;
  toggleButton(event.currentTarget, controls.autoRotate);
});
document.querySelector("#toggle-wireframe").addEventListener("click", (event) => {
  wireframe = !wireframe;
  toggleButton(event.currentTarget, wireframe);
  applyMaterialModes();
});
document.querySelector("#toggle-wheels").addEventListener("click", (event) => {
  wheelFocus = !wheelFocus;
  toggleButton(event.currentTarget, wheelFocus);
  applyMaterialModes();
});
document.querySelector("#reset-view").addEventListener("click", () => positionModel(activeRoot, activeStats.box));
document.querySelector("#reject-model").addEventListener("click", () => setDecision("reject"));
document.querySelector("#shortlist-model").addEventListener("click", () => setDecision("shortlist"));
document.querySelector("#approve-model").addEventListener("click", () => setDecision("approve"));
document.querySelector("#export-decisions").addEventListener("click", async (event) => {
  const button = event.currentTarget;
  const summary = models.map((model) => `${model.name}: ${decisions[model.id] || "undecided"}`).join("\n");
  try {
    await navigator.clipboard.writeText(summary);
    button.textContent = "Copied";
  } catch {
    button.textContent = "Clipboard unavailable";
  }
  setTimeout(() => { button.textContent = "Copy review summary"; }, 1600);
});

function resize() {
  const width = viewer.clientWidth;
  const height = viewer.clientHeight;
  renderer.setSize(width, height, false);
  camera.aspect = width / height;
  camera.updateProjectionMatrix();
}

new ResizeObserver(resize).observe(viewer);
renderer.setAnimationLoop(() => {
  controls.update();
  renderer.render(scene, camera);
});

renderCandidateCards();
loadModel(0);
