// Draws the world from tests/cloud/world_dump.luau's part list with three.js,
// from a set of camera spots, so the map can be checked without a device.
// Shapes, sizes, positions, colours, textures and sign text are the real
// ones; lighting is an approximation of Roblox's (sun, sky light, shadows),
// and character meshes are drawn as boxes.
//
// usage: node tools/world_render.cjs world.json outDir threeDir [width height]
//   threeDir: a folder with node_modules/three (npm i three)
const fs = require("fs");
const path = require("path");
const { chromium } = require("playwright");

const [worldFile, outDir, threeDir, W = "1280", H = "720"] = process.argv.slice(2);
const root = path.join(__dirname, "..");
fs.mkdirSync(outDir, { recursive: true });
const world = JSON.parse(fs.readFileSync(worldFile, "utf8"));

const ids = JSON.parse(fs.readFileSync(path.join(root, "art/image_ids.json"), "utf8"));
const images = {};
for (const [key, id] of Object.entries(ids)) {
	const file = path.join(root, "art", key + ".png");
	if (fs.existsSync(file)) images[String(id)] = "data:image/png;base64," + fs.readFileSync(file).toString("base64");
}

// PBR sets, as installed by tools/pbr_project.py (base material -> set, studs)
const PBR_SETS = {
	Brick: ["brick", 5.3], Limestone: ["stone", 12], Cobblestone: ["cobble", 8], Slate: ["slate", 8],
	Plaster: ["render", 10], Pavement: ["paving", 7], Asphalt: ["asphalt", 12], Grass: ["grass", 14],
	Sand: ["sand", 16], WoodPlanks: ["planks", 4], Wood: ["wood", 4], Concrete: ["concrete", 12],
	Metal: ["metal", 6], Ground: ["earth", 12], Granite: ["granite", 4],
	CodClayTiles: ["clay", 8], CodHedge: ["hedge", 6],
};
const PBR = {};
for (const [k, [set, studs]] of Object.entries(PBR_SETS)) {
	const c = ids["pbr/" + set + "_color"], n = ids["pbr/" + set + "_normal"], r = ids["pbr/" + set + "_rough"];
	if (c && n && r) PBR[k] = { c: String(c), n: String(n), r: String(r), studs };
}

