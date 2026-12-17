// Renders art/store/icon.png (512x512) and thumbnail.png (1920x1080).
// Needs lucky.ttf (Luckiest Guy) and fredoka.ttf (Fredoka) from Google Fonts next to this file.
// Run: NODE_PATH=$(npm root -g) node render.cjs
const { chromium } = require("playwright");
const path = require("path");
const fs = require("fs");
const P = require("./parts.cjs");
const dir = __dirname;

const fonts = `<style>
@font-face { font-family: Lucky; src: url("file://${dir}/lucky.ttf"); }
@font-face { font-family: Fredoka; src: url("file://${dir}/fredoka.ttf"); }
html,body{margin:0;padding:0;overflow:hidden}
</style>`;

function sea(w, top, h) {
	let waves = "";
	for (let row = 0; row < 4; row++) {
		const y = top + 18 + row * (h / 4);
		let d = `M0,${y}`;
		for (let x = 0; x <= w; x += 60) d += ` q15,-8 30,0 q15,8 30,0`;
		waves += `<path d="${d}" fill="none" stroke="#ffffff" stroke-width="4" opacity="${0.45 - row * 0.08}"/>`;
	}
	return `<rect x="0" y="${top}" width="${w}" height="${h}" fill="url(#seaG)"/>${waves}`;
}

function cloud(x, y, s) {
	return `<g transform="translate(${x},${y}) scale(${s})" opacity="0.95">
  <ellipse cx="0" cy="0" rx="70" ry="30" fill="#fff"/><circle cx="-30" cy="-18" r="32" fill="#fff"/><circle cx="18" cy="-28" r="40" fill="#fff"/><circle cx="55" cy="-8" r="26" fill="#fff"/>
</g>`;
}

const skyDefs = `<defs>
<radialGradient id="skyG" cx="0.5" cy="0.35" r="0.8"><stop offset="0" stop-color="#bff0ff"/><stop offset="0.6" stop-color="#5cc4f2"/><stop offset="1" stop-color="#2b8fd6"/></radialGradient>
<linearGradient id="seaG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2bb3d9"/><stop offset="1" stop-color="#0f6fa8"/></linearGradient>
<linearGradient id="sandG" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe3a3"/><stop offset="1" stop-color="#f0c674"/></linearGradient>
<linearGradient id="skyLin" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3aa6ea"/><stop offset="1" stop-color="#bdeeff"/></linearGradient>
</defs>`;

function icon() {
	const S = 512;
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${S}" height="${S}" viewBox="0 0 ${S} ${S}">
${P.DEFS}${skyDefs}
<rect width="${S}" height="${S}" fill="url(#skyG)"/>
${P.rays(256, 200, 18, 520, "#ffffff", 0.16)}
${cloud(70, 70, 0.6)}${cloud(450, 300, 0.5)}
${sea(S, 330, 90)}
<rect x="0" y="410" width="${S}" height="102" fill="url(#sandG)"/>
<g transform="translate(250,215) rotate(-8) scale(1.12)">${P.cod()}</g>
<g transform="translate(405,92) rotate(-10) scale(0.62)">${P.gull(true)}</g>
${P.title("COD", 256, 405, 100)}
${P.title("ALMIGHTY", 256, 478, 70)}
</svg>`;
}

function brickRows(x, y, w, h) {
	let s = `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="#b5462f"/>`;
	for (let r = 0, yy = y; yy < y + h; r++, yy += 22) {
		s += `<line x1="${x}" y1="${yy}" x2="${x + w}" y2="${yy}" stroke="#8a2f1e" stroke-width="3"/>`;
		for (let xx = x + (r % 2 ? 22 : 0); xx < x + w; xx += 44) s += `<line x1="${xx}" y1="${yy}" x2="${xx}" y2="${Math.min(yy + 22, y + h)}" stroke="#8a2f1e" stroke-width="3"/>`;
	}
	return s;
}

// a blocky customer like the in-game ones (blank head)
function person(x, y, shirt, legs, s = 1) {
	return `<g transform="translate(${x},${y}) scale(${s})" filter="url(#shadow)">
  <rect x="-22" y="-40" width="18" height="44" rx="3" fill="${legs}"/><rect x="4" y="-40" width="18" height="44" rx="3" fill="${legs}"/>
  <rect x="-30" y="-100" width="60" height="62" rx="6" fill="${shirt}"/>
  <rect x="-46" y="-98" width="16" height="54" rx="5" fill="${shirt}"/><rect x="30" y="-98" width="16" height="54" rx="5" fill="${shirt}"/>
  <rect x="-46" y="-48" width="16" height="12" rx="4" fill="#f2c9a0"/><rect x="30" y="-48" width="16" height="12" rx="4" fill="#f2c9a0"/>
  <rect x="-22" y="-142" width="44" height="40" rx="14" fill="#f2c9a0"/>
</g>`;
}

function thumbnail() {
	const W = 1920, H = 1080;
	const awning = (() => {
		let s = "";
		for (let i = 0; i < 12; i++) s += `<path d="M${620 + i * 50},430 L${670 + i * 50},430 L${670 + i * 50},500 Q${645 + i * 50},520 ${620 + i * 50},500 Z" fill="${i % 2 ? "#ffffff" : "#1d4fa8"}" stroke="#123b66" stroke-width="3"/>`;
		return s;
	})();
	let bunting = "";
	for (let i = 0; i < 16; i++) {
		const cols = ["#ff4d4d", "#ffd23a", "#3ab0ff", "#5ad15a"];
		const bx = 560 + i * 46;
		const by = 277 + Math.sin(i / 15 * Math.PI) * 6;
		bunting += `<path d="M${bx},${by} L${bx + 36},${by + 2} L${bx + 18},${by + 26} Z" fill="${cols[i % 4]}" stroke="#123b66" stroke-width="2"/>`;
	}
	return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">
