import { Composition, staticFile } from "remotion";
import { Video } from "@remotion/media";
import { SolemPromo } from "./SolemPromo";
import { FPS, TOTAL_FRAMES } from "./themeData";

const ChromaLegacy = () => (
  <Video name="Solem • Chroma (Legacy)" src={staticFile("Solem-Chroma.mp4")} />
);

export const RemotionRoot = () => (
  <>
    <Composition
      id="Solem-Promo"
      component={SolemPromo}
      durationInFrames={TOTAL_FRAMES}
      fps={FPS}
      width={1920}
      height={1080}
    />
    <Composition
      id="Solem-Chroma-Legacy"
      component={ChromaLegacy}
      durationInFrames={1440}
      fps={60}
      width={1920}
      height={1080}
    />
  </>
);
