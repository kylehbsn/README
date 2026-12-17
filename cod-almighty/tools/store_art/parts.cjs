// Shared SVG pieces for the Cod Almighty icon and thumbnail (all original).
const DEFS = `
<defs>
  <linearGradient id="batter" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#ffd66b"/><stop offset="0.55" stop-color="#f4a62a"/><stop offset="1" stop-color="#c8711c"/>
  </linearGradient>
  <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#fff3a0"/><stop offset="0.5" stop-color="#ffcf2e"/><stop offset="1" stop-color="#e09a12"/>
  </linearGradient>
  <linearGradient id="chip" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#ffe27a"/><stop offset="1" stop-color="#f2b938"/>
  </linearGradient>
  <linearGradient id="wing" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#c9d3dd"/><stop offset="1" stop-color="#93a3b3"/>
  </linearGradient>
  <linearGradient id="titleFill" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#fff7b0"/><stop offset="0.5" stop-color="#ffd23a"/><stop offset="1" stop-color="#ff9e1f"/>
  </linearGradient>
  <linearGradient id="cone" x1="0" y1="0" x2="1" y2="0">
    <stop offset="0" stop-color="#ff5a4e"/><stop offset="0.5" stop-color="#ff7d6e"/><stop offset="1" stop-color="#d9362c"/>
  </linearGradient>
  <filter id="shadow" x="-30%" y="-30%" width="160%" height="160%">
    <feDropShadow dx="0" dy="8" stdDeviation="8" flood-color="#0b2a4a" flood-opacity="0.35"/>
  </filter>
</defs>`;

// A proud battered cod wearing a crown, facing left. Origin at its middle, ~300 long.
function cod() {
	let bumps = "";
	const spots = [[-95, 30], [-60, -40], [-30, 10], [0, -45], [20, 35], [45, -10], [-70, 2], [-10, 48], [70, 15], [-40, 45], [10, -15]];
	for (const [x, y] of spots) bumps += `<circle cx="${x}" cy="${y}" r="${7 + ((x * 7 + y) & 3)}" fill="#ffe08a" opacity="0.75"/>`;
	return `
<g filter="url(#shadow)">
  <path d="M-150,0 C-125,-72 30,-88 88,-30 L150,-78 C136,-28 136,28 150,78 L88,30 C30,88 -125,72 -150,0 Z"
        fill="url(#batter)" stroke="#6b3209" stroke-width="7" stroke-linejoin="round"/>
  ${bumps}
  <path d="M30,-52 C55,-20 55,20 30,52" fill="none" stroke="#b9661a" stroke-width="5" stroke-linecap="round"/>
  <path d="M-128,22 C-112,34 -96,36 -82,30" fill="none" stroke="#6b3209" stroke-width="6" stroke-linecap="round"/>
  <circle cx="-98" cy="-14" r="17" fill="#fff" stroke="#6b3209" stroke-width="4"/>
  <circle cx="-103" cy="-12" r="8" fill="#1b1b24"/>
  <path d="M-117,-20 Q-98,-34 -79,-20 L-79,-24 Q-98,-40 -117,-24 Z" fill="#c8711c" stroke="#6b3209" stroke-width="4"/>
  <g transform="translate(-62,-66) rotate(-12)">
    <path d="M-40,18 L-44,-26 L-20,-4 L0,-38 L20,-4 L44,-26 L40,18 Z" fill="url(#gold)" stroke="#8a5a00" stroke-width="5" stroke-linejoin="round"/>
    <circle cx="0" cy="2" r="7" fill="#e8344a" stroke="#8a1020" stroke-width="2"/>
    <circle cx="-26" cy="6" r="5" fill="#3aa0ff"/><circle cx="26" cy="6" r="5" fill="#3aa0ff"/>
    <circle cx="-44" cy="-28" r="5" fill="#fff3a0"/><circle cx="0" cy="-40" r="5" fill="#fff3a0"/><circle cx="44" cy="-28" r="5" fill="#fff3a0"/>
  </g>
</g>`;
}