const P = world.plots;
const VIEWS = {
	overview: { pos: [0, 70, 150], look: [0, 0, -25], fov: 55 },
	aerial: { pos: [0, 300, 140], look: [0, 0, -10], fov: 55 },
	spawn: { pos: [0, 6, 16], look: [0, 5, -20], fov: 70 },
	spawn_sea: { pos: [0, 5, -6], look: [0, 7, 30], fov: 70 },
	spawn_pad: { pos: [0, 14, -2], look: [0, 0, 8], fov: 60 },
	spawn_wide: { pos: [0, 9, -14], look: [0, 6, 14], fov: 85 },
	plot1_shop: { pos: [P[0][0] + 6, 16, 30], look: [P[0][0], 6, -25], fov: 60 },
	plot2_kiosk: { pos: [P[1][0] + 6, 14, 26], look: [P[1][0], 5, -25], fov: 60 },
	plot3_van: { pos: [P[2][0] + 4, 10, 18], look: [P[2][0], 4, -22], fov: 60 },
	van_inside: { pos: [P[2][0] - 5.5, 5.8, P[2][2] + 3.5], look: [P[2][0] + 4, 4, P[2][2] + 1], fov: 75 },
	kiosk_inside: { pos: [P[1][0] - 8.5, 6.5, P[1][2] + 5.5], look: [P[1][0] + 6, 4, P[1][2] - 2], fov: 75 },
	shop_inside: { pos: [P[0][0] - 12, 6, P[0][2] + 6], look: [P[0][0] + 6, 3.5, P[0][2] - 3], fov: 75 },
	shop_kitchen: { pos: [P[0][0] + 1, 6.5, P[0][2] + 6.5], look: [P[0][0] + 4, 3, P[0][2] - 5], fov: 75 },
	van_front: { pos: [P[2][0] + 7, 6.5, P[2][2] + 13], look: [P[2][0] - 1, 3.2, P[2][2] + 2], fov: 60 },
	van_side: { pos: [P[2][0] - 9, 5.5, P[2][2] + 12], look: [P[2][0] + 1, 3.2, P[2][2] + 2], fov: 60 },
	van_back: { pos: [P[2][0] - 18, 6, P[2][2] + 10], look: [P[2][0] - 4, 3, P[2][2] + 3], fov: 60 },
	kiosk_side: { pos: [P[1][0] - 20, 7, P[1][2] + 10], look: [P[1][0] - 6, 3, P[1][2] + 1], fov: 60 },
	shop_door: { pos: [P[0][0] - 9, 6, P[0][2] + 24], look: [P[0][0] - 7, 4, P[0][2] + 3], fov: 60 },
	plot_free: { pos: [P[4][0], 12, 22], look: [P[4][0], 3, -25], fov: 60 },
	beach: { pos: [-40, 8, 60], look: [-60, 2, 20], fov: 65 },
	seawall: { pos: [30, 1, 40], look: [0, -1, 14], fov: 60 },
	lighthouse: { pos: [-230, 25, 90], look: [-292, 40, 168], fov: 60 },
	pier: { pos: [200, 25, 60], look: [290, 5, 130], fov: 60 },
	street: { pos: [-60, 8, -60], look: [-120, 6, -25], fov: 65 },
	plot4_top: { pos: [P[3][0], 70, P[3][2] + 18], look: [P[3][0], 0, P[3][2] + 2], fov: 60 },
	plot4_front: { pos: [P[3][0] + 10, 18, 26], look: [P[3][0], 3, -22], fov: 70 },
	crossing: { pos: [10, 14, -28], look: [0, 0, -60], fov: 65 },
	steps: { pos: [80, 10, 4], look: [88, -2, 24], fov: 65 },
	statue: { pos: [P[0][0] + 20, 9, P[0][2] + 4], look: [P[0][0] + 25, 6, P[0][2] - 16], fov: 60 },
	street_wide: { pos: [-30, 10, -48], look: [40, 5, -80], fov: 70 },
	beach_wide: { pos: [30, 6, 30], look: [-40, -1, 55], fov: 70 },
	park_end: { pos: [290, 14, -20], look: [380, 2, -40], fov: 70 },
	bench: { pos: [25, 5, 2], look: [31, 1.5, -5.5], fov: 60 },
	shore: { pos: [-150, 6, 30], look: [-200, -2, 64], fov: 70 },
	country: { pos: [0, 30, -70], look: [40, 0, -230], fov: 60 },
	behind_plot: { pos: [60, 8, -44], look: [44, 3, -20], fov: 70 },
	prom_long: { pos: [-20, 6, 6], look: [-120, 3, 10], fov: 65 },
	my_pier: { pos: [P[3][0] - 45, 40, 30], look: [P[3][0], 2, 85], fov: 60 },
	pier_walk: { pos: [P[3][0] + 1.5, 9, 6], look: [P[3][0] + 1.5, 6, 70], fov: 70 },
	pier_end: { pos: [P[3][0] + 1.5, 11, 66], look: [P[3][0] + 1.5, 6, 104], fov: 75 },
	sign_close: { pos: [P[3][0] + 1.5, 8.3, 56], look: [P[3][0] + 1.5, 15, 72.6], fov: 70 },
	sign_far: { pos: [P[3][0] + 1.5, 9, 22], look: [P[3][0] + 1.5, 10, 72], fov: 55 },
	bench_eye: { pos: [P[3][0] - 3, 8.3, 85], look: [P[3][0] - 10.6, 5, 83.5], fov: 70 },
	lamps_eye: { pos: [P[3][0] + 1.5, 8.3, 38], look: [P[3][0] + 1.5, 7, 60], fov: 70 },
	under_pier: { pos: [P[3][0] + 14, 0, 38], look: [P[3][0], 1, 56], fov: 70 },
	scope_eye: { pos: [P[3][0] + 10, 8.3, 94], look: [P[3][0] + 11.6, 7, 103], fov: 70 },
	entrance: { pos: [P[3][0] + 1.5, 5.5, -2], look: [P[3][0] + 1.5, 7, 20], fov: 70 },
	fishing_eye: { pos: [P[3][0] + 1.5, 8.3, 32], look: [P[3][0] + 3, 5, 44], fov: 70 },
	cart_eye: { pos: [P[3][0] + 1.5, 8.3, 82], look: [P[3][0] - 7.5, 5, 76.5], fov: 70 },
	pier_side: { pos: [P[3][0] + 40, 14, 100], look: [P[3][0], 6, 98], fov: 65 },
	pier_air: { pos: [P[3][0] - 70, 70, 30], look: [P[3][0], 10, 110], fov: 60 },
	wheel_eye: { pos: [P[3][0] + 4, 8.8, 96], look: [P[3][0] - 24, 26, 108], fov: 75 },
	wheel_far: { pos: [P[3][0] + 1.5, 9, 10], look: [P[3][0] - 10, 22, 100], fov: 65 },
	helter_eye: { pos: [P[3][0] + 6, 8.8, 80], look: [P[3][0] + 28, 22, 98], fov: 75 },
	arcade_eye: { pos: [P[3][0] + 27, 8.8, 104], look: [P[3][0] + 27, 7, 140], fov: 75 },
	arcade_in: { pos: [P[3][0] + 27, 8.8, 120], look: [P[3][0] + 27, 6, 141], fov: 75 },
	kiosk_eye: { pos: [P[3][0] + 1.5, 8.8, 70], look: [P[3][0] + 14, 6, 80], fov: 70 },
	church: { pos: [40, 20, -170], look: [10, 15, -240], fov: 60 },
	street_eye: { pos: [-150, 5.5, -60], look: [-120, 6, -80], fov: 70 },
	west_air: { pos: [-300, 160, 40], look: [-420, 0, 40], fov: 70 },
	east_air: { pos: [300, 160, 40], look: [420, 0, 40], fov: 70 },
	end_eye: { pos: [P[3][0] + 1.5, 8.8, 115], look: [P[3][0] - 6, 5, 141], fov: 75 },
	fair_air: { pos: [-330, 70, -20], look: [-400, 0, 45], fov: 65 },
	fair_eye: { pos: [-330, 6, 20], look: [-370, 5, 45], fov: 70 },
	cliff_eye: { pos: [-440, 12, 100], look: [-430, 20, 155], fov: 70 },
	cliff_top: { pos: [-436, 45, 180], look: [-380, 30, 60], fov: 70 },
	harbour_air: { pos: [340, 70, -10], look: [410, 0, 80], fov: 65 },
	harbour_eye: { pos: [380, 6, 40], look: [420, 2, 90], fov: 70 },
	shops_eye: { pos: [370, 6, 14], look: [336, 5, 30], fov: 70 },
	golf_eye: { pos: [380, 12, -30], look: [350, 0, -5], fov: 70 },
	prom_eye: { pos: [-110, 5, 4], look: [-60, 3, 14], fov: 70 },
	beach_eye: { pos: [90, 8, 20], look: [100, 0, 50], fov: 70 },
	gardens: { pos: [0, 20, -150], look: [0, 3, -120], fov: 70 },
	gardens_eye: { pos: [30, 5.5, -124], look: [10, 4, -112], fov: 70 },
	house_front: { pos: [8, 7, -72], look: [8, 9, -89], fov: 60 },
	house_close: { pos: [-2, 9, -80], look: [6, 10, -89], fov: 55 },
	roofline: { pos: [20, 26, -70], look: [0, 18, -100], fov: 60 },
	garden_air: { pos: [P[0][0] - 8, 30, P[0][2] + 42], look: [P[0][0] - 20, 0, P[0][2]], fov: 60 },
	patio_eye: { pos: [P[0][0] - 20, 6, P[0][2] + 2], look: [P[0][0] - 28, 3, P[0][2] - 12], fov: 70 },
	fountain_eye: { pos: [P[0][0] - 19, 5.5, P[0][2] + 16], look: [P[0][0] - 28, 3, P[0][2] + 5], fov: 65 },
	till_close: { pos: [P[0][0] + 15, 6.5, P[0][2] + 15.5], look: [P[0][0] + 15, 3.5, P[0][2] + 7.5], fov: 55 },
	ron_eye: { pos: [P[0][0] + 20, 6, P[0][2] + 17], look: [P[0][0] + 20, 3.5, P[0][2] + 10.5], fov: 50 },
	palms_eye: { pos: [P[0][0] + 16, 6, P[0][2] + 22], look: [P[0][0] + 28, 5, P[0][2] + 4], fov: 70 },
	bunting_prom: { pos: [-110, 9, 6], look: [-60, 12, 14.5], fov: 65 },
	bunting_plot: { pos: [P[2][0] - 4, 7, P[2][2] + 34], look: [P[2][0], 9, P[2][2] + 16], fov: 60 },
	fair_bunting: { pos: [-395, 6, 14], look: [-430, 8, 24], fov: 70 },
	bike_stand: { pos: [-262, 7, 22], look: [-270, 2, 5], fov: 60 },
	hire_wide: { pos: [-258, 11, 32], look: [-273, 1, 4], fov: 70 },
	tandem_close: { pos: [-240, 5, 5], look: [-246, 2.5, 10], fov: 55 },
	scooter_close: { pos: [-257, 4.5, 20], look: [-262, 2, 12.5], fov: 55 },
	pedalo_sea: { pos: [-252, 3.5, 86], look: [-258.5, -1, 76], fov: 55 },
	jetty: { pos: [-264, 6, 36], look: [-262, -1, 66], fov: 60 },
	rival_van: { pos: [-101, 6, 15], look: [-108, 3, 2], fov: 60 },
	rival_wide: { pos: [-118, 13, 30], look: [-112, 2, 0], fov: 65 },
	rating_board: { pos: [-236, 3.5, 6.5], look: [-237, 2.8, -0.8], fov: 50 },
	cyclist_close: { pos: [-231, 4.5, 7], look: [-236, 2.4, 1.7], fov: 55 },
	pedalo_close: { pos: [-252, 2.5, 70], look: [-258.5, 0, 76], fov: 55 },
	wheel_base: { pos: [P[3][0] - 12, 4.5, 106], look: [P[3][0] - 24, 3, 126], fov: 65 },
	arcade_inside: { pos: [P[3][0] + 27, 6.5, 141], look: [P[3][0] + 27, 4, 160], fov: 80 },
	arcade_corner: { pos: [P[3][0] + 6, 7, 126], look: [P[3][0] + 18, 7, 140], fov: 65 },
	arcade_left: { pos: [P[3][0] + 30, 5.5, 145], look: [P[3][0] + 15, 3.5, 150], fov: 75 },
	hut_close: { pos: [-186, 1.8, 41], look: [-192, 2.5, 51], fov: 60 },
	hut_open: { pos: [-299, 1.5, 41.5], look: [-304, 2.4, 51], fov: 60 },
	hut_row: { pos: [-118, 5, 34], look: [-175, 1.5, 52], fov: 55 },
	hut_back: { pos: [-150, 3, 64], look: [-160, 2.5, 52], fov: 60 },
	rock_shop: { pos: [360, 6, 44], look: [340, 5, 30], fov: 60 },
	lifeguard: { pos: [110, 4, 36], look: [100, 5, 50], fov: 60 },
	bus_stop: { pos: [236, 4, -75], look: [228, 3, -84], fov: 60 },
	phone_box: { pos: [56, 4, -77], look: [50, 4, -83], fov: 60 },
	arcade_front: { pos: [P[3][0] + 27, 6.5, 123], look: [P[3][0] + 27, 6.5, 140], fov: 80 },
	coconut: { pos: [-370, 5.5, 45], look: [-378, 5, 58], fov: 60 },
	stall_west: { pos: [-432, 5, 44], look: [-440, 4, 58], fov: 60 },
	shed: { pos: [-398, 6, -112], look: [-409, 3, -123], fov: 60 },
	souvenir: { pos: [364, 6, 20], look: [352, 4.5, 28], fov: 60 },
	stall_close: { pos: [-436, 5.5, 46], look: [-442, 5, 58], fov: 55 },
	fish_close: { pos: [397, 5, 50], look: [400, 4.5, 58], fov: 55 },
	fish_stall: { pos: [392, 5, 46], look: [400, 4, 58], fov: 60 },
	bike_rider: { pos: [-252, 5, 16], look: [-258, 3, 9], fov: 55 },
	people_eye: { pos: [P[0][0] + 6, 5.5, P[0][2] + 34], look: [P[0][0], 3, P[0][2] + 18], fov: 60 },
	cliff_sea: { pos: [-240, 12, 120], look: [-330, 12, 185], fov: 70 },
	garden_shed: { pos: [-60, 9, -128], look: [-60, 3, -112], fov: 75 },
	church_eye: { pos: [-30, 8, -205], look: [10, 12, -240], fov: 65 },
	fields_low: { pos: [150, 6, -150], look: [60, 0, -240], fov: 65 },
	seawall_grime: { pos: [-360, 3, 85], look: [-400, -2, 66], fov: 65 },
	station_eye: { pos: [420, 6, 10], look: [445, 8, 46], fov: 70 },
	chippy_wall: { pos: [32, 6, -12], look: [44, 5, -28], fov: 70 },
	plot_lawn: { pos: [132, 14, 6], look: [132, 0, -18], fov: 70 },
	fields_air: { pos: [100, 90, -120], look: [60, 0, -230], fov: 60 },
};

