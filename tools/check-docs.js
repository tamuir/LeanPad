// Run from the repository root. Validate public links against the staged tree.
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const pages = ["README.md", "CONTRIBUTING.md", ...["curseforge", "player-guide", "settings", "reference", "listing"].map(k => "docs/" + k + ".md")];
const read = file => fs.readFileSync(file, "utf8");
const slug = title => title.toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, "").replace(/ /g, "-");
const images = new Set();
let count = 0;
for (const page of pages) {
	const source = read(page);
	assert.equal((source.match(/^# /gm) || []).length, 1, page);
	for (const [, image, label, url] of source.matchAll(/(!?)\[([^\]]*)\]\(([^)]+)\)/g)) {
		assert(label.trim(), page + " missing link text for " + url);
		if (page === "docs/curseforge.md") assert(url.startsWith("https://"), url);
		const [name, id] = decodeURIComponent(url).split("#");
		const local = name.replace(/^https:\/\/(?:raw\.githubusercontent\.com\/tamuir\/LeanPad\/main|github\.com\/tamuir\/LeanPad\/blob\/main)\//, "");
		if (/^https:/.test(local)) continue;
		const file = !name ? page : name === local ? path.join(path.dirname(page), name) : local;
		assert(fs.existsSync(file), page + " missing " + file);
		if (id) assert([...read(file).matchAll(/^#+ (.+)$/gm)].some(m => slug(m[1]) === id), page + " broken anchor " + url);
		if (image || file.endsWith(".png")) {
			const data = fs.readFileSync(file);
			assert.equal(data.readUInt32BE(0), 0x89504e47, file);
			const art = path.basename(file);
			if (/^(label-|leanpad-)/.test(art)) {
				assert.equal(data.readUInt32BE(16), 1280, art);
				assert.equal(data.readUInt32BE(20), art.startsWith("label-") ? 142 : art.includes("banner") ? 560 : 640, art);
			}
			images.add(art);
		}
		count++;
	}
}
for (const cmd of ["setup", "sba", "practice", "edit", "settings", "undo"]) {
	assert(read("docs/reference.md").includes("/lp " + cmd), cmd);
}
console.log(pages.length + " pages, " + count + " local links and " + images.size + " PNG files checked.");
