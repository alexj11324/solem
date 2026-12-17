import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { bundle } from "@remotion/bundler";
import {
  openBrowser,
  renderMedia,
  renderStill,
  selectComposition,
} from "@remotion/renderer";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, "..");
const entryPoint = path.join(root, "src", "index.ts");
const publicDir = path.join(root, "public");
const outDir = path.join(root, "out");
const defaultOutput = path.join(outDir, "Solem-Promo-60s.mp4");

const systemChrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const browserExecutable = fs.existsSync(systemChrome) ? systemChrome : undefined;

const args = process.argv.slice(2);
const stillsArg = args.find((a) => a.startsWith("--stills="));
const rangeArg = args.find((a) => a.startsWith("--range="));
const outArg = args.find((a) => a.startsWith("--out="));
const workersArg = args.find((a) => a.startsWith("--workers="));
const outputLocation = outArg ? path.resolve(outArg.slice("--out=".length)) : defaultOutput;
const frameRange = rangeArg
  ? rangeArg
      .slice("--range=".length)
      .split("-")
      .map((n) => Number.parseInt(n.trim(), 10))
  : null;
const workerCount = workersArg
  ? Math.max(1, Number.parseInt(workersArg.slice("--workers=".length), 10) || 1)
  : 6;

console.log("Bundling Remotion composition (Rspack)...");
const serveUrl = await bundle({
  entryPoint,
  publicDir,
  rspack: true,
  symlinkPublicDir: true,
  onProgress: (p) => {
    if (p === 100) console.log("Bundled 100%");
  },
});

/**
 * Opens an isolated Chrome browser using deterministic swangle rasterization.
 * Keeping concurrency=1 per browser process prevents macOS headless=new background-tab
 * compositor occlusion while parallel browser processes scale linearly across CPU cores.
 */
async function openDeterministicBrowser() {
  return openBrowser("chrome", {
    browserExecutable,
    chromiumOptions: { gl: "swangle" },
  });
}

if (stillsArg) {
  const browser = await openDeterministicBrowser();
  try {
    const composition = await selectComposition({
      serveUrl,
      id: "Solem-Promo",
      puppeteerInstance: browser,
    });
    const stillOut = outArg
      ? path.resolve(outArg.slice("--out=".length))
      : path.join(outDir, "stills");
    fs.mkdirSync(stillOut, { recursive: true });
    const frames = stillsArg
      .slice("--stills=".length)
      .split(",")
      .map((n) => Number.parseInt(n.trim(), 10))
      .filter((n) => Number.isFinite(n));
    for (const frame of frames) {
      const t0 = Date.now();
      await renderStill({
        composition,
        serveUrl,
        output: path.join(stillOut, `f_${frame}.jpg`),
        frame,
        imageFormat: "jpeg",
        jpegQuality: 92,
        puppeteerInstance: browser,
      });
      console.log(`Still frame ${frame} rendered in ${Date.now() - t0}ms`);
    }
  } finally {
    await browser.close({ silent: false });
  }
} else if (frameRange && frameRange.length === 2) {
  const browser = await openDeterministicBrowser();
  try {
    const composition = await selectComposition({
      serveUrl,
      id: "Solem-Promo",
      puppeteerInstance: browser,
    });
    fs.mkdirSync(path.dirname(outputLocation), { recursive: true });
    await renderMedia({
      composition,
      serveUrl,
      codec: "h264",
      crf: 15,
      pixelFormat: "yuv420p",
      audioCodec: "aac",
      audioBitrate: "320k",
      imageFormat: "jpeg",
      jpegQuality: 92,
      concurrency: 1,
      frameRange: [frameRange[0], frameRange[1]],
      outputLocation,
      puppeteerInstance: browser,
    });
    console.log(`Done! Exported range -> ${outputLocation}`);
  } finally {
    await browser.close({ silent: false });
  }
} else {
  // Parallel single-tab browser chunk render -> lossless FFmpeg concat + direct master soundtrack mux
  const probeBrowser = await openDeterministicBrowser();
  let composition;
  try {
    composition = await selectComposition({
      serveUrl,
      id: "Solem-Promo",
      puppeteerInstance: probeBrowser,
    });
  } finally {
    await probeBrowser.close({ silent: true });
  }

  const totalFrames = composition.durationInFrames;
  const chunks = [];
  const chunkLen = Math.ceil(totalFrames / workerCount);
  for (let i = 0; i < workerCount; i++) {
    const start = i * chunkLen;
    if (start >= totalFrames) break;
    const end = Math.min(totalFrames - 1, start + chunkLen - 1);
    chunks.push({ index: i, start, end, count: end - start + 1 });
  }

  const stageDir = fs.mkdtempSync(path.join(os.tmpdir(), "solem-promo-"));
  const renderedPerWorker = new Array(chunks.length).fill(0);
  let lastLoggedPct = -1;

  console.log(
    `Rendering ${composition.id} (${composition.width}x${composition.height} @ ${composition.fps}fps, ${totalFrames} frames) across ${chunks.length} single-tab workers...`,
  );

  try {
    await Promise.all(
      chunks.map(async (chunk) => {
        const chunkPath = path.join(stageDir, `chunk_${chunk.index}.mp4`);
        const browser = await openDeterministicBrowser();
        try {
          await renderMedia({
            composition,
            serveUrl,
            codec: "h264",
            crf: 15,
            pixelFormat: "yuv420p",
            muted: true,
            imageFormat: "jpeg",
            jpegQuality: 92,
            concurrency: 1,
            frameRange: [chunk.start, chunk.end],
            outputLocation: chunkPath,
            puppeteerInstance: browser,
            onProgress: ({ renderedFrames }) => {
              renderedPerWorker[chunk.index] = renderedFrames;
              const sum = renderedPerWorker.reduce((a, b) => a + b, 0);
              const pct = Math.min(100, Math.floor((sum / totalFrames) * 100));
              if (pct >= lastLoggedPct + 5 || pct === 100) {
                lastLoggedPct = pct;
                console.log(`Progress: ${pct}% (${sum}/${totalFrames} frames)`);
              }
            },
          });
        } finally {
          await browser.close({ silent: true });
        }
      }),
    );

    // Stitch video chunks cleanly and mux studio 320k stereo soundtrack
    const concatList = path.join(stageDir, "chunks.txt");
    fs.writeFileSync(
      concatList,
      chunks.map((c) => `file '${path.join(stageDir, `chunk_${c.index}.mp4`)}'`).join("\n"),
    );

    fs.mkdirSync(path.dirname(outputLocation), { recursive: true });
    const soundtrack = path.join(publicDir, "soundtrack.m4a");
    console.log("Stitching video chunks and muxing stereo soundtrack...");
    execFileSync(
      "ffmpeg",
      [
        "-y",
        "-v",
        "error",
        "-f",
        "concat",
        "-safe",
        "0",
        "-i",
        concatList,
        "-i",
        soundtrack,
        "-map",
        "0:v:0",
        "-map",
        "1:a:0",
        "-c:v",
        "copy",
        "-c:a",
        "copy",
        "-shortest",
        "-movflags",
        "+faststart",
        outputLocation,
      ],
      { stdio: "inherit" },
    );
    console.log(`Done! Exported master film -> ${outputLocation}`);
  } finally {
    fs.rmSync(stageDir, { recursive: true, force: true });
  }
}
