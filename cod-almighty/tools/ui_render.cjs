// Draws the interface from the cloud layout test's measurements, one PNG per
// screen size and state, so the layout can be looked at without a device.
// Positions, sizes, colours and text come from the Roblox engine; the fonts
// are close stand-ins (Fredoka for Fredoka One, Inter for Builder Sans).
//
// usage: node tools/ui_render.cjs <jsonDir> <outDir> [fontDir] [backdrop.png]
//   fontDir needs inter-latin-{500,700,800}-normal.woff2 (npm @fontsource/inter)
const fs = require("fs");
const path = require("path");
const { chromium } = require("playwright");

const [jsonDir, outDir, fontDir = "", backdrop = ""] = process.argv.slice(2);
const root = path.join(__dirname, "..");
fs.mkdirSync(outDir, { recursive: true });

// asset id -> local PNG, so our own icons and pictures show
const ids = JSON.parse(fs.readFileSync(path.join(root, "art/image_ids.json"), "utf8"));
const images = {};
for (const [key, id] of Object.entries(ids)) {
	const file = path.join(root, "art", key + ".png");
	if (fs.existsSync(file)) images[String(id)] = "data:image/png;base64," + fs.readFileSync(file).toString("base64");
}

const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/\n/g, "<br>");
const rgba = (hex, t) => {
	const n = parseInt(hex, 16);
	return `rgba(${(n >> 16) & 255},${(n >> 8) & 255},${n & 255},${(1 - (t || 0)).toFixed(3)})`;
};
const mul = (a, b) => {
	const x = parseInt(a, 16), y = parseInt(b, 16);
	const c = (s) => Math.round((((x >> s) & 255) * ((y >> s) & 255)) / 255);
	return ((c(16) << 16) | (c(8) << 8) | c(0)).toString(16).padStart(6, "0");
};

function element(e) {
	const [x, y, w, h] = e.r;
	if (w <= 0 || h <= 0) return "";
	const css = [`left:${x}px`, `top:${y}px`, `width:${w}px`, `height:${h}px`];
	if (e.clip) {
		const [cx, cy, cw, ch] = e.clip;
		const t = Math.max(0, cy - y), l = Math.max(0, cx - x);
		const b = Math.max(0, y + h - (cy + ch)), r = Math.max(0, x + w - (cx + cw));
		if (t >= h || l >= w || b >= h || r >= w) return "";
		css.push(`clip-path:inset(${t}px ${r}px ${b}px ${l}px)`);
	}
	if (e.bg) {
		if (e.gr) {
			const angle = (e.gr[2] || 0) + 90;
			css.push(`background:linear-gradient(${angle}deg, ${rgba(mul(e.bg, e.gr[0]), e.bt)}, ${rgba(mul(e.bg, e.gr[1]), e.bt)})`);
		} else css.push(`background:${rgba(e.bg, e.bt)}`);
	}
	if (e.cr) css.push(`border-radius:${Math.min(e.cr, Math.min(w, h) / 2)}px`);
	if (e.st) css.push(`box-shadow:0 0 0 ${e.st[1]}px ${rgba(e.st[0], e.st[2])}`);
	let inner = "";
	if (e.im) {
		const file = images[e.im];
		const tint = e.ic && e.ic !== "ffffff";
		if (file && tint)
			inner = `<div style="position:absolute;inset:0;background:#${e.ic};-webkit-mask-image:url('${file}');-webkit-mask-size:contain;-webkit-mask-repeat:no-repeat;-webkit-mask-position:center"></div>`;
		else if (file) inner = `<img src="${file}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:contain">`;
		else inner = `<div style="position:absolute;inset:0;background:repeating-linear-gradient(45deg,#ccc 0 6px,#bbb 6px 12px);border-radius:inherit"></div>`;
	}
	if (e.t) {
		const family = e.ff === "FredokaOne" ? "Fredoka" : e.ff === "BuilderSans" ? "Inter" : e.ff === "Inconsolata" || e.ff === "RobotoMono" ? "monospace" : "Inter";
		const weight = e.ff === "FredokaOne" ? 600 : e.fw || 700;
		const jx = { Left: "flex-start", Center: "center", Right: "flex-end" }[e.ax] || "center";
		const jy = { Top: "flex-start", Center: "center", Bottom: "flex-end" }[e.ay] || "center";
		const pd = e.pd || [0, 0, 0, 0];
		const shadow = e.ts
			? `text-shadow:${[[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 1.5], [0, -1.5]].map(([a, b]) => `${a * e.ts[1]}px ${b * e.ts[1]}px 0 ${rgba(e.ts[0], e.ts[2])}`).join(",")};`
			: "";
		// one line in the engine? then keep it one line here and match its width
		const oneLine = !e.t.includes("\n") && e.tb[1] <= e.sz * 1.6;
		const wrap = e.wr && !oneLine ? "white-space:normal;overflow-wrap:break-word;" : "white-space:nowrap;";
		const trunc = e.trunc ? "overflow:hidden;text-overflow:ellipsis;" : "";
		inner += `<div style="position:absolute;inset:${pd[0]}px ${pd[1]}px ${pd[2]}px ${pd[3]}px;display:flex;justify-content:${jx};align-items:${jy};">
<span data-tbw="${e.wr && !oneLine ? 0 : e.tb[0]}" style="font-family:${family};font-weight:${weight};font-size:${e.sz}px;line-height:1.15;color:${rgba(e.tc, e.tt)};text-align:${e.ax.toLowerCase()};${wrap}${trunc}${shadow}max-width:100%">${esc(e.t)}</span></div>`;
	}
	return `<div class="el" style="${css.join(";")}">${inner}</div>`;
}

