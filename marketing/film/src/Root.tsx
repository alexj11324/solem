import { Composition, staticFile } from "remotion";
import { Video } from "@remotion/media";

const Chroma = () => (
  <Video name="Solem • Chroma" src={staticFile("Solem-Chroma.mp4")} />
);

export const RemotionRoot = () => (
  <Composition
    id="Solem-Chroma"
    component={Chroma}
    durationInFrames={1440}
    fps={60}
    width={1920}
    height={1080}
  />
);