${P.DEFS}${skyDefs}
<rect width="${W}" height="${H}" fill="url(#skyLin)"/>
<circle cx="1700" cy="170" r="90" fill="#fff6b0"/>${P.rays(1700, 170, 20, 380, "#fff6b0", 0.18)}
${cloud(300, 150, 1.1)}${cloud(1100, 110, 0.9)}${cloud(1480, 330, 0.7)}
${sea(W, 560, 200)}
<rect x="0" y="760" width="${W}" height="320" fill="url(#sandG)"/>
<rect x="0" y="760" width="${W}" height="26" fill="#9aa7b2"/>
<!-- the chippy -->
<g filter="url(#shadow)">
  ${brickRows(580, 260, 640, 500)}
  <rect x="570" y="240" width="660" height="34" fill="#f4efe2" stroke="#123b66" stroke-width="4"/>
  <rect x="640" y="318" width="520" height="90" rx="12" fill="#123b66" stroke="#f4efe2" stroke-width="6"/>
  <text x="900" y="384" text-anchor="middle" style="font-family:Lucky; font-size:62px" fill="#ffd23a">FISH &amp; CHIPS</text>
  ${awning}
  <rect x="640" y="520" width="520" height="240" fill="#173f78"/>
  <rect x="660" y="540" width="300" height="140" fill="#a8e4ff" stroke="#f4efe2" stroke-width="8"/>
  <rect x="990" y="540" width="150" height="220" fill="#0f2c55" stroke="#f4efe2" stroke-width="8"/>
  <rect x="640" y="680" width="340" height="30" fill="#b07a3e" stroke="#6b3e15" stroke-width="4"/>
</g>
${bunting}
<path d="M560,277 Q930,289 1300,277" fill="none" stroke="#123b66" stroke-width="3"/>
<g filter="url(#shadow)">
  <line x1="190" y1="1010" x2="230" y2="800" stroke="#f4efe2" stroke-width="10"/>
  <path d="M90,830 Q230,700 370,800 Z" fill="#ff4d4d" stroke="#123b66" stroke-width="5"/>
  <path d="M175,770 Q230,720 268,775 Z" fill="#fff" opacity="0.9"/>
  <path d="M330,1000 L380,900 L470,900 L430,1000 Z" fill="#3ab0ff" stroke="#123b66" stroke-width="5"/>
  <path d="M380,900 L470,900 L455,935 L365,935 Z" fill="#fff" opacity="0.6"/>
  <path d="M698,950 l80,0 l-14,60 l-52,0 Z" fill="#ffd23a" stroke="#8a5a00" stroke-width="4"/>
  <path d="M705,950 q33,-45 66,0" fill="none" stroke="#8a5a00" stroke-width="5"/>
</g>
<!-- queue -->
${person(1330, 900, "#ffcf2e", "#5a4632", 1.25)}
${person(1470, 920, "#5ad15a", "#3a3a44", 1.3)}
${person(1610, 935, "#a96cff", "#4b3a2a", 1.35)}
${person(1760, 950, "#ff8a3a", "#2e3a5a", 1.4)}
<!-- mascots -->
<g transform="translate(420,640) rotate(-6) scale(1.55)">${P.cod()}</g>
<g transform="translate(1500,520) rotate(-14) scale(0.95)">${P.gull(true)}</g>
<g transform="translate(1250,180) rotate(8) scale(0.7) scale(-1,1)">${P.gull(false)}</g>
<g transform="translate(1180,860) rotate(10) scale(1.1)">${P.chips()}</g>
${P.coin(1240, 470, 34)}${P.coin(1320, 400, 26)}${P.coin(1170, 400, 22)}
<!-- title -->
${P.title("COD ALMIGHTY", 470, 165, 128, "middle")}
<g transform="translate(470,245) rotate(-3)" filter="url(#shadow)">
  <rect x="-250" y="-38" width="500" height="70" rx="35" fill="#e8344a" stroke="#0b2a4a" stroke-width="6"/>
  <text x="0" y="16" text-anchor="middle" style="font-family:Lucky; font-size:46px; letter-spacing:2px" fill="#fff">FRY · SHOO · EXPAND!</text>
</g>
</svg>`;
}

(async () => {
	const browser = await chromium.launch();
	const page = await browser.newPage();
	for (const [name, svg, w, h] of [["icon", icon(), 512, 512], ["thumbnail", thumbnail(), 1920, 1080]]) {
		const file = path.join(dir, name + ".html");
		fs.writeFileSync(file, `<!doctype html><html><head>${fonts}</head><body>${svg}</body></html>`);
		await page.setViewportSize({ width: w, height: h });
		await page.goto("file://" + file);
		await page.evaluate(() => document.fonts.ready);
		await page.waitForTimeout(300);
		await page.screenshot({ path: path.join(dir, "../../art/store", name + ".png") });
	}
	await browser.close();
})();
