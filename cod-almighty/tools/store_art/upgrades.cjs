// Draws a picture for every upgrade (art/upgrades/<id>.png, 256x256) and the
// loading screen (art/store/loading.png). All original, simple flat art.
// Needs lucky.ttf and fredoka.ttf next to this file (see render.cjs).
// Run: NODE_PATH=$(npm root -g) node upgrades.cjs
const { chromium } = require("playwright");
const path = require("path");
const fs = require("fs");
const P = require("./parts.cjs");
const dir = __dirname;
const OUT = path.join(dir, "../../art/upgrades");
fs.mkdirSync(OUT, { recursive: true });

const INK = "#3a2a1a";
const s = (w = 6) => `stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;

function fryer(colour, extra = "") {
	return `<rect x="-70" y="-30" width="140" height="100" rx="10" fill="${colour}" ${s()}/>
<rect x="-58" y="-44" width="116" height="20" rx="4" fill="#ffc83c" ${s(5)}/>
<rect x="-30" y="-80" width="60" height="40" rx="6" fill="none" ${s(7)}/>
<path d="M-40,-60 q10,-20 0,-40 M0,-64 q10,-20 0,-40 M40,-60 q10,-20 0,-40" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity="0.9"/>
<rect x="-50" y="0" width="100" height="10" rx="4" fill="#00000033"/>${extra}`;
}

function sparkle(x, y, r, c = "#fff59a") {
	return `<path d="M${x},${y - r} L${x + r * 0.25},${y - r * 0.25} L${x + r},${y} L${x + r * 0.25},${y + r * 0.25} L${x},${y + r} L${x - r * 0.25},${y + r * 0.25} L${x - r},${y} L${x - r * 0.25},${y - r * 0.25} Z" fill="${c}" ${s(3)}/>`;
}

function person(shirt, hat = true) {
	return `<rect x="-70" y="20" width="140" height="90" rx="22" fill="${shirt}" ${s()}/>
<rect x="-26" y="30" width="52" height="80" fill="#fff" ${s(4)}/>
<rect x="-42" y="-62" width="84" height="80" rx="26" fill="#f2c9a0" ${s()}/>
${hat ? `<rect x="-40" y="-82" width="80" height="26" rx="4" fill="#fff" ${s(5)}/><ellipse cx="0" cy="-96" rx="52" ry="26" fill="#fff" ${s(5)}/>` : ""}`;
}

function building(kind) {
	if (kind === "kiosk")
		return `<rect x="-80" y="-40" width="160" height="110" fill="#fff" ${s()}/><rect x="-88" y="-56" width="176" height="18" fill="#3c8fdc" ${s()}/>
${[0, 1, 2, 3, 4, 5, 6, 7].map((i) => `<rect x="${-80 + i * 20}" y="-36" width="20" height="26" fill="${i % 2 ? "#fff" : "#e8463c"}" ${s(3)}/>`).join("")}
<rect x="-60" y="-6" width="120" height="40" fill="#5a3c28" ${s(4)}/><rect x="-66" y="32" width="132" height="10" fill="#c8874a" ${s(4)}/>`;
	return `<rect x="-86" y="-70" width="172" height="140" fill="#b5462f" ${s()}/><rect x="-92" y="-82" width="184" height="16" fill="#f4efe2" ${s()}/>
<rect x="-66" y="-60" width="132" height="26" rx="4" fill="#17407a" ${s(4)}/><text x="0" y="-40" text-anchor="middle" style="font-family:Lucky;font-size:20px" fill="#ffd23a">FISH &amp; CHIPS</text>
${[0, 1, 2, 3, 4, 5, 6, 7].map((i) => `<rect x="${-80 + i * 20}" y="-28" width="20" height="24" fill="${i % 2 ? "#fff" : "#1d4fa8"}" ${s(3)}/>`).join("")}
<rect x="-70" y="0" width="80" height="50" fill="#a8e4ff" ${s(4)}/><rect x="22" y="0" width="44" height="70" fill="#0f2c55" ${s(4)}/>`;
}

function fishShape(fill, stroke = INK, scale = 1) {
	return `<g transform="scale(${scale})"><path d="M-80,0 C-60,-45 20,-50 45,-15 L80,-45 L80,45 L45,15 C20,50 -60,45 -80,0 Z" fill="${fill}" stroke="${stroke}" stroke-width="7" stroke-linejoin="round"/>
<circle cx="-50" cy="-8" r="8" fill="${stroke === INK ? "#fff" : stroke}" stroke="${stroke}" stroke-width="3"/></g>`;
}