function page(data, state) {
	const S = data.screen;
	const fontFaces = fontDir
		? [500, 700, 800].map((w) => `@font-face{font-family:Inter;font-weight:${w};src:url("file://${fontDir}/inter-latin-${w}-normal.woff2")}`).join("")
		: "";
	const bg = backdrop
		? `background:url('file://${backdrop}') center/cover`
		: "background:linear-gradient(180deg,#8fd3f7 0%,#bfe8fb 45%,#f2dfb0 46%,#e8cf98 62%,#9aa3ad 63%,#7f8892 100%)";
	// Roblox's own top bar and (on touch screens) thumbstick and jump button, drawn faintly for reference
	let chrome = `<div style="position:absolute;left:0;top:0;width:${S.w}px;height:${S.top}px;background:rgba(0,0,0,.18)"></div>
<div style="position:absolute;left:${S.left + 12}px;top:${Math.max(4, S.top - 52)}px;width:44px;height:44px;border-radius:22px;background:rgba(20,20,20,.55)"></div>
<div style="position:absolute;left:${S.left + 64}px;top:${Math.max(4, S.top - 52)}px;width:44px;height:44px;border-radius:22px;background:rgba(20,20,20,.55)"></div>`;
	if (S.touch) {
		chrome += `<div style="position:absolute;left:${S.left + 40}px;top:${S.h - 170}px;width:120px;height:120px;border-radius:60px;border:3px dashed rgba(255,255,255,.55)"></div>
<div style="position:absolute;left:${S.w - S.right - 130}px;top:${S.h - 140}px;width:96px;height:96px;border-radius:48px;background:rgba(255,255,255,.35)"></div>`;
	}
	const els = state.els.map(element).join("\n");
	return `<!doctype html><html><head><style>
@font-face{font-family:Fredoka;src:url("file://${root}/tools/store_art/fredoka.ttf")}
${fontFaces}
html,body{margin:0;padding:0}
#s{position:relative;width:${S.w}px;height:${S.h}px;overflow:hidden;${bg}}
.el{position:absolute;box-sizing:border-box}
</style></head><body><div id="s">${chrome}${els}</div></body></html>`;
}

(async () => {
	const browser = await chromium.launch();
	const files = fs.readdirSync(jsonDir).filter((f) => f.endsWith(".json"));
	const report = [];
	for (const f of files) {
		let data;
		try {
			data = JSON.parse(fs.readFileSync(path.join(jsonDir, f), "utf8"));
		} catch {
			report.push(`${f}: no data`);
			continue;
		}
		const S = data.screen;
		const ctx = await browser.newContext({ viewport: { width: S.w, height: S.h }, deviceScaleFactor: 1 });
		const pg = await ctx.newPage();
		for (const state of data.states) {
			const html = path.join(outDir, `_tmp.html`);
			fs.writeFileSync(html, page(data, state));
			await pg.goto("file://" + html);
			await pg.evaluate(() => document.fonts.ready);
			// stand-in fonts differ a little in width: match the engine's measured text width
			await pg.evaluate(() => {
				for (const span of document.querySelectorAll("span[data-tbw]")) {
					const want = parseFloat(span.dataset.tbw);
					const got = span.scrollWidth;
					if (want === 0) {
						// wrapped text: shrink until it fits its box, as the engine did
						const box = span.parentElement;
						let size = parseFloat(span.style.fontSize);
						while (size > 6 && (span.scrollHeight > box.clientHeight + 1 || span.scrollWidth > box.clientWidth + 1)) {
							size -= 0.5;
							span.style.fontSize = size + "px";
						}
					} else if (want > 0 && got > 0 && Math.abs(want - got) > 1) {
						const size = parseFloat(span.style.fontSize);
						span.style.fontSize = Math.max(6, Math.min(size * 1.25, (size * want) / got)) + "px";
					}
				}
			});
			await pg.screenshot({ path: path.join(outDir, `${S.name}__${state.state}.png`) });
			for (const p of state.problems) report.push(`${S.name} ${state.state}: ${p.join(" | ")}`);
		}
		await ctx.close();
	}
	await browser.close();
	fs.writeFileSync(path.join(outDir, "problems.txt"), report.join("\n") + "\n");
	console.log(report.length ? report.join("\n") : "no problems");
})();