const html = `<!doctype html><html><head><style>html,body{margin:0;background:#000}</style>
<script type="importmap">{"imports":{"three":"http://local/three.module.js"}}</script>
</head><body><script type="module">
import * as THREE from "three";
const world = window.WORLD, images = window.IMAGES, PBR = window.PBR;
const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
renderer.setSize(${W}, ${H});
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
renderer.outputColorSpace = THREE.SRGBColorSpace;
document.body.appendChild(renderer.domElement);
const scene = new THREE.Scene();
scene.background = new THREE.Color(0x9fd4f5);
scene.fog = new THREE.Fog(0xcfe6f7, 220, 900);
const hex = (h) => new THREE.Color("#" + h);

// light: sun from the clock time, plus sky/ground fill
const hemi = new THREE.HemisphereLight(0xdbeeff, 0xc9b48a, 1.25);
scene.add(hemi);
const sun = new THREE.DirectionalLight(0xfff1dc, 2.4);
const t = (world.lighting.clock - 6) / 12 * Math.PI;
sun.position.set(-Math.cos(t) * 300, Math.sin(t) * 300 + 40, -160);
sun.castShadow = true;
sun.shadow.mapSize.set(4096, 4096);
const sc = sun.shadow.camera; sc.left = -380; sc.right = 380; sc.top = 380; sc.bottom = -380; sc.far = 1200;
sun.shadow.bias = -0.0005;
scene.add(sun);

const loader = new THREE.TextureLoader();
const texCache = {};
function tex(id, ru, rv) {
	const src = images[id];
	if (!src) return null;
	const t = loader.load(src);
	t.colorSpace = THREE.SRGBColorSpace;
	t.wrapS = t.wrapT = THREE.RepeatWrapping;
	t.repeat.set(ru, rv);
	t.anisotropy = 8;
	return t;
}
// Signs: draw the words in the sign's own typeface (loaded below), with its
// outline, shading, glow, pinstripe border or chalk tilt, at the face's shape.
const FONTS = { Merriweather: "Merriweather", LuckiestGuy: "LuckiestGuy", Michroma: "Michroma", PermanentMarker: "PermanentMarker", Oswald: "Oswald", FredokaOne: "FredokaOne", GothamSSm: "Montserrat" };
const signs = [];
function drawSign(c, text, fg, bg, family, fx) {
	const g = c.getContext("2d"), W = c.width, H = c.height;
	g.clearRect(0, 0, W, H);
	if (bg) { g.fillStyle = "#" + bg; g.fillRect(0, 0, W, H); }
	const face = FONTS[family] || "sans-serif";
	const weight = family === "GothamSSm" || family === "Oswald" ? "900 " : family === "Merriweather" ? "700 " : "";
	const lines = String(text).split("\\n");
	const pad = 0.1;
	let size = H * (1 - 2.4 * pad) / lines.length;
	const fit = () => { g.font = weight + size + "px " + face; return Math.max(...lines.map((l) => g.measureText(l).width)); };
	while (fit() > W * (1 - 2 * pad) && size > 6) size *= 0.95;
	if (fx.includes("b") && W > 60) {
		const inset = Math.min(W, H) * 0.08;
		g.strokeStyle = "#" + fg; g.globalAlpha = 0.75; g.lineWidth = Math.max(2, H * 0.018);
		g.beginPath(); g.roundRect(inset, inset, W - 2 * inset, H - 2 * inset, inset * 0.6); g.stroke(); g.globalAlpha = 1;
	}
	g.save(); g.translate(W / 2, H / 2);
	if (fx.includes("t")) g.rotate(-2 * Math.PI / 180);
	g.textAlign = "center"; g.textBaseline = "middle"; g.lineJoin = "round";
	const lh = size * 1.05, y0 = -((lines.length - 1) * lh) / 2;
	const col = new THREE.Color("#" + fg), dark = col.clone().lerp(new THREE.Color(0, 0, 0), 0.8);
	lines.forEach((l, i) => {
		const y = y0 + i * lh;
		if (fx.includes("s")) { g.fillStyle = "rgba(0,0,0,0.4)"; g.fillText(l, size * 0.04, y + size * 0.04); }
		if (fx.includes("g")) { g.shadowColor = "#" + fg; g.shadowBlur = size * 0.35; }
		if (fx.includes("o")) { g.strokeStyle = "#" + dark.getHexString(); g.lineWidth = Math.max(2, size * 0.09); g.strokeText(l, 0, y); }
		if (fx.includes("s")) {
			const grad = g.createLinearGradient(0, y - size / 2, 0, y + size / 2);
			grad.addColorStop(0, "#" + fg); grad.addColorStop(1, "#" + col.clone().multiplyScalar(0.78).getHexString());
			g.fillStyle = grad;
		} else g.fillStyle = "#" + fg;
		g.fillText(l, 0, y);
		g.shadowBlur = 0;
	});
	g.restore();
}
function textTexture(text, fg, bg, family, fx, aspect) {
	const c = document.createElement("canvas");
	const a = Math.max(0.25, Math.min(8, aspect || 2));
	c.width = Math.round(a >= 1 ? 1024 : 1024 * a); c.height = Math.round(a >= 1 ? 1024 / a : 1024);
	drawSign(c, text, fg, bg, family || "", fx || "");
	const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
	signs.push(() => { drawSign(c, text, fg, bg, family || "", fx || ""); t.needsUpdate = true; });
	return t;
}

const pbrTex = {};
function pbrMap(id, srgb) {
	if (!pbrTex[id]) {
		const t = loader.load(images[id]);
		if (srgb) t.colorSpace = THREE.SRGBColorSpace;
		t.wrapS = t.wrapT = THREE.RepeatWrapping;
		t.anisotropy = 8;
		pbrTex[id] = t;
	}
	return pbrTex[id];
}
function pbrOf(p) {
	if (p.m === "Glass" || p.m === "Neon") return null;
	return (p.mv && PBR[p.mv]) || (!p.mv && PBR[p.m]) || null;
}
// Box-projected UVs in studs / studsPerTile, per triangle, so every face of
// a box or wedge tiles at the right size (like Roblox does).
function studUV(geo, s, studs) {
	const g = geo.index ? geo.toNonIndexed() : geo.clone();
	const pos = g.attributes.position;
	const uv = new Float32Array(pos.count * 2);
	const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), n = new THREE.Vector3();
	for (let i = 0; i < pos.count; i += 3) {
		a.fromBufferAttribute(pos, i).multiply(new THREE.Vector3(s[0], s[1], s[2]));
		b.fromBufferAttribute(pos, i + 1).multiply(new THREE.Vector3(s[0], s[1], s[2]));
		c.fromBufferAttribute(pos, i + 2).multiply(new THREE.Vector3(s[0], s[1], s[2]));
		n.subVectors(b, a).cross(new THREE.Vector3().subVectors(c, a));
		const ax = Math.abs(n.x), ay = Math.abs(n.y), az = Math.abs(n.z);
		for (let k = 0; k < 3; k++) {
			const v = [a, b, c][k];
			let u, w;
			if (ax >= ay && ax >= az) { u = v.z; w = v.y; } else if (ay >= az) { u = v.x; w = v.z; } else { u = v.x; w = v.y; }
			uv[(i + k) * 2] = u / studs; uv[(i + k) * 2 + 1] = w / studs;
		}
	}
	g.setAttribute("uv", new THREE.BufferAttribute(uv, 2));
	g.computeVertexNormals();
	return g;
}

function baseMaterial(p) {
	const colour = hex(p.col);
	const set = pbrOf(p);
	if (set) {
		const m = new THREE.MeshStandardMaterial({ color: colour, map: pbrMap(set.c, true), normalMap: pbrMap(set.n), roughnessMap: pbrMap(set.r), roughness: 1, metalness: p.m === "Metal" ? 0.3 : 0 });
		if (p.t > 0) { m.transparent = true; m.opacity = 1 - p.t; }
		return m;
	}
	const opts = { color: colour, roughness: 0.82, metalness: 0 };
	if (p.m === "Neon") return new THREE.MeshBasicMaterial({ color: colour.clone().multiplyScalar(1.6) });
	if (p.m === "Metal" || p.m === "DiamondPlate" || p.m === "CorrodedMetal") { opts.metalness = 0.55; opts.roughness = 0.45; }
	if (p.m === "SmoothPlastic") opts.roughness = 0.6;
	if (p.m === "Glass" || p.m === "ForceField") { opts.transparent = true; opts.opacity = 0.45; opts.roughness = 0.1; }
	if (p.t > 0) { opts.transparent = true; opts.opacity = Math.min(opts.opacity ?? 1, 1 - p.t); }
	return new THREE.MeshStandardMaterial(opts);
}

// Roblox faces -> BoxGeometry material slots (px nx py ny pz nz); Front is -Z
const FACE = { Right: 0, Left: 1, Top: 2, Bottom: 3, Back: 4, Front: 5 };
function faceDims(face, s) {
	if (face === "Right" || face === "Left") return [s[2], s[1]];
	if (face === "Top" || face === "Bottom") return [s[0], s[2]];
	return [s[0], s[1]];
}

function wedgeGeometry() {
	// Roblox wedge: slope rises from the front-bottom edge to the back-top edge
	const g = new THREE.BufferGeometry();
	const v = [
		-0.5, -0.5, -0.5, 0.5, -0.5, -0.5, 0.5, -0.5, 0.5, -0.5, -0.5, 0.5, // bottom
		-0.5, 0.5, 0.5, 0.5, 0.5, 0.5, // top back edge
	];
	const idx = [0, 1, 2, 0, 2, 3, /*back*/ 3, 5, 4, 3, 2, 5, /*slope*/ 0, 5, 1, 0, 4, 5, /*sides*/ 0, 3, 4, 1, 5, 2]; // wound to face outwards
	g.setAttribute("position", new THREE.Float32BufferAttribute(v, 3));
	g.setIndex(idx); g.computeVertexNormals();
	return g;
}
const WEDGE = wedgeGeometry();

for (const p of world.parts) {
	const s = p.s;
	let geo, scale = [s[0], s[1], s[2]];
	let mats = baseMaterial(p);
	let overlays = [];
	if (p.mesh === "Sphere" || p.sh === "ball") {
		geo = new THREE.SphereGeometry(0.5, 24, 16);
		if (p.ms) scale = [s[0] * p.ms[0], s[1] * p.ms[1], s[2] * p.ms[2]];
		else if (p.sh === "ball") { const m = Math.min(s[0], s[1], s[2]); scale = [m, m, m]; } // Roblox: balls are always round
	} else if (p.sh === "cyl" || p.mesh === "Cylinder") {
		geo = new THREE.CylinderGeometry(0.5, 0.5, 1, 24);
		geo.rotateZ(Math.PI / 2); // Roblox cylinders run along X
	} else if (p.sh === "wedge" || p.mesh === "Wedge") {
		geo = WEDGE;
	} else {
		geo = new THREE.BoxGeometry(1, 1, 1);
		if (p.tx || p.sg) {
			const base = mats;

			mats = [base, base, base, base, base, base];
			for (const tx of p.tx || []) {
				const [face, id, colour, transp, su, sv] = tx;
				const slot = FACE[face]; if (slot === undefined) continue;
				const [fu, fv] = faceDims(face, s);
				const map = su ? tex(id, fu / su, fv / sv) : tex(id, 1, 1);
				if (!map) continue;
				if (su && transp > 0.2) {
					// a see-through texture laid over another (weathering)
					const o = new THREE.MeshLambertMaterial({ map, color: hex(colour), transparent: true, opacity: 1 - transp, depthWrite: false });
					overlays.push([slot, o]);
					continue;
				}
				const m = base.clone(); m.map = map; m.normalMap = null; m.roughnessMap = null; m.userData.tex = true;
				m.color = hex(colour).multiply(su ? hex(p.col).lerp(new THREE.Color(1, 1, 1), 0.55) : new THREE.Color(1, 1, 1));
				if (!su) { m.transparent = true; m.alphaTest = 0.05; }
				mats[slot] = m;
			}
			if (p.sg) {
				const [face, text, fg, bg, family, fx] = p.sg;
				const slot = FACE[face];
				const aspect = face === "Left" || face === "Right" ? p.s[2] / p.s[1] : face === "Top" || face === "Bottom" ? p.s[0] / p.s[2] : p.s[0] / p.s[1];
				if (slot !== undefined) { const m = base.clone(); m.map = textTexture(text, fg, bg || p.col, family, fx, aspect); m.color = new THREE.Color(1, 1, 1); if ((fx || "").includes("g")) { m.emissive = new THREE.Color(1, 1, 1); m.emissiveMap = m.map; m.emissiveIntensity = 0.6; } m.userData.tex = true; mats[slot] = m; }
			}
		}
	}
	const pset = pbrOf(p);
	if (pset && (geo === WEDGE || geo.type === "BoxGeometry")) {
		// non-indexed: one material for every face (texture overlays drop to
		// the overlay layer so they still show on top)
		if (Array.isArray(mats)) {
			for (let k = 0; k < 6; k++) if (mats[k].userData.tex) overlays.push([k, mats[k]]);
			mats = baseMaterial(p);
		}
		geo = studUV(geo, s, pset.studs);
	}
	const mesh = new THREE.Mesh(geo, mats);
	const c = p.c;
	const x = new THREE.Vector3(c[3], c[4], c[5]), y = new THREE.Vector3(c[6], c[7], c[8]);
	const z = new THREE.Vector3().crossVectors(x, y);
	mesh.matrixAutoUpdate = false;
	const m4 = new THREE.Matrix4().makeBasis(x, y, z);
	m4.scale(new THREE.Vector3(scale[0], scale[1], scale[2]));
	m4.setPosition(c[0], c[1], c[2]);
	mesh.matrix.copy(m4);
	const big = s[0] * s[1] * s[2];
	mesh.castShadow = p.m !== "Neon" && p.t < 0.5 && big < 20000;
	mesh.receiveShadow = true;
	scene.add(mesh);
	if (overlays.length) {
		const hide = new THREE.MeshBasicMaterial({ visible: false });
		const om = [hide, hide, hide, hide, hide, hide];
		for (const [slot, o] of overlays) om[slot] = o;
		const over = new THREE.Mesh(geo.groups && geo.groups.length ? geo : new THREE.BoxGeometry(1, 1, 1), om);
		over.matrixAutoUpdate = false;
		const m5 = m4.clone().scale(new THREE.Vector3(1.002, 1.002, 1.002));
		over.matrix.copy(m5);
		scene.add(over);
	}
	if (p.li) {
		const l = new THREE.PointLight(hex(p.li[0]), p.li[1] * 0.6, p.li[2]);
		l.position.set(c[0], c[1], c[2]);
		scene.add(l);
	}
}
// terrain water
const water = new THREE.Mesh(new THREE.PlaneGeometry(1800, 500), new THREE.MeshStandardMaterial({ color: hex(world.lighting.water), roughness: 0.15, metalness: 0.1, transparent: true, opacity: 0.82 }));
water.rotation.x = -Math.PI / 2; water.position.set(0, -2.7, 290); water.receiveShadow = true;
scene.add(water);

const camera = new THREE.PerspectiveCamera(60, ${W} / ${H}, 0.5, 3000);
window.shoot = (v) => {
	camera.fov = v.fov; camera.updateProjectionMatrix();
	camera.position.set(...v.pos); camera.lookAt(...v.look);
	renderer.render(scene, camera);
	return renderer.domElement.toDataURL("image/png");
};
Promise.all(Object.entries(window.FONTDATA || {}).map(([name, url]) => new FontFace(name, "url(" + url + ")").load().then((f) => document.fonts.add(f)).catch(() => {}))).then(() => { signs.forEach((r) => r()); window.ready = true; });
</script></body></html>`;

