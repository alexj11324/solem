import { Config } from '@remotion/cli/config';

// Use chrome-for-testing on macOS (Desktop Chrome 159), headless-shell on Linux/Colab GPU.
if (process.platform === 'darwin') {
  Config.setChromeMode('chrome-for-testing');
}
Config.setOverwriteOutput(true);
Config.setVideoImageFormat('jpeg');
Config.setJpegQuality(92);
Config.setPixelFormat('yuv420p');
Config.setColorSpace('bt709');
Config.setCodec('h264');
Config.setCrf(16);