// A cheeky flying seagull with a chip in its beak. Faces left; origin at its body.
function gull(withChip = true) {
	return `
<g filter="url(#shadow)">
  <path d="M10,-8 C30,-70 90,-95 140,-90 C110,-70 85,-40 60,-5 Z" fill="url(#wing)" stroke="#4a5866" stroke-width="5" stroke-linejoin="round"/>
  <path d="M118,-88 C128,-90 136,-91 140,-90 C128,-80 120,-72 112,-64 Z" fill="#2a2f38"/>
  <ellipse cx="20" cy="10" rx="62" ry="32" fill="#fbfdff" stroke="#4a5866" stroke-width="5"/>
  <path d="M75,0 L115,-12 L108,22 Z" fill="#fbfdff" stroke="#4a5866" stroke-width="5" stroke-linejoin="round"/>
  <circle cx="-40" cy="-14" r="30" fill="#fbfdff" stroke="#4a5866" stroke-width="5"/>
  <path d="M-30,-10 C-10,-60 40,-70 60,-60 C35,-40 20,-20 5,0 Z" fill="url(#wing)" stroke="#4a5866" stroke-width="5" stroke-linejoin="round"/>
  ${withChip ? `<rect x="-118" y="-12" width="44" height="12" rx="4" fill="url(#chip)" stroke="#a8700e" stroke-width="3" transform="rotate(-14 -96 -6)"/>` : ""}
  <path d="M-66,-16 L-98,-8 L-66,0 Z" fill="#ffb020" stroke="#b86b00" stroke-width="4" stroke-linejoin="round"/>
  <circle cx="-46" cy="-22" r="7" fill="#fff" stroke="#1b1b24" stroke-width="2"/>
  <circle cx="-48" cy="-21" r="4" fill="#1b1b24"/>
  <path d="M-56,-28 L-36,-24" stroke="#1b1b24" stroke-width="4" stroke-linecap="round"/>
  <path d="M40,38 l-6,14 M54,36 l-4,14" stroke="#ff9a1f" stroke-width="5" stroke-linecap="round"/>
</g>`;
}

// A paper cone of chips.
function chips() {
	let c = "";
	const xs = [-34, -22, -10, 2, 14, 26, -28, -4, 20];
	xs.forEach((x, i) => {
		const h = 50 + ((i * 13) % 22);
		const r = ((i * 17) % 24) - 12;
		c += `<rect x="${x - 6}" y="${-h}" width="13" height="${h + 10}" rx="4" fill="url(#chip)" stroke="#a8700e" stroke-width="3" transform="rotate(${r} ${x} 0)"/>`;
	});
	return `<g filter="url(#shadow)">${c}
  <path d="M-50,-6 L50,-6 L0,110 Z" fill="url(#cone)" stroke="#8c1d16" stroke-width="5" stroke-linejoin="round"/>
  <path d="M-30,20 L30,20 M-18,48 L18,48" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity="0.8"/>
</g>`;
}

function rays(cx, cy, n, len, colour, opacity) {
	let s = "";
	for (let i = 0; i < n; i++) {
		const a0 = (i / n) * Math.PI * 2;
		const a1 = a0 + Math.PI / n;
		s += `<path d="M${cx},${cy} L${cx + Math.cos(a0) * len},${cy + Math.sin(a0) * len} L${cx + Math.cos(a1) * len},${cy + Math.sin(a1) * len} Z" fill="${colour}" opacity="${opacity}"/>`;
	}
	return s;
}

function title(text, x, y, size, anchor = "middle") {
	const st = `font-family:Lucky; font-size:${size}px; letter-spacing:${size * 0.02}px`;
	return `
<text x="${x}" y="${y + size * 0.08}" text-anchor="${anchor}" style="${st}" fill="#0b2a4a" stroke="#0b2a4a" stroke-width="${size * 0.22}" stroke-linejoin="round">${text}</text>
<text x="${x}" y="${y}" text-anchor="${anchor}" style="${st}" fill="url(#titleFill)" stroke="#123b66" stroke-width="${size * 0.1}" stroke-linejoin="round" paint-order="stroke">${text}</text>`;
}

function coin(x, y, r) {
	return `<g transform="translate(${x},${y})" filter="url(#shadow)">
  <circle r="${r}" fill="url(#gold)" stroke="#8a5a00" stroke-width="${r * 0.12}"/>
  <text y="${r * 0.38}" text-anchor="middle" style="font-family:Fredoka; font-weight:600; font-size:${r * 1.15}px" fill="#8a5a00">£</text>
</g>`;
}

module.exports = { DEFS, cod, gull, chips, rays, title, coin };