const ICONS = {
	fryer1: () => fryer("#9aa0a8"),
	fryer2: () => fryer("#ff7aa8", sparkle(-80, -70, 20) + sparkle(78, -86, 16) + sparkle(84, 40, 14)),
	fryer3: () => `<g transform="translate(-44,10) scale(0.7)">${fryer("#c0c6cf")}</g><g transform="translate(46,10) scale(0.7)">${fryer("#c0c6cf")}</g>`,
	fryer4: () => fryer("#e8463c", `<path d="M10,-6 L-14,40 L4,40 L-8,70 L24,22 L6,22 L18,-6 Z" fill="#ffd23a" ${s(4)}/>`),
	megafryer: () => `<g transform="scale(1.2)">${fryer("#2c2c38", sparkle(-70, -70, 16) + sparkle(70, -70, 16))}</g>`,
	range: () => `<rect x="-90" y="-20" width="180" height="90" rx="8" fill="#c0c6cf" ${s()}/>${[-55, 0, 55].map((x) => `<rect x="${x - 22}" y="-34" width="44" height="20" fill="#ffc83c" ${s(4)}/><path d="M${x},-44 q10,-18 0,-36" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>`).join("")}<circle cx="-60" cy="30" r="10" fill="#555" ${s(3)}/><circle cx="-30" cy="30" r="10" fill="#555" ${s(3)}/>`,
	shakers: () => `<rect x="-70" y="-50" width="56" height="120" rx="14" fill="#fff" ${s()}/><rect x="-66" y="-76" width="48" height="30" rx="8" fill="#c0c6cf" ${s()}/><text x="-42" y="20" text-anchor="middle" style="font-family:Lucky;font-size:44px" fill="#3c8fdc">S</text>
<path d="M20,70 L20,-10 Q20,-40 40,-50 L40,-80 L64,-80 L64,-50 Q84,-40 84,-10 L84,70 Z" fill="#8a4a20" ${s()}/><rect x="28" y="0" width="48" height="40" fill="#f4efe2" ${s(3)}/>`,
	cod: () => `<g transform="scale(0.62)">${P.cod().replace(/<g transform="translate\(-62,-66\)[\s\S]*?<\/g>/, "")}</g>`,
	vansign: () => `<rect x="-100" y="-40" width="200" height="80" rx="10" fill="#1e5aaa" ${s()}/><text x="0" y="16" text-anchor="middle" style="font-family:Lucky;font-size:46px" fill="#ffe65a">COD!</text><path d="M60,40 l20,50" ${s(8)}/><path d="M-60,40 l-20,50" ${s(8)}/>`,
	sausage: () => `<g transform="rotate(-25)"><rect x="-90" y="-26" width="180" height="52" rx="26" fill="#be5f3c" ${s()}/><path d="M-50,-10 q20,10 40,0 M10,-10 q20,10 40,0" fill="none" stroke="#e8946a" stroke-width="6" stroke-linecap="round"/></g>`,
	deckchairs: () => `<path d="M-60,70 L-20,-70 M60,70 L20,-70" ${s(10)}/><path d="M-40,-60 L40,-60 L60,40 L-60,40 Z" fill="#fff" ${s()}/>${[0, 1, 2].map((i) => `<path d="M${-36 + i * 28},-60 L${-20 + i * 28},-60 L${-12 + i * 36},40 L${-36 + i * 36},40 Z" fill="${["#e8463c", "#3c8fdc", "#5ad15a"][i]}"/>`).join("")}`,
	dave: () => person("#3ca0dc"),
	pat: () => person("#e65a96"),
	barry: () => person("#f4f4f4"),
	priya: () => person("#2c2c2c", false) + `<rect x="-20" y="22" width="40" height="14" fill="#e8463c" ${s(3)}/>`,
	bunting: () => `<path d="M-110,-50 Q0,0 110,-50" fill="none" ${s(5)}/>${[-80, -40, 0, 40, 80].map((x, i) => {
		const y = -50 + 50 * (1 - (x / 110) ** 2) - 6;
		return `<path d="M${x - 18},${y} L${x + 18},${y} L${x},${y + 50} Z" fill="${["#ff5a5a", "#ffd23a", "#3ab0ff", "#5ad15a", "#b46cff"][i]}" ${s(4)}/>`;
	}).join("")}`,
	kiosk: () => building("kiosk"),
	shop: () => building("shop"),
	peas: () => `<path d="M-80,-10 L80,-10 Q76,70 0,74 Q-76,70 -80,-10 Z" fill="#f4efe2" ${s()}/><ellipse cx="0" cy="-10" rx="80" ry="22" fill="#6ec23c" ${s()}/>${[-40, -10, 20, 45, -25, 5].map((x, i) => `<circle cx="${x}" cy="${-14 + (i % 2) * 8}" r="7" fill="#9ae05a"/>`).join("")}`,
	curry: () => `<path d="M-70,-20 L70,-20 L60,70 L-60,70 Z" fill="#e0e0e0" ${s()}/><ellipse cx="0" cy="-20" rx="70" ry="18" fill="#e69a1e" ${s()}/><path d="M-20,-30 q10,-30 0,-50 M20,-30 q10,-30 0,-50" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>`,
	neonsign: () => `<rect x="-110" y="-70" width="220" height="140" rx="16" fill="#1a1530" ${s()}/><g filter="url(#glow)">${fishShape("none", "#50e6ff", 0.9)}</g>`,
	benches: () => `<rect x="-100" y="-30" width="200" height="22" rx="4" fill="#c8874a" ${s()}/><rect x="-100" y="20" width="200" height="16" rx="4" fill="#c8874a" ${s()}/><path d="M-70,-8 L-90,70 M70,-8 L90,70 M-50,-8 L-30,70 M50,-8 L30,70" ${s(9)}/>`,
	umbrellas: () => `<path d="M0,-60 L0,90" ${s(8)}/><path d="M-100,0 Q0,-120 100,0 Z" fill="#ff5a5a" ${s()}/><path d="M-34,0 Q0,-120 34,0 Z" fill="#fff" ${s(4)}/>`,
	eggs: () => `<rect x="-60" y="-50" width="120" height="130" rx="20" fill="#dff2c8aa" ${s()}/><rect x="-64" y="-74" width="128" height="28" rx="6" fill="#c0c6cf" ${s()}/>${[[-24, 40], [24, 40], [0, 0], [-24, -30], [24, -30]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="18" ry="24" fill="#fbf5e6" ${s(3)}/>`).join("")}`,
	baskets: () => `<path d="M-60,-90 L0,-20 L60,-90" fill="none" ${s(5)}/><path d="M-80,-20 L80,-20 Q70,60 0,64 Q-70,60 -80,-20 Z" fill="#8a5a30" ${s()}/>${[[-60, -30], [-30, -44], [0, -36], [30, -46], [60, -30]].map(([x, y], i) => `<circle cx="${x}" cy="${y}" r="18" fill="${i % 2 ? "#ffd23a" : "#ff64a0"}" ${s(4)}/>`).join("")}<path d="M-60,20 q-20,30 -10,60 M60,20 q20,30 10,60" fill="none" stroke="#3c9a3c" stroke-width="10" stroke-linecap="round"/>`,
	pebbles: () => [[-60, 30, 40], [10, 40, 50], [70, 20, 34], [-20, -30, 36], [50, -40, 30], [-80, -40, 26]].map(([x, y, r], i) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${r * 0.7}" fill="${["#b4b4b0", "#9a9a96", "#c8c4bc"][i % 3]}" ${s(5)}/>`).join(""),
	gravy: () => `<path d="M-80,10 Q-80,70 0,70 Q70,70 80,10 L110,-20 L60,-10 Z" fill="#fff" ${s()}/><path d="M-80,10 L60,-10 Q0,20 -80,10 Z" fill="#784628" ${s(5)}/><path d="M-90,10 q-30,0 -26,30 q4,20 26,16" fill="none" ${s(8)}/><path d="M100,-16 q10,20 4,50" fill="none" stroke="#784628" stroke-width="12" stroke-linecap="round"/>`,
	booths: () => `<rect x="-100" y="-60" width="60" height="130" rx="12" fill="#dc323c" ${s()}/><rect x="40" y="-60" width="60" height="130" rx="12" fill="#dc323c" ${s()}/><rect x="-46" y="0" width="92" height="16" fill="#fff" ${s()}/><path d="M0,16 L0,70" ${s(8)}/>`,
	statue: () => `<rect x="-60" y="40" width="120" height="50" fill="#d0d0d4" ${s()}/><g transform="translate(0,-20) rotate(-80)">${fishShape("#a0aab4")}</g>`,
	lights: () => `<path d="M-120,-40 Q0,40 120,-40" fill="none" ${s(5)}/>${[-90, -50, -10, 30, 70].map((x, i) => {
		const y = -40 + 80 * (1 - ((x + 10) / 120) ** 2) * 0.5 + 10;
		return `<g filter="url(#glow)"><ellipse cx="${x + 10}" cy="${y + 18}" rx="14" ry="20" fill="${["#ffd23a", "#ff78a0", "#78dcff", "#fff"][i % 4]}" ${s(3)}/></g>`;
	}).join("")}`,
	floor: () => `<g transform="skewX(-20) scale(1,0.7)">${[0, 1, 2, 3].map((r) => [0, 1, 2, 3].map((c) => `<rect x="${-80 + c * 40}" y="${-80 + r * 40}" width="40" height="40" fill="${(r + c) % 2 ? "#222" : "#fff"}" ${s(3)}/>`).join("")).join("")}</g>`,
	jukebox: () => `<path d="M-60,90 L-60,-20 Q-60,-90 0,-90 Q60,-90 60,-20 L60,90 Z" fill="#c83c8c" ${s()}/><path d="M-40,-20 Q-40,-66 0,-66 Q40,-66 40,-20 Z" fill="#ffd23a" ${s(5)}/><rect x="-40" y="0" width="80" height="40" fill="#1a1530" ${s(4)}/><text x="70" y="-50" style="font-family:Fredoka;font-size:44px" fill="#fff" stroke="${INK}" stroke-width="3">♪</text>`,
	display: () => `<rect x="-90" y="10" width="180" height="70" fill="#c0c6cf" ${s()}/><rect x="-90" y="-60" width="180" height="70" fill="#c8f0ff99" ${s()}/><g transform="translate(-6,-24) scale(0.6)">${fishShape("#f4a62a")}</g>`,
	tubs: () => `<path d="M-70,-10 L70,-10 L58,80 L-58,80 Z" fill="#8a5a30" ${s()}/><path d="M-66,20 L66,20 M-60,60 L60,60" ${s(7)}/><ellipse cx="0" cy="-30" rx="70" ry="34" fill="#3c9a3c" ${s()}/>${[[-40, -40], [-10, -54], [22, -44], [48, -30], [0, -22], [-30, -18]].map(([x, y], i) => `<circle cx="${x}" cy="${y}" r="13" fill="${["#ff64a0", "#ffd23a", "#b46cff", "#fff"][i % 4]}" ${s(3)}/>`).join("")}`,
	borders: () => `<rect x="-110" y="30" width="220" height="34" rx="6" fill="#6a4a2e" ${s()}/>${[-80, -20, 40, 95].map((x, i) => `<ellipse cx="${x}" cy="10" rx="32" ry="30" fill="#3c9a3c" ${s(5)}/>`).join("")}${[[-50, -16], [10, -20], [68, -14], [-50, 0], [10, 2], [68, 4]].map(([x, y], i) => `<circle cx="${x}" cy="${y}" r="12" fill="${["#ff64a0", "#ffd23a", "#b46cff"][i % 3]}" ${s(3)}/>`).join("")}`,
	palms: () => `<g transform="translate(0,18) scale(0.8)"><rect x="-50" y="50" width="100" height="40" rx="6" fill="#b45a3c" ${s()}/><path d="M0,50 Q-6,0 4,-50" fill="none" stroke="#7a6248" stroke-width="16" stroke-linecap="round"/><path d="M0,50 Q-6,0 4,-50" fill="none" ${s(5)}/>${[-150, -120, -90, -60, -30, 0, 30].map((a) => `<path d="M4,-50 l${Math.round(80 * Math.cos((a * Math.PI) / 180))},${Math.round(80 * Math.sin((a * Math.PI) / 180))}" stroke="#4c8c34" stroke-width="12" stroke-linecap="round"/>`).join("")}</g>`,
	patio: () => `<g transform="skewX(-18) scale(1,0.55) translate(14,90)">${[0, 1, 2].map((r) => [0, 1, 2, 3].map((c) => `<rect x="${-100 + c * 50}" y="${-60 + r * 50}" width="50" height="50" fill="${(r + c) % 2 ? "#d8ccb4" : "#c4b89e"}" ${s(4)}/>`).join("")).join("")}</g><ellipse cx="0" cy="-40" rx="60" ry="16" fill="#c8874a" ${s()}/><path d="M0,-30 L0,50 M-30,60 L30,60" ${s(9)}/>`,
	fountain: () => `<ellipse cx="0" cy="60" rx="100" ry="28" fill="#d8d4c8" ${s()}/><ellipse cx="0" cy="54" rx="84" ry="18" fill="#5ab4dc"/><rect x="-14" y="-10" width="28" height="64" fill="#d8d4c8" ${s(5)}/><ellipse cx="0" cy="-10" rx="50" ry="14" fill="#d8d4c8" ${s()}/><path d="M-6,-30 q-40,-60 -70,10 M6,-30 q40,-60 70,10" fill="none" stroke="#9ad8f4" stroke-width="8" stroke-linecap="round"/><g transform="translate(0,-48) rotate(-70) scale(0.35)">${fishShape("#c8963c")}</g>`,
	goldsign: () => `<rect x="-110" y="0" width="220" height="70" rx="10" fill="#281e0a" ${s()}/><text x="0" y="48" text-anchor="middle" style="font-family:Lucky;font-size:34px" fill="#ffd23a">COD ALMIGHTY</text><g transform="translate(0,-40)" filter="url(#glow)">${fishShape("#ffd23a", "#8a5a00", 0.7)}</g>`,
};

const STAGE = {};
for (const id of ["fryer1", "shakers", "cod", "vansign", "sausage", "deckchairs", "fryer2", "dave", "bunting", "kiosk"]) STAGE[id] = ["#ffe9a8", "#f4b844"];
for (const id of ["peas", "fryer3", "curry", "neonsign", "benches", "pat", "umbrellas", "eggs", "fryer4", "baskets", "pebbles", "shop", "tubs", "borders"]) STAGE[id] = ["#c4ecff", "#58b4ea"];
for (const id of ["gravy", "range", "barry", "booths", "statue", "lights", "priya", "floor", "jukebox", "megafryer", "display", "goldsign", "palms", "patio", "fountain"]) STAGE[id] = ["#ffd6e4", "#ec6a98"];

function iconSvg(id) {
	const [a, b] = STAGE[id];
	return `<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="-128 -128 256 256">