(async () => {
	const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
	const page = await browser.newPage({ viewport: { width: +W, height: +H } });
	page.on("console", (m) => { if (m.type() === "error") console.log("page:", m.text()); });
	page.on("pageerror", (e) => console.log("page error:", e.message));
	// sign typefaces (optional): FONTS_DIR holds merri.ttf, luckiest.woff2, ...
	const fontData = {};
	const fontsDir = process.env.FONTS_DIR;
	if (fontsDir) {
		for (const [name, file, kind] of [["Merriweather", "merri.ttf", "ttf"], ["LuckiestGuy", "luckiest.woff2", "woff2"], ["Michroma", "michroma.ttf", "ttf"], ["PermanentMarker", "marker.ttf", "ttf"], ["Oswald", "oswald.ttf", "ttf"], ["FredokaOne", "fredoka.woff2", "woff2"], ["Montserrat", "montserrat.woff2", "woff2"]]) {
			const f = path.join(fontsDir, file);
			if (fs.existsSync(f)) fontData[name] = "data:font/" + kind + ";base64," + fs.readFileSync(f).toString("base64");
		}
	}
	await page.addInitScript(([w, i, b, f]) => { window.WORLD = w; window.IMAGES = i; window.PBR = b; window.FONTDATA = f; }, [world, images, PBR, fontData]);
	// module scripts can't load from file://, so serve both files from memory
	const threeJs = fs.readFileSync(path.join(threeDir, "node_modules/three/build/three.module.js"));
	await page.route("http://local/**", (route) => {
		const url = route.request().url();
		if (url.endsWith("three.module.js")) return route.fulfill({ body: threeJs, contentType: "text/javascript" });
		return route.fulfill({ body: html, contentType: "text/html" });
	});
	await page.goto("http://local/world.html");
	await page.waitForFunction(() => window.ready === true, null, { timeout: 120000 });
	await page.waitForTimeout(1500); // textures
	const only = process.env.VIEWS ? process.env.VIEWS.split(",") : Object.keys(VIEWS);
	for (const name of only) {
		const data = await page.evaluate((v) => window.shoot(v), VIEWS[name]);
		fs.writeFileSync(path.join(outDir, name + ".png"), Buffer.from(data.split(",")[1], "base64"));
		console.log("wrote", name);
	}
	await browser.close();
})();
