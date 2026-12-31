import fs from "node:fs";
import path from "node:path";

export const GUIDE_OUTPUT_MARKER = '<meta name="solem-generated-guide" content="1" />';
const validSlug = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

// Remove only an obsolete index that the guide generator explicitly owns.
// Keep all other files and directories, including legal pages, media, and assets.
export function pruneGeneratedGuides(outDir, slugs) {
  for (const entry of fs.readdirSync(outDir, { withFileTypes: true })) {
    if (!entry.isDirectory() || !validSlug.test(entry.name) || slugs.has(entry.name)) continue;
    const directory = path.join(outDir, entry.name);
    const file = path.join(directory, "index.html");
    if (!fs.existsSync(file) || !fs.lstatSync(file).isFile()) continue;
    if (!fs.readFileSync(file, "utf8").includes(GUIDE_OUTPUT_MARKER)) continue;
    fs.unlinkSync(file);
    if (fs.readdirSync(directory).length === 0) fs.rmdirSync(directory);
    console.log(`Removed obsolete generated guide ${entry.name}`);
  }
}