${P.DEFS}
<defs><radialGradient id="bg"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></radialGradient>
<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>
<circle r="122" fill="url(#bg)" stroke="#fff" stroke-width="8"/>
<g filter="url(#shadow)">${ICONS[id]()}</g>
</svg>`;
}

function loadingSvg() {
	// a wide banner reusing the store art pieces
	return `<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="512" viewBox="0 0 1024 512">
${P.DEFS}
<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3aa6ea"/><stop offset="1" stop-color="#bdeeff"/></linearGradient></defs>
<rect width="1024" height="512" fill="url(#sky)"/>
${P.rays(512, 200, 20, 700, "#ffffff", 0.14)}
<rect y="380" width="1024" height="132" fill="#2bb3d9"/><rect y="440" width="1024" height="72" fill="#f0c674"/>
<g transform="translate(250,300) rotate(-6) scale(0.95)">${P.cod()}</g>
<g transform="translate(800,200) rotate(-12) scale(0.8)">${P.gull(true)}</g>
<g transform="translate(640,380) rotate(8) scale(0.8)">${P.chips()}</g>
${P.title("COD ALMIGHTY", 512, 120, 104)}
</svg>`;
}

const fonts = `<style>
@font-face { font-family: Lucky; src: url("file://${dir}/lucky.ttf"); }
@font-face { font-family: Fredoka; src: url("file://${dir}/fredoka.ttf"); }
html,body{margin:0;padding:0;overflow:hidden;background:transparent}
</style>`;

(async () => {
	const browser = await chromium.launch();
	const page = await browser.newPage();
	const ONLY = process.env.ONLY ? process.env.ONLY.split(",") : null;
	const jobs = Object.keys(ICONS).filter((id) => !ONLY || ONLY.includes(id)).map((id) => [path.join(OUT, id + ".png"), iconSvg(id), 256, 256, true]);
	if (!ONLY) jobs.push([path.join(dir, "../../art/store/loading.png"), loadingSvg(), 1024, 512, false]);
	for (const [file, svg, w, h, transparent] of jobs) {
		const html = path.join(dir, "_tmp.html");
		fs.writeFileSync(html, `<!doctype html><html><head>${fonts}</head><body>${svg}</body></html>`);
		await page.setViewportSize({ width: w, height: h });
		await page.goto("file://" + html);
		await page.evaluate(() => document.fonts.ready);
		await page.screenshot({ path: file, omitBackground: transparent });
	}
	fs.unlinkSync(path.join(dir, "_tmp.html"));
	await browser.close();
	console.log("drew", jobs.length);
})();
