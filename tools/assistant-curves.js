// A white brush shared by the editor and assistant. Fade across its width,
// keeping RGB white even under transparent pixels so filtering preserves the tint.
const fs = require("node:fs");
const path = require("node:path");
const width = 8, height = 64;
const brush = Buffer.alloc(18 + width * height * 4, 255);
brush.fill(0, 0, 18);
brush[2] = 2;
brush.writeUInt16LE(width, 12);
brush.writeUInt16LE(height, 14);
brush[16] = 32;
brush[17] = 0x28;
for (let y = 0; y < height; y++) {
	const distance = Math.abs(2 * (y + .5) / height - 1);
	const t = Math.max(0, Math.min(1, (.86 - distance) / .62));
	const opacity = Math.round(255 * t * t * (3 - 2*t));
	for (let x = 0; x < width; x++) brush[21 + (y * width + x) * 4] = opacity;
}
fs.writeFileSync(path.join(__dirname, "../LeanPad/Art/Curves.tga"), brush);
