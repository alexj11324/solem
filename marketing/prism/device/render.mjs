import { createServer } from "node:http";
import { createReadStream, existsSync, writeFileSync } from "node:fs";
import { resolve, extname } from "node:path";
import { once } from "node:events";
import { spawn } from "node:child_process";
import puppeteer from "puppeteer-core";

const root = process.cwd();
const mimeTypes = { ".js": "application/javascript", ".html": "text/html", ".jpg": "image/jpeg" };
const server = createServer((req, res) => {
  const path = resolve(root, "." + (req.url === "/" ? "/index.html" : req.url));
  if (!path.startsWith(root + "/") || !existsSync(path)) {
    res.writeHead(404).end();
    return;
  }
  res.setHeader("Content-Type", mimeTypes[extname(path)] ?? "application/octet-stream");
  createReadStream(path).pipe(res);
});
server.listen(0, "127.0.0.1");
await once(server, "listening");
const browser = await puppeteer.launch({
  executablePath: process.env.SOL_CHROME || "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  headless: true,
  args: ["--use-angle=metal", "--enable-webgl", "--ignore-gpu-blocklist"],
});
try {
  const page = await browser.newPage();
  page.on("pageerror", e => console.error(e));
  await page.setViewport({ width: 1920, height: 1080 });
  await page.goto("http://127.0.0.1:" + server.address().port);
  await page.waitForFunction(() => window.ready, { timeout: 10000 });
  const preview = process.argv[2] === "--preview";
  const frames = preview ? [0, 30, 65, 90, 119] : Array.from({ length: 120 }, (_, i) => i);
  const encoder = preview ? null : spawn("ffmpeg", [
    "-hide_banner", "-loglevel", "error", "-y", "-f", "image2pipe", "-framerate", "30",
    "-vcodec", "mjpeg", "-i", "-", "-c:v", "libx264", "-crf", "16", "-preset", "fast",
    "-vf", "scale=in_range=jpeg:in_color_matrix=bt601:out_range=tv:out_color_matrix=bt709",
    "-pix_fmt", "yuv420p", "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709",
    "-movflags", "+faststart", "phone.mp4",
  ], { stdio: ["pipe", "inherit", "inherit"] });
  const completed = encoder ? once(encoder, "exit") : null;
  for (const frame of frames) {
    const jpg = Buffer.from(await page.evaluate(i => window.draw(i), frame), "base64");
    if (preview) writeFileSync("preview-" + frame + ".jpg", jpg);
    else if (!encoder.stdin.write(jpg)) await once(encoder.stdin, "drain");
    if (frame % 30 === 0) console.log("Rendered frame", frame);
  }
  if (encoder) {
    encoder.stdin.end();
    const [code] = await completed;
    if (code !== 0) throw new Error("FFmpeg exited with " + code);
  }
} finally {
  await browser.close();
  server.close();
}
