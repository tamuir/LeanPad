// Marketing artwork for GitHub and CurseForge. Uses the same pad drawing as the addon.
const fs = require("node:fs");
const path = require("node:path");
const { Resvg } = require("@resvg/resvg-js");
const out = path.join(__dirname, "../docs/images");
const art = fs.readFileSync(path.join(__dirname, "preview/PadPlayStation.svg"), "utf8")
	.replace("<svg ", '<svg x="635" y="91" width="590" height="405" ');
const gold = "#ffbf49", blue = "#72caff", mint = "#63e5c1", violet = "#c2a6ff";
function draw(name, height, color, body) {
	const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="1280" height="${height}" font-family="Segoe UI, Arial, sans-serif">
	<defs>
	<radialGradient id="sky" cx="77%" cy="49%" r="85%">
	<stop stop-color="${color}" stop-opacity=".18"/><stop offset="1" stop-color="#0a121f" stop-opacity="0"/>
	</radialGradient>
	<pattern id="dots" width="24" height="24" patternUnits="userSpaceOnUse">
	<circle cx="2" cy="2" r="1.35" fill="${color}" opacity=".18"/>
	</pattern>
	</defs>
	<rect width="1280" height="${height}" fill="#09121e"/>
	<rect width="1280" height="${height}" fill="url(#sky)"/>
	<rect x="615" width="665" height="${height}" fill="url(#dots)"/>
	${body}</svg>`;
	const png = new Resvg(svg, { font: { defaultFontFamily: "Arial" } }).render().asPng();
	fs.writeFileSync(path.join(out, name + ".png"), png);
}
function hero(social) {
	const h = social ? 640 : 560;
	draw(social ? "leanpad-wow-controller" : "leanpad-banner", h, blue, `
	<g transform="translate(0 ${(h-560)/2})">
	<g fill="none" stroke="#88cdfb" opacity=".14">
	<circle cx="930" cy="285" r="275"/><circle cx="930" cy="285" r="306" stroke-dasharray="3 12" stroke-width="6"/>
	</g>
	<g fill="${gold}" font-weight="bold">
	<path d="M80 73h12v12h12v12H92v12H80V97H68V85h12z"/>
	<text x="123" y="101" font-size="27" letter-spacing="3">WORLD OF WARCRAFT</text>
	</g>
	<text x="59" y="253" fill="#f5f8fd" font-size="131" font-weight="bold" letter-spacing="-6">Lean<tspan fill="${gold}">Pad</tspan></text>
	<g font-size="46" fill="#e4eef9">
	<text x="67" y="330">Play WoW with a</text>
	<text x="67" y="385">controller.</text>
	</g>
	<path d="M70 428h441" stroke="#34506a" stroke-width="2"/>
	<text x="70" y="490" font-size="33" fill="#acc9e4" font-weight="bold">Xbox  ·  PlayStation</text>
	${art}
	<g fill="none" stroke="${gold}" stroke-width="4" stroke-linejoin="round">
	<circle cx="1159" cy="229" r="26"/>
	<path d="M1185 229 C1270 229 1280 508 1122 508 H1010"/>
	</g>
	<text x="990" y="518" font-size="31" text-anchor="end" fill="${gold}" font-weight="bold">Death Grip</text>
	</g>`);
}
hero(false);
hero(true);

// Each label pairs a feature with its entry point. Icons and words carry the meaning independently of color.
const icons = {
	setup: 'M-23 0 L-7 16 L24 -17',
	binding: 'M-25 -16h13l10 10v12l10 10h17 M-25 16h13l10 -10 M3 -11l5 -5h17 M17 -24l8 8 -8 8 M17 8l8 8 -8 8',
	crossbar: 'M0 -26l11 11 -11 11 -11 -11z M0 4l11 11 -11 11 -11 -11z M-15 -11l11 11 -11 11 -11 -11z M15 -11l11 11 -11 11 -11 -11z',
	settings: 'M-24 -16h8m12 0h28M-24 0h30m12 0h6M-24 16h12m12 0h24M-16 -22h12v12h-12zM6 -6h12v12h-12zM-12 10H0v12h-12z',
	help: 'M-14 -11a14 14 0 1 1 21 12q-7 4 -7 10 M0 22v1',
	practice: 'M-14 -23L22 0 -14 23Z',
	editor: 'M-23 23l5 -16 27 -27q5 -5 10 0l2 2q5 5 0 10l-27 27zM4 -15l13 13M-18 7l12 12',
	map: 'M-25 -17l16 -6 18 6 16 -6v40l-16 6 -18 -6 -16 6zM-9 -23v40M9 -17v40',
	chat: 'M-23 -19h46v32H0l-14 11V13h-9zM-12 -7h24M-12 3h14',
};
for (const [slug, label, command, color, icon] of [
	["setup", "Setup guide", "/lp setup", mint, "setup"],
	["assistant", "Smart Binding Assistant", "/lp sba", gold, "binding"],
	["crossbar", "Crossbar editor", "/lp edit", blue, "crossbar"],
	["settings", "Settings", "/lp settings", violet, "settings"],
	["help", "Help &amp; recovery", "/lp setup", mint, "help"],
	["practice", "Practice mode", "/lp practice", mint, "practice"],
	["editor", "Controller editor", "/lp", blue, "editor"],
	["map", "Default layout", "Xbox + PlayStation", gold, "map"],
	["dialogue", "Quests &amp; dialogue", "Dialogue", gold, "chat"],
]) {
	const width = Math.max(222, command.length * 22 + 44);
	draw("label-" + slug, 142, color, `
	<path fill="${color}" d="M0 0H9V142H0Z"/>
	<circle cx="83" cy="71" r="44" stroke="${color}" stroke-opacity=".55" stroke-width="2" fill="${color}" fill-opacity=".09"/>
	<path transform="translate(83 71)" d="${icons[icon]}" fill="none" stroke="${color}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>
	<text x="158" y="89" font-size="51" font-weight="bold" letter-spacing="-.8" fill="#f4f8ff">${label}</text>
	<g transform="translate(${1238-width} 0)">
	<path d="M-162 91 H-126 C-80 91 -94 51 -46 51 H0" stroke="${color}" stroke-width="3" fill="none" opacity=".75"/>
	<circle cx="-162" cy="91" r="6" fill="${color}"/>
	<rect x="0" y="33" width="${width}" height="76" rx="14" stroke="${color}" stroke-width="2" fill="#0b1421"/>
	<text x="${width/2}" y="84" text-anchor="middle" font-family="Consolas, monospace" font-size="36" font-weight="bold" fill="${color}">${command}</text>
	</g>`);
}
