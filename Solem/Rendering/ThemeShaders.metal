#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut solemVertex(uint vertexID [[vertex_id]]) {
    float2 position;
    if (vertexID == 0) {
        position = float2(-1.0, -1.0);
    } else if (vertexID == 1) {
        position = float2(3.0, -1.0);
    } else {
        position = float2(-1.0, 3.0);
    }

    VertexOut out;
    out.position = float4(position, 0.0, 1.0);
    out.uv = position * float2(0.5, -0.5) + 0.5;
    return out;
}

static float filmGrain(float2 p) {
    p = fract(p * float2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

// Incommensurate multi-frequency drift in roughly [-1, 1] with no short perceptual loop.
static float organicWave(float t, float seed) {
    return 0.50 * sin(t * 0.37 + seed * 1.13)
         + 0.31 * sin(t * 0.83 + seed * 2.41 + 1.7)
         + 0.19 * sin(t * 1.49 + seed * 3.89 + 3.1);
}

static float organicDelta(float t, float seed) {
    return organicWave(t, seed) - organicWave(0.0, seed);
}

static float2 organicDrift2D(float t, float seed) {
    return float2(
        organicWave(t, seed),
        organicWave(t * 0.91 + 5.3, seed + 7.1)
    );
}

static float2 organicDelta2D(float t, float seed) {
    return organicDrift2D(t, seed) - organicDrift2D(0.0, seed);
}

float snoise(float2 v);

fragment half4 duskFragment(VertexOut in [[stage_in]],
                            constant float &time [[buffer(0)]],
                            constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float x = uv.x;
    float y = uv.y;
    float skyDrift = 0.052 * organicDelta(time * 0.72, 1.3);
    float beamDrift = 0.038 * organicDelta(time * 0.58, 4.7);
    float waterDrift = 0.064 * organicDelta(time * 0.85, 8.9);
    float ripple = 0.022 * (snoise(float2(x * 2.1 + time * 0.08, y * 4.2 - time * 0.05))
                 - snoise(float2(x * 2.1, y * 4.2)));
    float curve = x - 0.99 * sin(1.67 * y) - waterDrift + ripple;
    float3 sky = mix(float3(0.49, 0.51, 0.65), float3(0.91, 0.69, 0.64),
                     smoothstep(-0.18, 0.66, x + 0.16 * sin(y * 10.0 + skyDrift * 4.0) + skyDrift * 0.6));
    float3 coral = mix(float3(0.89, 0.30, 0.16), float3(0.98, 0.67, 0.49),
                       smoothstep(0.0, 0.47, y + beamDrift * 0.5));
    sky = mix(sky, coral, smoothstep(0.36, 0.81, x - y * 0.06 + skyDrift * 0.45));
    float beam = y - 0.046 - 0.46 * x * x - beamDrift;
    sky = mix(sky, float3(1.0, 0.72, 0.55), 0.58 * exp(-beam * beam * 170.0));
    sky = mix(sky, float3(0.86, 0.65, 0.60), 0.80 * exp(-powr(abs(y - 0.38 + 0.12 * x - skyDrift * 0.35), 2.0) * 115.0));

    float3 teal = mix(float3(0.34, 0.51, 0.51), float3(0.15, 0.27, 0.20),
                      smoothstep(0.56, 0.98, y));
    float3 color = mix(sky, teal, smoothstep(0.44, 0.77, y));
    float greenEdge = 0.51 + 0.65 * x * x + skyDrift * 0.85;
    float3 moss = mix(float3(0.37, 0.39, 0.18), float3(0.18, 0.25, 0.065),
                      smoothstep(0.52, 0.98, y));
    color = mix(color, moss, smoothstep(greenEdge - 0.035, greenEdge + 0.045, y));

    // Taper the warm reflections into the shadow at the bottom.
    float fade = smoothstep(0.35, 0.66, y) * (1.0 - smoothstep(0.64, 0.99, y));
    float rose = curve + 0.49;
    color = mix(color, float3(0.97, 0.72, 0.68), fade * 0.87 * exp(-rose * rose * 43.0));
    float cool = curve + 0.26;
    color = mix(color, float3(0.37, 0.48, 0.52), 0.83 * fade * exp(-cool * cool * 32.0));
    float shadow = curve - 0.07;
    color = mix(color, float3(0.14, 0.27, 0.21), 0.90 * fade * exp(-shadow * shadow * 108.0));
    float edge = curve + 0.08;
    color = mix(color, float3(1.0, 0.69, 0.52), fade * 0.66 * exp(-edge * edge * 95.0));
    float grain = filmGrain(floor(uv * resolution)) - 0.5;
    return half4(half3(color + grain * 0.055), 1.0);
}

// Amber Sun. Each rib bends the view more strongly near its edges.
static float3 amberDisc(float3 background, float2 offset, float radius) {
    float2 p = offset / radius;
    float warmth = smoothstep(0.0, 1.2, p.y - 0.22 * p.x);
    float3 amber = mix(float3(1.0, 0.59, 0.015), float3(0.40, 0.25, 0.045), warmth);
    float2 d = p * float2(1.0, 0.88);
    return mix(background, amber, 1.0 - smoothstep(0.32, 1.36, length(d)));
}

fragment half4 amberSunFragment(VertexOut in [[stage_in]],
                                constant float &time [[buffer(0)]],
                                constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float2 size = resolution / min(resolution.x, resolution.y);
    float2 p = uv * size;
    // Move each light independently behind stationary ribs with non-repeating organic drift.
    float2 drift1 = organicDelta2D(time * 0.82, 1.1);
    float2 drift2 = organicDelta2D(time * 0.67, 4.3);
    float2 drift3 = organicDelta2D(time * 0.94, 7.9);
    float2 drift4 = organicDelta2D(time * 0.73, 11.7);
    float rib = fract(p.x * (size.x > 1.0 ? 13.0 : 27.0)) * 2.0 - 1.0;
    float bend = rib * abs(rib);
    float3 color = mix(float3(0.99, 0.966, 0.953), float3(0.94, 0.88, 0.80), uv.y);

    if (size.x > 1.0) {
        // Keep one sun on the right of the short Settings banner.
        p.x += 0.27 * bend;
        float2 sun = float2(size.x * 0.77, 0.50) + drift1 * float2(0.085 * size.x, 0.048);
        float r0 = 0.33 * (1.0 + 0.06 * organicDelta(time * 0.55, 2.5));
        color = amberDisc(float3(0.985, 0.955, 0.94), p - sun, r0);
    } else {
        p.x += 0.15 * bend;
        color = amberDisc(color, p - float2(0.82, size.y * 0.21) + drift1 * float2(0.14, 0.075), 0.225 * (1.0 + 0.07 * organicDelta(time * 0.52, 2.3)));
        color = amberDisc(color, p - float2(0.14, size.y * 0.70) + drift2 * float2(0.13, 0.085), 0.245 * (1.0 + 0.07 * organicDelta(time * 0.61, 5.7)));
        color = amberDisc(color, p - float2(0.80, size.y * 0.58) + drift3 * float2(0.11, 0.070), 0.126 * (1.0 + 0.09 * organicDelta(time * 0.74, 9.1)));
        color = amberDisc(color, p - float2(0.73, size.y * 0.94) + drift4 * float2(0.12, 0.095), 0.235 * (1.0 + 0.06 * organicDelta(time * 0.49, 13.4)));
        color += 0.032 * rib;
    }
    color += 0.025 * (filmGrain(floor(uv * resolution)) - 0.5);
    return half4(half3(color), 1.0);
}

// Paper Shaders 0.0.84, Copyright Lost Coast Labs, Inc. Apache-2.0 (PaperShaders.txt).
// Metal translation of packages/shaders/src/shaders and shader-utils.ts.
// Constants follow docs/src/app/home-thumbnails.ts and the upstream React presets.
constant float TWO_PI = 6.28318530718;
constant float PI = 3.14159265358979323846;
constexpr sampler noiseSampler(coord::normalized, address::clamp_to_edge, filter::linear);

// GLSL mod uses floor, including for negative coordinates.
template <typename T>
static T paperMod(T x, float y) {
    return x - y * floor(x / y);
}

float2 rotate(float2 uv, float th) {
  return float2x2(cos(th), sin(th), -sin(th), cos(th)) * uv;
}

float hash11(float p) {
  p = fract(p * 0.3183099) + 0.1;
  p *= p + 19.19;
  return fract(p * p);
}

float hash21(float2 p) {
  p = fract(p * float2(0.3183099, 0.3678794)) + 0.1;
  p += dot(p, p + 19.19);
  return fract(p.x * p.y);
}

float3 permute(float3 x) { return paperMod(((x * 34.0) + 1.0) * x, 289.0); }
float snoise(float2 v) {
  const float4 C = float4(0.211324865405187, 0.366025403784439,
    -0.577350269189626, 0.024390243902439);
  float2 i = floor(v + dot(v, C.yy));
  float2 x0 = v - i + dot(i, C.xx);
  float2 i1;
  i1 = (x0.x > x0.y) ? float2(1.0, 0.0) : float2(0.0, 1.0);
  float4 x12 = x0.xyxy + C.xxzz;
  x12.xy -= i1;
  i = paperMod(i, 289.0);
  float3 p = permute(permute(i.y + float3(0.0, i1.y, 1.0))
    + i.x + float3(0.0, i1.x, 1.0));
  float3 m = max(0.5 - float3(dot(x0, x0), dot(x12.xy, x12.xy),
      dot(x12.zw, x12.zw)), 0.0);
  m = m * m;
  m = m * m;
  float3 x = 2.0 * fract(p * C.www) - 1.0;
  float3 h = abs(x) - 0.5;
  float3 ox = floor(x + 0.5);
  float3 a0 = x - ox;
  m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);
  float3 g;
  g.x = a0.x * x0.x + h.x * x0.y;
  g.yz = a0.yz * x12.xz + h.yz * x12.yw;
  return 130.0 * dot(m, g);
}

// Screen-space pattern units match a 400-point Paper gallery tile at every preview size.
static float2 patternUV(float2 uv, float2 resolution, float scale) {
    return uv * (resolution / resolution.x) * (4.0 / scale);
}

static float2 objectUV(float2 uv, float2 resolution, float scale, float yOffset = 0.0) {
    return (uv * resolution / min(resolution.x, resolution.y) + float2(0.0, yOffset)) / scale;
}

float valueNoise(float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = hash21(i);
  float b = hash21(i + float2(1.0, 0.0));
  float c = hash21(i + float2(0.0, 1.0));
  float d = hash21(i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float x1 = mix(a, b, u.x);
  float x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}

float noise(float2 n, float2 seedOffset) {
  return valueNoise(n + seedOffset);
}

float2 staticPosition(int i, float t) {
  float a = float(i) * .37;
  float b = .6 + paperMod(float(i), 3.) * .3;
  float c = .8 + paperMod(float(i + 1), 4.) * 0.25;

  float x = sin(t * b + a);
  float y = cos(t * c + a * 1.5);

  return .5 + .5 * float2(x, y);
}

float randomR(texture2d<float> u_noiseTexture, float2 p) {
  float2 uv = floor(p) / 100. + .5;
  return u_noiseTexture.sample(noiseSampler, fract(uv)).r;
}

float2 randomGB(texture2d<float> u_noiseTexture, float2 p) {
  float2 uv = floor(p) / 100. + .5;
  return u_noiseTexture.sample(noiseSampler, fract(uv)).gb;
}

float randomG(texture2d<float> u_noiseTexture, float2 p) {
  float2 uv = floor(p) / 100. + .5;
  return u_noiseTexture.sample(noiseSampler, fract(uv)).g;
}

float valueNoiseG(texture2d<float> u_noiseTexture, float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = randomG(u_noiseTexture, i);
  float b = randomG(u_noiseTexture, i + float2(1.0, 0.0));
  float c = randomG(u_noiseTexture, i + float2(0.0, 1.0));
  float d = randomG(u_noiseTexture, i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float x1 = mix(a, b, u.x);
  float x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}

float valueNoiseRed(texture2d<float> u_noiseTexture, float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = randomR(u_noiseTexture, i);
  float b = randomR(u_noiseTexture, i + float2(1.0, 0.0));
  float c = randomR(u_noiseTexture, i + float2(0.0, 1.0));
  float d = randomR(u_noiseTexture, i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float x1 = mix(a, b, u.x);
  float x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}

// mesh-gradient.ts
namespace meshGradient {
constant float4 u_colors[] = {
    float4(234, 241, 244, 255) / 255.0,
    float4(91, 124, 141, 255) / 255.0,
    float4(143, 169, 158, 255) / 255.0,
    float4(199, 216, 211, 255) / 255.0
};
constant float u_colorsCount = 4.0;
constant float u_distortion = 0.8;
constant float u_swirl = 0.1;
constant float u_grainMixer = 0.0;
constant float u_grainOverlay = 0.0;

float2 getPosition(int i, float t) {
  float a = float(i) * .37;
  float b = .6 + fract(float(i) / 3.) * .9;
  float c = .8 + fract(float(i + 1) / 4.);

  float x = sin(t * b + a);
  float y = cos(t * c + a * 1.5);

  return .5 + .5 * float2(x, y);
}

} // namespace meshGradient

fragment half4 meshGradientFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace meshGradient;
  float u_time = seconds * 1.0;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 1.0);

  float2 uv = v_objectUV;
  uv += .5;
  float2 grainUV = uv * 1000.;

  float mixerGrain = 0.;
  if (u_grainMixer > 0.) {
    mixerGrain = .4 * u_grainMixer * (noise(grainUV, float2(0.)) - .5);
  }

  const float firstFrameOffset = 41.5;
  float t = .5 * (u_time + firstFrameOffset);

  float radius = smoothstep(0., 1., length(uv - .5));
  float center = 1. - radius;
  for (float i = 1.; i <= 2.; i++) {
    uv.x += u_distortion * center / i * sin(t + i * .4 * smoothstep(.0, 1., uv.y)) * cos(.2 * t + i * 2.4 * smoothstep(.0, 1., uv.y));
    uv.y += u_distortion * center / i * cos(t + i * 2. * smoothstep(.0, 1., uv.x));
  }

  float2 uvRotated = uv;
  uvRotated -= float2(.5);
  float angle = 3. * u_swirl * radius;
  uvRotated = rotate(uvRotated, -angle);
  uvRotated += float2(.5);

  float3 color = float3(0.);
  float opacity = 0.;
  float totalWeight = 0.;

  for (int i = 0; i < 10; i++) {
    if (i >= int(u_colorsCount)) break;

    float2 pos = getPosition(i, t) + mixerGrain;
    float3 colorFraction = u_colors[i].rgb * u_colors[i].a;
    float opacityFraction = u_colors[i].a;

    float dist = length(uvRotated - pos);

    dist = pow(dist, 3.5);
    float weight = 1. / (dist + 1e-3);
    color += colorFraction * weight;
    opacity += opacityFraction * weight;
    totalWeight += weight;
  }

  color /= max(1e-4, totalWeight);
  opacity /= max(1e-4, totalWeight);

  if (u_grainOverlay > 0.) {
    float grainOverlay = valueNoise(rotate(grainUV, 1.) + float2(3.));
    grainOverlay = mix(grainOverlay, valueNoise(rotate(grainUV, 2.) + float2(-1.)), .5);
    grainOverlay = pow(grainOverlay, 1.3);

    float grainOverlayV = grainOverlay * 2. - 1.;
    float3 grainOverlayColor = float3(step(0., grainOverlayV));
    float grainOverlayStrength = (u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainOverlayV);
    grainOverlayStrength = pow(grainOverlayStrength, .8);
    color = mix(color, grainOverlayColor, min(1., .35 * grainOverlayStrength));

    opacity += .5 * grainOverlayStrength;
  }
  opacity = clamp(opacity, 0., 1.);

  return half4(half3(color), half(opacity));
}

// static-mesh-gradient.ts
namespace staticMeshGradient {
constant float4 u_colors[] = {
    float4(255, 173, 10, 255) / 255.0,
    float4(98, 0, 255, 255) / 255.0,
    float4(226, 163, 255, 255) / 255.0,
    float4(255, 153, 253, 255) / 255.0
};
constant float u_colorsCount = 4.0;
constant float u_positions = 2.0;
constant float u_waveX = 1.0;
constant float u_waveXShift = 0.6;
constant float u_waveY = 1.0;
constant float u_waveYShift = 0.21;
constant float u_mixing = 0.69;
constant float u_grainMixer = 0.0;
constant float u_grainOverlay = 0.0;

} // namespace staticMeshGradient

fragment half4 staticMeshGradientFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace staticMeshGradient;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = rotate(objectUV(centered, u_resolution, 1.0), 1.5 * PI);

  float2 uv = v_objectUV;
  uv += .5;
  float2 grainUV = uv * 1000.;

  float mixerGrain = 0.;
  if (u_grainMixer > 0.) {
    mixerGrain = .4 * u_grainMixer * (noise(grainUV, float2(0.)) - .5);
  }

  float radius = smoothstep(0., 1., length(uv - .5));
  float center = 1. - radius;
  float phaseX = TWO_PI * u_waveXShift + 0.52 * organicDelta(seconds * 0.74, 2.3);
  float phaseY = TWO_PI * u_waveYShift + 0.48 * organicDelta(seconds * 0.68, 6.7);
  for (float i = 1.; i <= 2.; i++) {
    float localNoise = 0.22 * snoise(uv * (1.3 * i) + 0.16 * organicDrift2D(seconds * 0.42, i * 3.1));
    uv.x += u_waveX * center / i * cos(phaseX + i * 2. * smoothstep(.0, 1., uv.y) + localNoise);
    uv.y += u_waveY * center / i * cos(phaseY + i * 2. * smoothstep(.0, 1., uv.x) - localNoise);
  }

  float3 color = float3(0.);
  float opacity = 0.;
  float totalWeight = 0.;
  float positionSeed = 25. + .33 * u_positions + 0.45 * organicDelta(seconds * 0.46, 9.4);

  float m = clamp(u_mixing, 0., 1.);
  float mixingValue = m < .2 ? -2. * pow(1. - m / .2, 2.)
    : m < .75 ? pow((m - .2) / .55, .6)
    : 1. + 2. * pow((m - .75) / .25, 1.5);
  float mixing = pow(clamp(mixingValue, 0., 1.), .7);
  float power = mix(2., 1., mixing);
  float flatten = 1. / pow(max(mixingValue, 1.), 2.);
  float sharpen = exp2(3. * max(-mixingValue, 0.));

  float weights[10];
  float maxWeight = 1e-20;
  for (int i = 0; i < 10; i++) {
    if (i >= int(u_colorsCount)) break;

    float2 pos = staticPosition(i, positionSeed) + mixerGrain;
    float dist = pow(length(uv - pos), power);

    float w = 1. / (dist + 1e-3);
    float baseSharpness = mix(.0, 8., clamp(w, 0., 1.));
    float sharpness = mix(baseSharpness, 1., mixing);
    w = pow(w, sharpness * flatten);
    weights[i] = w;
    maxWeight = max(maxWeight, w);
  }

  for (int i = 0; i < 10; i++) {
    if (i >= int(u_colorsCount)) break;

    float w = weights[i];
    if (sharpen > 1.) {
      w = pow(w / maxWeight, sharpen);
    }
    color += u_colors[i].rgb * u_colors[i].a * w;
    opacity += u_colors[i].a * w;
    totalWeight += w;
  }

  color /= max(1e-4, totalWeight);
  opacity /= max(1e-4, totalWeight);

  if (u_grainOverlay > 0.) {
    float grainOverlay = valueNoise(rotate(grainUV, 1.) + float2(3.));
    grainOverlay = mix(grainOverlay, valueNoise(rotate(grainUV, 2.) + float2(-1.)), .5);
    grainOverlay = pow(grainOverlay, 1.3);

    float grainOverlayV = grainOverlay * 2. - 1.;
    float3 grainOverlayColor = float3(step(0., grainOverlayV));
    float grainOverlayStrength = (u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainOverlayV);
    grainOverlayStrength = pow(grainOverlayStrength, .8);
    color = mix(color, grainOverlayColor, min(1., .35 * grainOverlayStrength));

    opacity += .5 * grainOverlayStrength;
  }
  opacity = clamp(opacity, 0., 1.);

  return half4(half3(color), half(opacity));
}

// static-radial-gradient.ts
namespace staticRadialGradient {
constant float4 u_colorBack = float4(9, 17, 24, 255) / 255.0;
constant float4 u_colors[] = {
    float4(60, 120, 148, 255) / 255.0,
    float4(120, 174, 186, 255) / 255.0,
    float4(228, 238, 240, 255) / 255.0
};
constant float u_colorsCount = 3.0;
constant float u_radius = 0.65;
constant float u_focalDistance = 0.99;
constant float u_focalAngle = 0.0;
constant float u_falloff = 0.24;
constant float u_mixing = 0.5;
constant float u_distortion = 0.0;
constant float u_distortionShift = 0.0;
constant float u_distortionFreq = 12.0;
constant float u_grainMixer = 0.0;
constant float u_grainOverlay = 0.0;

float blendCurve(float mLinear, float width, float aa, float quadBlend) {
  float t = clamp((mLinear - (0.5 - width - aa)) / (2. * width + 2. * aa), 0., 1.);
  float p = 2. - quadBlend;
  float m = t < 0.5
    ? 0.5 * pow(2. * t, p)
    : 1. - 0.5 * pow(2. * (1. - t), p);
  return mix(m, m * m, 0.5 * quadBlend);
}

} // namespace staticRadialGradient

fragment half4 staticRadialGradientFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace staticRadialGradient;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 1.0, -0.03);

  float2 uv = 2. * v_objectUV;
  float2 grainUV = uv * 1000.;

  float2 center = 0.055 * organicDelta2D(seconds * 0.52, 9.1);
  float angleRad = -(u_focalAngle + 90.) * PI / 180.
                 + 0.22 * seconds + 1.45 * organicDelta(seconds * 0.58, 3.4);
  float focalDist = u_focalDistance * (1.0 + 0.12 * organicDelta(seconds * 0.47, 7.2));
  float2 focalPoint = center + float2(cos(angleRad), sin(angleRad)) * focalDist;
  float radius = u_radius * (1.0 + 0.04 * organicDelta(seconds * 0.39, 11.8));

  float2 c_to_uv = uv - center;
  float2 f_to_uv = uv - focalPoint;
  float2 f_to_c = center - focalPoint;
  float r = length(c_to_uv);

  float fragAngle = atan2(c_to_uv.y, c_to_uv.x);
  float angleDiff = fract((fragAngle - angleRad + PI) / TWO_PI) * TWO_PI - PI;

  float halfAngle = acos(clamp(radius / max(focalDist, 1e-4), 0.0, 1.0));
  float e0 = 0.6 * PI, e1 = halfAngle;
  float lo = min(e0, e1), hi = max(e0, e1);
  float s  = smoothstep(lo, hi, abs(angleDiff));
  float isInSector = (e1 >= e0) ? (1.0 - s) : s;

  float a = dot(f_to_uv, f_to_uv);
  float b = -2.0 * dot(f_to_uv, f_to_c);
  float c = dot(f_to_c, f_to_c) - radius * radius;

  float discriminant = b * b - 4.0 * a * c;
  float t = 1.0;

  if (discriminant >= 0.0) {
    float sqrtD = sqrt(discriminant);
    float div = max(1e-4, 2.0 * a);
    float t0 = (-b - sqrtD) / div;
    float t1 = (-b + sqrtD) / div;
    t = max(t0, t1);
    if (t < 0.0) t = 0.0;
  }

  float dist = length(f_to_uv);
  float normalized = dist / max(1e-4, length(f_to_uv * t));
  float shape = clamp(normalized, 0.0, 1.0);

  float falloffMapped = mix(.2 + .8 * max(0., u_falloff + 1.), mix(1., 15., u_falloff * u_falloff), step(.0, u_falloff));

  float falloffExp = mix(falloffMapped, 1., shape);
  shape = pow(shape, falloffExp);
  shape = 1. - clamp(shape, 0., 1.);

  float outerMask = .002;
  float outer = 1.0 - smoothstep(radius - outerMask, radius + outerMask, r);
  outer = mix(outer, 1., isInSector);

  shape = mix(0., shape, outer);
  shape *= 1. - smoothstep(radius - .01, radius, r);

  float angle = atan2(f_to_uv.y, f_to_uv.x);
  shape -= pow(u_distortion, 2.) * shape * pow(abs(sin(PI * clamp(length(f_to_uv) - 0.2 + u_distortionShift, 0.0, 1.0))), 4.0) * (sin(u_distortionFreq * angle) + cos(floor(0.65 * u_distortionFreq) * angle));

  float mixerGrain = 0.;
  if (u_grainMixer > 0.) {
    mixerGrain = .4 * u_grainMixer * (noise(grainUV, float2(0.)) - .5);
  }

  float mixer = shape * u_colorsCount + mixerGrain;
  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;

  float outerShape = 0.;
  float quadBlend = clamp((u_mixing - 0.5) * 2., 0., 1.);
  float edgeWidth = clamp(u_mixing, 0., .5);
  float colorWidth = edgeWidth + max(u_mixing - 1., 0.);
  for (int i = 1; i < 11; i++) {
    if (i > int(u_colorsCount)) break;
    float mLinear = clamp(mixer - float(i - 1), 0.0, 1.0);

    float aa = fwidth(mLinear);
    float m = blendCurve(mLinear, colorWidth, aa, quadBlend);

    if (i == 1) {
      outerShape = blendCurve(mLinear, edgeWidth, aa, quadBlend);
    }

    float4 c = u_colors[i - 1];
    c.rgb *= c.a;
    gradient = mix(gradient, c, m);
  }

  float3 color = gradient.rgb * outerShape;
  float opacity = gradient.a * outerShape;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1.0 - opacity);
  opacity = opacity + u_colorBack.a * (1.0 - opacity);

  if (u_grainOverlay > 0.) {
    float grainOverlay = valueNoise(rotate(grainUV, 1.) + float2(3.));
    grainOverlay = mix(grainOverlay, valueNoise(rotate(grainUV, 2.) + float2(-1.)), .5);
    grainOverlay = pow(grainOverlay, 1.3);

    float grainOverlayV = grainOverlay * 2. - 1.;
    float3 grainOverlayColor = float3(step(0., grainOverlayV));
    float grainOverlayStrength = (u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainOverlayV);
    grainOverlayStrength = pow(grainOverlayStrength, .8);
    color = mix(color, grainOverlayColor, min(1., .35 * grainOverlayStrength));

    opacity += .5 * grainOverlayStrength;
  }
  opacity = clamp(opacity, 0., 1.);

  return half4(half3(color), half(opacity));
}

// dithering.ts
namespace dithering {
constant float u_originX = 0.5;
constant float u_originY = 0.5;
constant float u_worldWidth = 0.0;
constant float u_worldHeight = 0.0;
constant float u_fit = 0.0;
constant float u_scale = 0.32;
constant float u_rotation = 0.0;
constant float u_offsetX = 0.0;
constant float u_offsetY = 0.0;
constant float u_pxSize = 2.0;
constant float4 u_colorBack = float4(10, 14, 18, 255) / 255.0;
constant float4 u_colorFront = float4(90, 143, 168, 255) / 255.0;
constant float u_shape = 1.0; // Paper simplex pattern fills the entire view.
constant float u_type = 3.0;

float getSimplexNoise(float2 uv, float t) {
  float noise = .5 * snoise(uv - float2(0., .3 * t));
  noise += .5 * snoise(2. * uv + float2(0., .32 * t));

  return noise;
}

constant int bayer2x2[4] = {0, 2, 3, 1};
constant int bayer4x4[16] = {
0, 8, 2, 10,
12, 4, 14, 6,
3, 11, 1, 9,
15, 7, 13, 5
};

constant int bayer8x8[64] = {
0, 32, 8, 40, 2, 34, 10, 42,
48, 16, 56, 24, 50, 18, 58, 26,
12, 44, 4, 36, 14, 46, 6, 38,
60, 28, 52, 20, 62, 30, 54, 22,
3, 35, 11, 43, 1, 33, 9, 41,
51, 19, 59, 27, 49, 17, 57, 25,
15, 47, 7, 39, 13, 45, 5, 37,
63, 31, 55, 23, 61, 29, 53, 21
};

float getBayerValue(float2 uv, int size) {
  int2 pos = int2(fract(uv / float(size)) * float(size));
  int index = pos.y * size + pos.x;

  if (size == 2) {
    return float(bayer2x2[index]) / 4.0;
  } else if (size == 4) {
    return float(bayer4x4[index]) / 16.0;
  } else if (size == 8) {
    return float(bayer8x8[index]) / 64.0;
  }
  return 0.0;
}

} // namespace dithering

fragment half4 ditheringFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace dithering;
  float u_time = seconds * 1.0;
  float u_pixelRatio = u_resolution.x / 400.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);

  float t = .5 * u_time;

  float pxSize = u_pxSize * u_pixelRatio;
  float2 pxSizeUV = gl_FragCoord.xy - .5 * u_resolution;
  pxSizeUV /= pxSize;
  float2 canvasPixelizedUV = (floor(pxSizeUV) + .5) * pxSize;
  float2 normalizedUV = canvasPixelizedUV / u_resolution;

  float2 ditheringNoiseUV = canvasPixelizedUV;
  float2 shapeUV = normalizedUV;

  float2 boxOrigin = float2(.5 - u_originX, u_originY - .5);
  float2 givenBoxSize = float2(u_worldWidth, u_worldHeight);
  givenBoxSize = max(givenBoxSize, float2(1.)) * u_pixelRatio;
  float r = u_rotation * PI / 180.;
  float2x2 graphicRotation = float2x2(cos(r), sin(r), -sin(r), cos(r));

  float patternBoxRatio = givenBoxSize.x / givenBoxSize.y;
  float2 boxSize = float2(
  (u_worldWidth == 0.) ? u_resolution.x : givenBoxSize.x,
  (u_worldHeight == 0.) ? u_resolution.y : givenBoxSize.y
  );

  if (u_shape > 3.5) {
    float2 objectBoxSize = float2(0.);
    // fit = none
    objectBoxSize.x = min(boxSize.x, boxSize.y);
    if (u_fit == 1.) { // fit = contain
      objectBoxSize.x = min(u_resolution.x, u_resolution.y);
    } else if (u_fit == 2.) { // fit = cover
      objectBoxSize.x = max(u_resolution.x, u_resolution.y);
    }
    objectBoxSize.y = objectBoxSize.x;
    float2 objectWorldScale = u_resolution.xy / objectBoxSize;

    shapeUV *= objectWorldScale;
    shapeUV += boxOrigin * (objectWorldScale - 1.);
    shapeUV += float2(-u_offsetX, u_offsetY);
    shapeUV /= u_scale;
    shapeUV = graphicRotation * shapeUV;
  } else {
    float2 patternBoxSize = float2(0.);
    // fit = none
    patternBoxSize.x = patternBoxRatio * min(boxSize.x / patternBoxRatio, boxSize.y);
    float patternWorldNoFitBoxWidth = patternBoxSize.x;
    if (u_fit == 1.) { // fit = contain
      patternBoxSize.x = patternBoxRatio * min(u_resolution.x / patternBoxRatio, u_resolution.y);
    } else if (u_fit == 2.) { // fit = cover
      patternBoxSize.x = patternBoxRatio * max(u_resolution.x / patternBoxRatio, u_resolution.y);
    }
    patternBoxSize.y = patternBoxSize.x / patternBoxRatio;
    float2 patternWorldScale = u_resolution.xy / patternBoxSize;

    shapeUV += float2(-u_offsetX, u_offsetY) / patternWorldScale;
    shapeUV += boxOrigin;
    shapeUV -= boxOrigin / patternWorldScale;
    shapeUV *= u_resolution.xy;
    shapeUV /= u_pixelRatio;
    if (u_fit > 0.) {
      shapeUV *= (patternWorldNoFitBoxWidth / patternBoxSize.x);
    }
    shapeUV /= u_scale;
    shapeUV = graphicRotation * shapeUV;
    shapeUV += boxOrigin / patternWorldScale;
    shapeUV -= boxOrigin;
    shapeUV += .5;
  }

  float shape = 0.;
  if (u_shape < 1.5) {
    // Simplex noise
    shapeUV *= .001;

    shape = 0.5 + 0.5 * getSimplexNoise(shapeUV, t);
    shape = smoothstep(0.3, 0.9, shape);

  } else if (u_shape < 2.5) {
    // Warp
    shapeUV *= .003;

    for (float i = 1.0; i < 6.0; i++) {
      shapeUV.x += 0.6 / i * cos(i * 2.5 * shapeUV.y + t);
      shapeUV.y += 0.6 / i * cos(i * 1.5 * shapeUV.x + t);
    }

    shape = .15 / max(0.001, abs(sin(t - shapeUV.y - shapeUV.x)));
    shape = smoothstep(0.02, 1., shape);

  } else if (u_shape < 3.5) {
    // Dots
    shapeUV *= .05;

    float stripeIdx = floor(2. * shapeUV.x / TWO_PI);
    float rand = hash11(stripeIdx * 10.);
    rand = sign(rand - .5) * pow(.1 + abs(rand), .4);
    shape = sin(shapeUV.x) * cos(shapeUV.y - 5. * rand * t);
    shape = pow(abs(shape), 6.);

  } else if (u_shape < 4.5) {
    // Sine wave
    shapeUV *= 4.;

    float wave = cos(.5 * shapeUV.x - 2. * t) * sin(1.5 * shapeUV.x + t) * (.75 + .25 * cos(3. * t));
    shape = 1. - smoothstep(-1., 1., shapeUV.y + wave);

  } else if (u_shape < 5.5) {
    // Ripple

    float dist = length(shapeUV);
    float waves = sin(pow(dist, 1.7) * 7. - 3. * t) * .5 + .5;
    shape = waves;

  } else if (u_shape < 6.5) {
    // Swirl

    float l = length(shapeUV);
    float angle = 6. * atan2(shapeUV.y, shapeUV.x) + 4. * t;
    float twist = 1.2;
    float offset = 1. / pow(max(l, 1e-6), twist) + angle / TWO_PI;
    float mid = smoothstep(0., 1., pow(l, twist));
    shape = mix(0., fract(offset), mid);

  } else {
    // Sphere
    shapeUV *= 2.;

    float d = 1. - pow(length(shapeUV), 2.);
    float3 pos = float3(shapeUV, sqrt(max(0., d)));
    float3 lightPos = normalize(float3(cos(1.5 * t), .8, sin(1.25 * t)));
    shape = .5 + .5 * dot(lightPos, pos);
    shape *= step(0., d);
  }

  int type = int(floor(u_type));
  float dithering = 0.0;

  switch (type) {
    case 1: {
      dithering = step(hash21(ditheringNoiseUV), shape);
    } break;
    case 2:
    dithering = getBayerValue(pxSizeUV, 2);
    break;
    case 3:
    dithering = getBayerValue(pxSizeUV, 4);
    break;
    default :
    dithering = getBayerValue(pxSizeUV, 8);
    break;
  }

  dithering -= .5;
  float res = step(.5, shape + dithering);

  float3 fgColor = u_colorFront.rgb * u_colorFront.a;
  float fgOpacity = u_colorFront.a;
  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  float bgOpacity = u_colorBack.a;

  float3 color = fgColor * res;
  float opacity = fgOpacity * res;

  color += bgColor * (1. - opacity);
  opacity += bgOpacity * (1. - opacity);

  return half4(half3(color), half(opacity));
}

// grain-gradient.ts
namespace grainGradient {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(115, 0, 255, 255) / 255.0,
    float4(235, 168, 255, 255) / 255.0,
    float4(0, 191, 255, 255) / 255.0,
    float4(42, 0, 255, 255) / 255.0
};
constant float u_colorsCount = 4.0;
constant float u_softness = 0.5;
constant float u_intensity = 0.5;
constant float u_noise = 0.25;
constant float u_shape = 4.0;
constant float u_worldWidth = 0.0;
constant float u_worldHeight = 0.0;
constant float u_fit = 1.0;
constant float u_scale = 1.0;
constant float u_rotation = 0.0;
constant float u_offsetX = 0.0;
constant float u_offsetY = 0.0;

float valueNoiseR(texture2d<float> u_noiseTexture, float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = randomR(u_noiseTexture, i);
  float b = randomR(u_noiseTexture, i + float2(1.0, 0.0));
  float c = randomR(u_noiseTexture, i + float2(0.0, 1.0));
  float d = randomR(u_noiseTexture, i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float x1 = mix(a, b, u.x);
  float x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}
float4 fbmR(texture2d<float> u_noiseTexture, float2 n0, float2 n1, float2 n2, float2 n3) {
  float amplitude = 0.2;
  float4 total = float4(0.);
  for (int i = 0; i < 3; i++) {
    n0 = rotate(n0, 0.3);
    n1 = rotate(n1, 0.3);
    n2 = rotate(n2, 0.3);
    n3 = rotate(n3, 0.3);
    total.x += valueNoiseR(u_noiseTexture, n0) * amplitude;
    total.y += valueNoiseR(u_noiseTexture, n1) * amplitude;
    total.z += valueNoiseR(u_noiseTexture, n2) * amplitude;
    total.z += valueNoiseR(u_noiseTexture, n3) * amplitude;
    n0 *= 1.99;
    n1 *= 1.99;
    n2 *= 1.99;
    n3 *= 1.99;
    amplitude *= 0.6;
  }
  return total;
}

float2 truchet(float2 uv, float idx){
  idx = fract(((idx - .5) * 2.));
  if (idx > 0.75) {
    uv = float2(1.0) - uv;
  } else if (idx > 0.5) {
    uv = float2(1.0 - uv.x, uv.y);
  } else if (idx > 0.25) {
    uv = 1.0 - float2(1.0 - uv.x, uv.y);
  }
  return uv;
}

} // namespace grainGradient

fragment half4 grainGradientFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace grainGradient;
  float u_time = seconds * 1.5;
  float u_pixelRatio = u_resolution.x / 400.0;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 1.0);
  float2 v_objectBoxSize = float2(min(u_resolution.x, u_resolution.y));
  float2 v_patternBoxSize = u_resolution;

  const float firstFrameOffset = 7.;
  float t = .1 * (u_time + firstFrameOffset);

  float2 shape_uv = float2(0.);
  float2 grain_uv = float2(0.);

  float r = u_rotation * PI / 180.;
  float cr = cos(r);
  float sr = sin(r);
  float2x2 graphicRotation = float2x2(cr, sr, -sr, cr);
  float2 graphicOffset = float2(-u_offsetX, u_offsetY);

  if (u_shape > 3.5) {
    shape_uv = v_objectUV;
    grain_uv = shape_uv;

    // apply inverse transform to grain_uv so it respects the originXY
    grain_uv = transpose(graphicRotation) * grain_uv;
    grain_uv *= u_scale;
    grain_uv -= graphicOffset;
    grain_uv *= v_objectBoxSize;
    grain_uv *= .7;
  } else {
    shape_uv = .5 * v_patternUV;
    grain_uv = 100. * v_patternUV;

    // apply inverse transform to grain_uv so it respects the originXY
    grain_uv = transpose(graphicRotation) * grain_uv;
    grain_uv *= u_scale;
    if (u_fit > 0.) {
      float2 givenBoxSize = float2(u_worldWidth, u_worldHeight);
      givenBoxSize = max(givenBoxSize, float2(1.)) * u_pixelRatio;
      float patternBoxRatio = givenBoxSize.x / givenBoxSize.y;
      float2 patternBoxGivenSize = float2(
      (u_worldWidth == 0.) ? u_resolution.x : givenBoxSize.x,
      (u_worldHeight == 0.) ? u_resolution.y : givenBoxSize.y
      );
      patternBoxRatio = patternBoxGivenSize.x / patternBoxGivenSize.y;
      float patternBoxNoFitBoxWidth = patternBoxRatio * min(patternBoxGivenSize.x / patternBoxRatio, patternBoxGivenSize.y);
      grain_uv /= (patternBoxNoFitBoxWidth / v_patternBoxSize.x);
    }
    float2 patternBoxScale = u_resolution.xy / v_patternBoxSize;
    grain_uv -= graphicOffset / patternBoxScale;
    grain_uv *= 1.6;
  }

  float shape = 0.;

  if (u_shape < 1.5) {
    // Sine wave

    float wave = cos(.5 * shape_uv.x - 4. * t) * sin(1.5 * shape_uv.x + 2. * t) * (.75 + .25 * cos(6. * t));
    shape = 1. - smoothstep(-1., 1., shape_uv.y + wave);

  } else if (u_shape < 2.5) {
    // Grid (dots)

    float stripeIdx = floor(2. * shape_uv.x / TWO_PI);
    float rand = hash11(stripeIdx * 100.);
    rand = sign(rand - .5) * pow(4. * abs(rand), .3);
    shape = sin(shape_uv.x) * cos(shape_uv.y - 5. * rand * t);
    shape = pow(abs(shape), 4.);

  } else if (u_shape < 3.5) {
    // Truchet pattern

    float n2 = valueNoiseR(u_noiseTexture, shape_uv * .4 - 3.75 * t);
    shape_uv.x += 10.;
    shape_uv *= .6;

    float2 tile = truchet(fract(shape_uv), randomR(u_noiseTexture, floor(shape_uv)));

    float distance1 = length(tile);
    float distance2 = length(tile - float2(1.));

    n2 -= .5;
    n2 *= .1;
    shape = smoothstep(.2, .55, distance1 + n2) * (1. - smoothstep(.45, .8, distance1 - n2));
    shape += smoothstep(.2, .55, distance2 + n2) * (1. - smoothstep(.45, .8, distance2 - n2));

    shape = pow(shape, 1.5);

  } else if (u_shape < 4.5) {
    // Corners

    shape_uv *= .6;
    float2 outer = float2(.5);

    float2 bl = smoothstep(float2(0.), outer, shape_uv + float2(.1 + .1 * sin(3. * t), .2 - .1 * sin(5.25 * t)));
    float2 tr = smoothstep(float2(0.), outer, 1. - shape_uv);
    shape = 1. - bl.x * bl.y * tr.x * tr.y;

    shape_uv = -shape_uv;
    bl = smoothstep(float2(0.), outer, shape_uv + float2(.1 + .1 * sin(3. * t), .2 - .1 * cos(5.25 * t)));
    tr = smoothstep(float2(0.), outer, 1. - shape_uv);
    shape -= bl.x * bl.y * tr.x * tr.y;

    shape = 1. - smoothstep(0., 1., shape);

  } else if (u_shape < 5.5) {
    // Ripple

    shape_uv *= 2.;
    float dist = length(.4 * shape_uv);
    float waves = sin(pow(dist, 1.2) * 5. - 3. * t) * .5 + .5;
    shape = waves;

  } else if (u_shape < 6.5) {
    // Blob

    t *= 2.;

    float2 f1_traj = .25 * float2(1.3 * sin(t), .2 + 1.3 * cos(.6 * t + 4.));
    float2 f2_traj = .2 * float2(1.2 * sin(-t), 1.3 * sin(1.6 * t));
    float2 f3_traj = .25 * float2(1.7 * cos(-.6 * t), cos(-1.6 * t));
    float2 f4_traj = .3 * float2(1.4 * cos(.8 * t), 1.2 * sin(-.6 * t - 3.));

    shape = .5 * pow(1. - clamp(0., 1., length(shape_uv + f1_traj)), 5.);
    shape += .5 * pow(1. - clamp(0., 1., length(shape_uv + f2_traj)), 5.);
    shape += .5 * pow(1. - clamp(0., 1., length(shape_uv + f3_traj)), 5.);
    shape += .5 * pow(1. - clamp(0., 1., length(shape_uv + f4_traj)), 5.);

    shape = smoothstep(.0, .9, shape);
    float edge = smoothstep(.25, .3, shape);
    shape = mix(.0, shape, edge);

  } else {
    // Sphere

    shape_uv *= 2.;
    float d = 1. - pow(length(shape_uv), 2.);
    float3 pos = float3(shape_uv, sqrt(max(d, 0.)));
    float3 lightPos = normalize(float3(cos(1.5 * t), .8, sin(1.25 * t)));
    shape = .5 + .5 * dot(lightPos, pos);
    shape *= step(0., d);
  }

  float baseNoise = snoise(grain_uv * .5);
  float4 fbmVals = fbmR(u_noiseTexture,
  .002 * grain_uv + 10.,
  .003 * grain_uv,
  .001 * grain_uv,
  rotate(.4 * grain_uv, 2.)
  );
  float grainDist = baseNoise * snoise(grain_uv * .2) - fbmVals.x - fbmVals.y;
  float rawNoise = .75 * baseNoise - fbmVals.w - fbmVals.z;
  float noise = clamp(rawNoise, 0., 1.);

  shape += u_intensity * 2. / u_colorsCount * (grainDist + .5);
  shape += u_noise * 10. / u_colorsCount * noise;

  float aa = fwidth(shape);

  shape = clamp(shape - .5 / u_colorsCount, 0., 1.);
  float totalShape = smoothstep(0., u_softness + 2. * aa, clamp(shape * u_colorsCount, 0., 1.));
  float mixer = shape * (u_colorsCount - 1.);

  int cntStop = int(u_colorsCount) - 1;
  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;
  for (int i = 1; i < 7; i++) {
    if (i > cntStop) break;

    float localT = clamp(mixer - float(i - 1), 0., 1.);
    localT = smoothstep(.5 - .5 * u_softness - aa, .5 + .5 * u_softness + aa, localT);

    float4 c = u_colors[i];
    c.rgb *= c.a;
    gradient = mix(gradient, c, localT);
  }

  float3 color = gradient.rgb * totalShape;
  float opacity = gradient.a * totalShape;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1.0 - opacity);
  opacity = opacity + u_colorBack.a * (1.0 - opacity);

  return half4(half3(color), half(opacity));
}

// dot-orbit.ts
namespace dotOrbit {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(255, 201, 107, 255) / 255.0,
    float4(255, 98, 0, 255) / 255.0,
    float4(255, 47, 0, 255) / 255.0,
    float4(66, 17, 0, 255) / 255.0,
    float4(26, 0, 0, 255) / 255.0
};
constant float u_colorsCount = 5.0;
constant float u_stepsPerColor = 4.0;
constant float u_size = 1.0;
constant float u_sizeRange = 0.0;
constant float u_spreading = 1.0;

float3 voronoiShape(texture2d<float> u_noiseTexture, float2 uv, float time) {
  float2 i_uv = floor(uv);
  float2 f_uv = fract(uv);

  float spreading = .25 * u_spreading;

  float minDist = 1.;
  float2 randomizer = float2(0.);
  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      float2 tileOffset = float2(float(x), float(y));
      float2 rand = randomGB(u_noiseTexture, i_uv + tileOffset);
      float2 cellCenter = float2(.5 + 1e-4);
      float cellSeed = rand.x * 19.7 + rand.y * 37.3;
      float2 wander = organicDrift2D(time * 0.55 + cellSeed, cellSeed * 0.37);
      cellCenter += spreading * 1.15 * wander;
      float dist = length(tileOffset + cellCenter - f_uv);
      if (dist < minDist) {
        minDist = dist;
        randomizer = rand;
      }
    }
  }

  return float3(minDist, randomizer);
}

} // namespace dotOrbit

fragment half4 dotOrbitFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace dotOrbit;
  float u_time = seconds * 1.5;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.45);

  float2 shape_uv = v_patternUV;
  shape_uv *= 1.5;

  const float firstFrameOffset = -10.;
  float t = u_time + firstFrameOffset;

  float3 voronoi = voronoiShape(u_noiseTexture, shape_uv, t) + 1e-4;

  float radius = .25 * u_size - .5 * u_sizeRange * voronoi[2];
  float dist = voronoi[0];
  float edgeWidth = fwidth(dist);
  float dots = 1. - smoothstep(radius - edgeWidth, radius + edgeWidth, dist);

  float shape = voronoi[1];

  float mixer = (shape - .5 / u_colorsCount) * u_colorsCount;
  float steps = max(1., u_stepsPerColor);

  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;
  for (int i = 1; i < 10; i++) {
    if (i >= int(u_colorsCount)) break;
    float localT = clamp(mixer - float(i - 1), 0.0, 1.0);
    localT = round(localT * steps) / steps;
    float4 c = u_colors[i];
    c.rgb *= c.a;
    gradient = mix(gradient, c, localT);
  }

  if ((mixer < 0.) || (mixer > (u_colorsCount - 1.))) {
    float localT = mixer + 1.;
    if (mixer > (u_colorsCount - 1.)) {
      localT = mixer - (u_colorsCount - 1.);
    }
    localT = round(localT * steps) / steps;
    float4 cFst = u_colors[0];
    cFst.rgb *= cFst.a;
    float4 cLast = u_colors[int(u_colorsCount - 1.)];
    cLast.rgb *= cLast.a;
    gradient = mix(cLast, cFst, localT);
  }

  float3 color = gradient.rgb * dots;
  float opacity = gradient.a * dots;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1. - opacity);
  opacity = opacity + u_colorBack.a * (1. - opacity);

  return half4(half3(color), half(opacity));
}

// dot-grid.ts
namespace dotGrid {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colorFill = float4(255, 255, 255, 255) / 255.0;
constant float4 u_colorStroke = float4(255, 170, 0, 255) / 255.0;
constant float u_dotSize = 3.6;
constant float u_gapX = 20.0;
constant float u_gapY = 20.0;
constant float u_strokeWidth = 0.0;
constant float u_sizeRange = 0.0;
constant float u_opacityRange = 0.0;
constant float u_shape = 0.0;

float polygon(float2 p, float N, float rot) {
  float a = atan2(p.x, p.y) + rot;
  float r = TWO_PI / float(N);

  return cos(floor(.5 + a / r) * r - a) * length(p);
}

} // namespace dotGrid

fragment half4 dotGridFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace dotGrid;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 1.0);

  // x100 is a default multiplier between vertex and fragmant shaders
  // we use it to avoid UV presision issues
  float2 shape_uv = 100. * v_patternUV;

  float2 gap = max(abs(float2(u_gapX, u_gapY)), float2(1e-6));
  float2 grid = fract(shape_uv / gap) + 1e-4;
  float2 grid_idx = floor(shape_uv / gap);
  float sizeRandomizer = .5 + .8 * snoise(2. * float2(grid_idx.x * 100., grid_idx.y));
  float opacity_randomizer = .5 + .7 * snoise(2. * float2(grid_idx.y, grid_idx.x));

  float2 center = float2(0.5) - 1e-3;
  float2 p = (grid - center) * float2(u_gapX, u_gapY);

  float baseSize = u_dotSize * (1. - sizeRandomizer * u_sizeRange);
  // Organic 2D noise field drifting across the grid so dots visibly swell, dim, and glow.
  float isLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 windA = float2(seconds * 0.32, -seconds * 0.21) + 0.85 * organicDrift2D(seconds * 0.52, 2.1);
  float2 windB = float2(-seconds * 0.19, seconds * 0.28) + 0.65 * organicDrift2D(seconds * 0.41, 8.3);
  float field = 0.62 * snoise(grid_idx * 0.115 + windA) + 0.38 * snoise(grid_idx * 0.22 + windB);
  float energy = clamp(0.5 + 0.55 * field, 0.0, 1.0);
  baseSize *= mix(1.0, mix(0.26, 1.85, energy), isLive);
  float strokeWidth = u_strokeWidth * (1. - sizeRandomizer * u_sizeRange);

  float dist;
  if (u_shape < 0.5) {
    // Circle
    dist = length(p);
  } else if (u_shape < 1.5) {
    // Diamond
    strokeWidth *= 1.5;
    dist = polygon(1.5 * p, 4., .25 * PI);
  } else if (u_shape < 2.5) {
    // Square
    dist = polygon(1.03 * p, 4., 1e-3);
  } else {
    // Triangle
    strokeWidth *= 1.5;
    p = p * 2. - 1.;
    p *= .9;
    p.y = 1. - p.y;
    p.y -= .75 * baseSize;
    dist = polygon(p, 3., 1e-3);
  }

  float edgeWidth = fwidth(dist);
  float shapeOuter = 1. - smoothstep(baseSize - edgeWidth, baseSize + edgeWidth, dist - strokeWidth);
  float shapeInner = 1. - smoothstep(baseSize - edgeWidth, baseSize + edgeWidth, dist);
  float stroke = shapeOuter - shapeInner;

  float dotOpacity = clamp(1. - opacity_randomizer * u_opacityRange, 0., 1.);
  dotOpacity *= mix(1.0, mix(0.22, 1.0, energy), isLive);
  stroke *= dotOpacity;
  shapeInner *= dotOpacity;

  stroke *= u_colorStroke.a;
  shapeInner *= u_colorFill.a;

  float3 dotTint = mix(u_colorFill.rgb, mix(float3(0.62, 0.68, 0.80), float3(1.0, 0.86, 0.60), smoothstep(0.45, 0.92, energy)), isLive);
  float halo = exp(-dist * dist / max(baseSize * baseSize * 3.2, 1.0)) * smoothstep(0.58, 0.96, energy) * 0.28 * isLive;

  float3 color = float3(0.);
  color += stroke * u_colorStroke.rgb;
  color += shapeInner * dotTint + halo * float3(1.0, 0.78, 0.45);
  color += (1. - shapeInner - stroke) * u_colorBack.rgb * u_colorBack.a;

  float opacity = 0.;
  opacity += stroke;
  opacity += shapeInner;
  opacity += (1. - opacity) * u_colorBack.a;

  return half4(half3(color), half(opacity));
}

// warp.ts
namespace warp {
constant float4 u_colors[] = {
    float4(15, 23, 21, 255) / 255.0,
    float4(76, 122, 111, 255) / 255.0,
    float4(22, 34, 31, 255) / 255.0,
    float4(47, 90, 84, 255) / 255.0
};
constant float u_colorsCount = 4.0;
constant float u_proportion = 0.45;
constant float u_softness = 1.0;
constant float u_shape = 0.0;
constant float u_shapeScale = 0.1;
constant float u_distortion = 0.25;
constant float u_swirl = 0.8;
constant float u_swirlIterations = 10.0;

} // namespace warp

fragment half4 warpFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace warp;
  float u_time = seconds * 1.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.6);

  float2 uv = v_patternUV;
  uv *= .5;

  const float firstFrameOffset = 118.;
  float t = 0.0625 * (u_time + firstFrameOffset);

  float n1 = valueNoiseG(u_noiseTexture, uv * 1. + t);
  float n2 = valueNoiseG(u_noiseTexture, uv * 2. - t);
  float angle = n1 * TWO_PI;
  uv.x += 4. * u_distortion * n2 * cos(angle);
  uv.y += 4. * u_distortion * n2 * sin(angle);

  float swirl = u_swirl;
  for (int i = 1; i <= 20; i++) {
    if (i >= int(u_swirlIterations)) break;
    float iFloat = float(i);
    uv.x += swirl / iFloat * cos(t + iFloat * 1.5 * uv.y);
    uv.y += swirl / iFloat * cos(t + iFloat * 1. * uv.x);
  }

  float proportion = u_proportion;

  float shape = 0.;
  if (u_shape < .5) {
    float2 checksShape_uv = uv * (.5 + 3.5 * u_shapeScale);
    shape = .5 + .5 * sin(checksShape_uv.x) * cos(checksShape_uv.y);
    shape += .48 * sign(proportion - .5) * pow(abs(proportion - .5), .5);
  } else if (u_shape < 1.5) {
    float2 stripesShape_uv = uv * (2. * u_shapeScale);
    float f = fract(stripesShape_uv.y);
    shape = smoothstep(.0, .55, f) * (1.0 - smoothstep(.45, 1., f));
    shape += .48 * sign(proportion - .5) * pow(abs(proportion - .5), .5);
  } else {
    float shapeScaling = 5. * (1. - u_shapeScale);
    float e0 = 0.45 - shapeScaling;
    float e1 = 0.55 + shapeScaling;
    shape = smoothstep(min(e0, e1), max(e0, e1), 1.0 - uv.y + 0.3 * (proportion - 0.5));
  }

  float mixer = shape * (u_colorsCount - 1.);
  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;
  float aa = fwidth(shape);
  for (int i = 1; i < 10; i++) {
    if (i >= int(u_colorsCount)) break;
    float m = clamp(mixer - float(i - 1), 0.0, 1.0);

    float localMixerStart = floor(m);
    float softness = .5 * u_softness + fwidth(m);
    float smoothed = smoothstep(max(0., .5 - softness - aa), min(1., .5 + softness + aa), m - localMixerStart);
    float stepped = localMixerStart + smoothed;

    m = mix(stepped, m, u_softness);

    float4 c = u_colors[i];
    c.rgb *= c.a;
    gradient = mix(gradient, c, m);
  }

  float3 color = gradient.rgb;
  float opacity = gradient.a;

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// spiral.ts
namespace spiral {
constant float4 u_colorBack = float4(0, 20, 41, 255) / 255.0;
constant float4 u_colorFront = float4(121, 209, 255, 255) / 255.0;
constant float u_density = 1.0;
constant float u_distortion = 0.0;
constant float u_strokeWidth = 0.5;
constant float u_strokeCap = 0.0;
constant float u_strokeTaper = 0.0;
constant float u_noise = 0.0;
constant float u_noiseFrequency = 0.3;
constant float u_softness = 0.0;

} // namespace spiral

fragment half4 spiralFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace spiral;
  float u_time = seconds * 2.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.5);

  float2 uv = 2. * v_patternUV;

  float t = u_time * 0.72 + 1.15 * organicDelta(seconds * 0.62, 5.1);
  float r = max(length(uv), 1e-6);
  float density = clamp(u_density, 0., 1.);
  float l = pow(r, density);
  float angle = atan2(uv.y, uv.x) - t;
  float angleNormalised = angle / TWO_PI;

  if (u_noise > 0.) {
    angleNormalised += .125 * u_noise * snoise(16. * pow(u_noiseFrequency, 3.) * uv + 0.22 * organicDelta2D(seconds * 0.48, 2.3));
  }

  float offset = l + angleNormalised;
  offset -= u_distortion * (sin(4. * l - .5 * t) * cos(PI + l + .5 * t));
  float stripe = fract(offset);

  float shape = 2. * abs(stripe - .5);

  float2 uvDx = dfdx(uv);
  float2 uvDy = dfdy(uv);
  float rGrad = max(r, 1e-3);
  float2 angleGrad = float2(uv.x * uvDx.y - uv.y * uvDx.x, uv.x * uvDy.y - uv.y * uvDy.x) / rGrad / rGrad / TWO_PI;
  float smoothOffset = offset - angle / TWO_PI;
  float2 offsetGrad = float2(dfdx(smoothOffset), dfdy(smoothOffset)) + angleGrad;
  float fw = length(offsetGrad);
  float pixelSize = fw;
  float softness = u_softness;

  float cap = sqrt(sqrt(density)) * clamp(u_strokeCap, 0., 1.);
  if (cap > 0.) {
    float capDensity = max(density, 1e-3);
    float radialGrad = capDensity * l / r;
    float widthFix = radialGrad / length(float2(radialGrad, 1. / (TWO_PI * r)));
    widthFix = mix(1., widthFix, sqrt(cap));
    float strokeDist = .5 * (1. - shape) * widthFix;
    float halfWidth = .5 * clamp(u_strokeWidth, 0., 1.);
    float capU = (1. - cap) * halfWidth;
    float capAngle = t - TWO_PI * (capU - u_distortion * sin(4. * capU - .5 * t) * cos(PI + capU + .5 * t));
    float2 capCenter = pow(capU, 1. / capDensity) * float2(cos(capAngle), sin(capAngle));
    float capDist = length(uv - capCenter) * max(capDensity * pow(.5, capDensity - 1.), 1.);
    float blend = max(cap * halfWidth, 1e-4);
    capDist += (1. - cap) * halfWidth;
    float h = clamp(.5 + .5 * (capDist - strokeDist) / blend, 0., 1.);
    float dist = mix(capDist, strokeDist, h) - blend * h * (1. - h);
    float capShape = 1. - 2. * dist;
    float distPixel = length(float2(dfdx(dist), dfdy(dist)));
    float grow = step(shape, capShape);
    pixelSize = mix(pixelSize, mix(distPixel, fw * widthFix, step(1., h)), grow);
    float2 capGrad = float2(dfdx(capDist), dfdy(capDist));
    float2 strokeGrad = widthFix * offsetGrad;
    float side = clamp(4. * sin(TWO_PI * stripe), -1., 1.);
    float blended = length(mix(capGrad, sign(side) * strokeGrad, h));
    float crossing = length(float2((1. - h) * length(capGrad), h * length(strokeGrad)));
    softness *= mix(crossing, blended, abs(side) * (1. - smoothstep(.1, .5, u_softness))) / max(fw, 1e-5);
    shape = max(shape, capShape);
  }

  float minWidth = min(pixelSize, .5);
  float baseWidth = clamp(u_strokeWidth, minWidth, 1. - minWidth);
  float taper = clamp(u_strokeTaper, -1., 1.);
  float taperFactor = 1. - max(taper, 0.) * l - max(-taper, 0.) * (1. - l);
  float taperCut = .5 * minWidth / max(baseWidth, 1e-5);
  float taperPixel = max(fwidth(taperFactor), 1e-5);
  float taperSoftness = abs(taper) * u_softness;
  float taperEnd = clamp((taperFactor - taperCut + .5 * taperPixel) / (taperPixel + taperSoftness), 0., 1.);
  taperEnd = mix(taperEnd, taperEnd * taperEnd * (3. - 2. * taperEnd), taperSoftness / (taperSoftness + taperPixel));
  float strokeWidth = min(max(baseWidth * taperFactor, minWidth), 1.);
  float width = 1. - strokeWidth;

  float edge = clamp((shape - width + pixelSize + softness) / (2. * (pixelSize + softness)), 0., 1.);
  float res = mix(edge, edge * edge * (3. - 2. * edge), softness / (softness + pixelSize));
  res *= taperEnd;
  res = mix(res, 1., clamp(1. - width / max(pixelSize, 1e-4), 0., 1.));
  res = mix(res, clamp(u_strokeWidth, 0., 1.) * clamp(taperFactor, 0., 1.), smoothstep(.3, .7, fw));

  float3 fgColor = u_colorFront.rgb * u_colorFront.a;
  float fgOpacity = u_colorFront.a;
  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  float bgOpacity = u_colorBack.a;

  float3 color = fgColor * res;
  float opacity = fgOpacity * res;

  float3 colorLinear = pow(u_colorFront.rgb, float3(2.2)) * opacity + pow(u_colorBack.rgb, float3(2.2)) * bgOpacity * (1. - opacity);

  color += bgColor * (1. - opacity);
  opacity += bgOpacity * (1. - opacity);

  colorLinear = pow(colorLinear / max(opacity, 1e-4), float3(1. / 2.2)) * opacity;
  color = mix(color, colorLinear, pixelSize / (pixelSize + softness));

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// swirl.ts
namespace swirl {
constant float4 u_colorBack = float4(51, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(255, 209, 209, 255) / 255.0,
    float4(255, 138, 138, 255) / 255.0,
    float4(102, 0, 0, 255) / 255.0
};
constant float u_colorsCount = 3.0;
constant float u_bandCount = 4.0;
constant float u_twist = 0.1;
constant float u_center = 0.2;
constant float u_proportion = 0.5;
constant float u_softness = 0.0;
constant float u_noise = 0.2;
constant float u_noiseFrequency = 0.4;

} // namespace swirl

fragment half4 swirlFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace swirl;
  float u_time = seconds * 0.32;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 1.0);

  float2 shape_uv = v_objectUV;

  float l = length(shape_uv);
  l = max(1e-4, l);

  float t = u_time * 0.85 + 0.55 * organicDelta(seconds * 0.52, 8.4);

  float angle = ceil(u_bandCount) * atan2(shape_uv.y, shape_uv.x) + t;
  float angle_norm = angle / TWO_PI;

  float twist = 3. * max(u_twist, 0.);
  float twistPow = min(pow(l, -twist), 1e4);
  float offset = twistPow + angle_norm;
  float offsetAA = fwidth(twistPow) + min(fwidth(angle_norm), fwidth(fract(angle_norm + .5)));

  float shape = fract(offset);
  shape = 1. - abs(2. * shape - 1.);
  if (u_noise > 0.) {
    shape += u_noise * snoise(15. * pow(u_noiseFrequency, 2.) * shape_uv + 0.24 * organicDelta2D(seconds * 0.44, 4.1));
  }

  float midPow = pow(l, twist);
  float mid = smoothstep(.2, .2 + max(.8 * u_center, fwidth(midPow)), midPow);
  shape = mix(0., shape, mid);
  shape = max(shape, 0.);
  float shapeAA = max(2. * offsetAA * mid, fwidth(shape));

  float proportion = clamp(u_proportion, 0., 1.);
  float exponent = mix(.25, 1., proportion * 2.);
  exponent = mix(exponent, 10., max(0., proportion * 2. - 1.));
  float lift = clamp(-u_proportion, 0., 1.);
  float shapeScale = (1. - lift) * clamp(2. - u_proportion, 0., 1.);
  float aa = clamp(u_colorsCount * exponent * pow(max(shape, 1e-3), exponent - 1.) * shapeAA * shapeScale, 1e-4, 1.);
  shape = lift + shapeScale * pow(shape, exponent);

  float mixer = shape * u_colorsCount;
  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;

  float outerShape = 0.;
  for (int i = 1; i < 11; i++) {
    if (i > int(u_colorsCount)) break;

    float m = clamp(mixer - float(i - 1), 0., 1.);
    m = smoothstep(.5 - .5 * u_softness - aa, .5 + .5 * u_softness + aa, m);

    if (i == 1) {
      outerShape = m;
    }

    float4 c = u_colors[i - 1];
    c.rgb *= c.a;
    gradient = mix(gradient, c, m);
  }

  float midAA = .1 * fwidth(twistPow);
  float outerMid = smoothstep(.2, .2 + midAA, midPow);
  outerShape = mix(0., outerShape, outerMid);

  float3 color = gradient.rgb * outerShape;
  float opacity = gradient.a * outerShape;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1.0 - opacity);
  opacity = opacity + u_colorBack.a * (1.0 - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// waves.ts
namespace waves {
constant float4 u_colorFront = float4(255, 187, 0, 255) / 255.0;
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float u_shape = 0.0;
constant float u_frequency = 0.5;
constant float u_amplitude = 0.5;
constant float u_spacing = 1.2;
constant float u_proportion = 0.1;
constant float u_softness = 0.0;

} // namespace waves

fragment half4 wavesFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace waves;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.55);

  float2 shape_uv = v_patternUV;
  shape_uv *= 4.;
  float isLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 waveDrift = float2(seconds * 0.22, seconds * 0.07) + 0.48 * organicDrift2D(seconds * 0.48, 3.7);
  float n1 = snoise(shape_uv * float2(0.26, 0.34) + waveDrift);
  float n2 = snoise(shape_uv * float2(0.58, 0.22) - waveDrift * 0.63);
  shape_uv.x -= (0.24 * seconds + 0.58 * n1) * isLive;
  shape_uv.y += 0.32 * n2 * isLive;

  float wave = .5 * cos(shape_uv.x * u_frequency * TWO_PI);
  float zigzag = 2. * abs(fract(shape_uv.x * u_frequency) - .5);
  float irregular = sin(shape_uv.x * .25 * u_frequency * TWO_PI) * cos(shape_uv.x * u_frequency * TWO_PI);
  float irregular2 = .75 * (sin(shape_uv.x * u_frequency * TWO_PI) + .5 * cos(shape_uv.x * .5 * u_frequency * TWO_PI));

  float offset = mix(zigzag, wave, smoothstep(0., 1., u_shape));
  offset = mix(offset, irregular, smoothstep(1., 2., u_shape));
  offset = mix(offset, irregular2, smoothstep(2., 3., u_shape));
  offset *= 2. * u_amplitude * (1.0 + 0.28 * n1 * isLive);

  float spacing = (.001 + u_spacing);
  float shape = .5 + .5 * sin((shape_uv.y + offset) * PI / spacing);

  float aa = .0001 + fwidth(shape);
  float dc = 1. - clamp(u_proportion, 0., 1.);
  float e0 = dc - u_softness - aa;
  float e1 = dc + u_softness + aa;
  float res = smoothstep(min(e0, e1), max(e0, e1), shape);

  float3 fgColor = u_colorFront.rgb * u_colorFront.a;
  float fgOpacity = u_colorFront.a;
  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  float bgOpacity = u_colorBack.a;

  float3 color = fgColor * res;
  float opacity = fgOpacity * res;

  color += bgColor * (1. - opacity);
  opacity += bgOpacity * (1. - opacity);

  return half4(half3(color), half(opacity));
}

// neuro-noise.ts
namespace neuroNoise {
constant float4 u_colorFront = float4(230, 240, 245, 255) / 255.0;
constant float4 u_colorMid = float4(106, 155, 181, 255) / 255.0;
constant float4 u_colorBack = float4(9, 14, 20, 255) / 255.0;
constant float u_brightness = 0.05;
constant float u_contrast = 0.3;

float neuroShape(float2 uv, float t) {
  float2 sine_acc = float2(0.);
  float2 res = float2(0.);
  float scale = 8.;

  for (int j = 0; j < 15; j++) {
    uv = rotate(uv, 1.);
    sine_acc = rotate(sine_acc, 1.);
    float2 layer = uv * scale + float(j) + sine_acc - t;
    sine_acc += sin(layer);
    res += (.5 + .5 * cos(layer)) / scale;
    scale *= (1.2);
  }
  return res.x + res.y;
}

} // namespace neuroNoise

fragment half4 neuroNoiseFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace neuroNoise;
  float u_time = seconds * 1.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.8);

  float2 shape_uv = v_patternUV;
  shape_uv *= .13;

  float t = .5 * u_time;

  float noise = neuroShape(shape_uv, t);

  noise = (1. + u_brightness) * noise * noise;
  noise = pow(noise, .7 + 6. * u_contrast);
  noise = min(1.4, noise);

  float blend = smoothstep(0.7, 1.4, noise);

  float4 frontC = u_colorFront;
  frontC.rgb *= frontC.a;
  float4 midC = u_colorMid;
  midC.rgb *= midC.a;
  float4 blendFront = mix(midC, frontC, blend);

  float safeNoise = max(noise, 0.0);
  float3 color = blendFront.rgb * safeNoise;
  float opacity = clamp(blendFront.a * safeNoise, 0., 1.);

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1. - opacity);
  opacity = opacity + u_colorBack.a * (1. - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// perlin-noise.ts
namespace perlinNoise {
constant float4 u_colorFront = float4(252, 207, 247, 255) / 255.0;
constant float4 u_colorBack = float4(99, 42, 213, 255) / 255.0;
constant float u_proportion = 0.35;
constant float u_softness = 0.1;
constant float u_octaveCount = 1.0;
constant float u_persistence = 1.0;
constant float u_lacunarity = 1.5;

float hash31(float3 p) {
  p = fract(p * 0.3183099) + 0.1;
  p += dot(p, p.yzx + 19.19);
  return fract(p.x * (p.y + p.z));
}

float3 gradientPredefined(float hash) {
  int idx = int(hash * 12.0) % 12;

  if (idx == 0) return float3(1, 1, 0);
  if (idx == 1) return float3(-1, 1, 0);
  if (idx == 2) return float3(1, -1, 0);
  if (idx == 3) return float3(-1, -1, 0);
  if (idx == 4) return float3(1, 0, 1);
  if (idx == 5) return float3(-1, 0, 1);
  if (idx == 6) return float3(1, 0, -1);
  if (idx == 7) return float3(-1, 0, -1);
  if (idx == 8) return float3(0, 1, 1);
  if (idx == 9) return float3(0, -1, 1);
  if (idx == 10) return float3(0, 1, -1);
  return float3(0, -1, -1);// idx == 11
}

float interpolateSafe(float v000, float v001, float v010, float v011,
float v100, float v101, float v110, float v111, float3 t) {
  t = clamp(t, 0.0, 1.0);

  float v00 = mix(v000, v100, t.x);
  float v01 = mix(v001, v101, t.x);
  float v10 = mix(v010, v110, t.x);
  float v11 = mix(v011, v111, t.x);

  float v0 = mix(v00, v10, t.y);
  float v1 = mix(v01, v11, t.y);

  return mix(v0, v1, t.z);
}

float3 fade(float3 t) {
  return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

float perlinNoise(float3 position, float seed) {
  position += float3(seed * 127.1, seed * 311.7, seed * 74.7);

  float3 i = floor(position);
  float3 f = fract(position);
  float h000 = hash31(i);
  float h001 = hash31(i + float3(0, 0, 1));
  float h010 = hash31(i + float3(0, 1, 0));
  float h011 = hash31(i + float3(0, 1, 1));
  float h100 = hash31(i + float3(1, 0, 0));
  float h101 = hash31(i + float3(1, 0, 1));
  float h110 = hash31(i + float3(1, 1, 0));
  float h111 = hash31(i + float3(1, 1, 1));
  float3 g000 = gradientPredefined(h000);
  float3 g001 = gradientPredefined(h001);
  float3 g010 = gradientPredefined(h010);
  float3 g011 = gradientPredefined(h011);
  float3 g100 = gradientPredefined(h100);
  float3 g101 = gradientPredefined(h101);
  float3 g110 = gradientPredefined(h110);
  float3 g111 = gradientPredefined(h111);
  float v000 = dot(g000, f - float3(0, 0, 0));
  float v001 = dot(g001, f - float3(0, 0, 1));
  float v010 = dot(g010, f - float3(0, 1, 0));
  float v011 = dot(g011, f - float3(0, 1, 1));
  float v100 = dot(g100, f - float3(1, 0, 0));
  float v101 = dot(g101, f - float3(1, 0, 1));
  float v110 = dot(g110, f - float3(1, 1, 0));
  float v111 = dot(g111, f - float3(1, 1, 1));

  float3 u = fade(f);
  return interpolateSafe(v000, v001, v010, v011, v100, v101, v110, v111, u);
}

float p_noise(float3 position, int octaveCount, float persistence, float lacunarity) {
  float value = 0.0;
  float amplitude = 1.0;
  float frequency = 10.0;
  octaveCount = clamp(octaveCount, 1, 8);

  for (int i = 0; i < octaveCount; i++) {
    float seed = float(i) * 0.7319;
    value += perlinNoise(position * frequency, seed) * amplitude;
    amplitude *= persistence;
    frequency *= lacunarity;
  }
  return value;
}

float get_max_amp(float persistence, float octaveCount) {
  persistence = clamp(persistence * 0.999, 0.0, 0.999);
  octaveCount = clamp(octaveCount, 1.0, 8.0);

  return (1.0 - pow(persistence, octaveCount)) / max(1e-4, (1.0 - persistence));
}

} // namespace perlinNoise

fragment half4 perlinNoiseFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace perlinNoise;
  float u_time = seconds * 0.55;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.8);

  float2 uv = v_patternUV;
  uv *= .5;

  float t = .2 * u_time;

  float3 p = float3(uv, t);

  float octCount = floor(u_octaveCount);
  float noise = p_noise(p, int(octCount), u_persistence, u_lacunarity);

  float max_amp = get_max_amp(u_persistence, octCount);
  float noise_normalized = clamp((noise + max_amp) / max(1e-4, (2. * max_amp)) + (u_proportion - .5), 0.0, 1.0);
  float sharpness = max(u_softness, 0.);
  float smooth_w = 0.5 * max(fwidth(noise_normalized), 0.001);
  float res = smoothstep(
  .5 - .5 * sharpness - smooth_w,
  .5 + .5 * sharpness + smooth_w,
  noise_normalized
  );

  float3 fgColor = u_colorFront.rgb * u_colorFront.a;
  float fgOpacity = u_colorFront.a;
  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  float bgOpacity = u_colorBack.a;

  float3 color = fgColor * res;
  float opacity = fgOpacity * res;

  color += bgColor * (1. - opacity);
  opacity += bgOpacity * (1. - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// simplex-noise.ts
namespace simplexNoise {
constant float4 u_colors[] = {
    float4(92, 122, 130, 255) / 255.0,
    float4(214, 224, 218, 255) / 255.0,
    float4(168, 191, 169, 255) / 255.0,
    float4(229, 217, 195, 255) / 255.0,
    float4(246, 244, 238, 255) / 255.0
};
constant float u_colorsCount = 5.0;
constant float u_stepsPerColor = 2.0;
constant float u_softness = 0.0;

float getNoise(float2 uv, float t) {
  float noise = .5 * snoise(uv - float2(0., .3 * t));
  noise += .5 * snoise(2. * uv + float2(0., .32 * t));

  return noise;
}

float steppedSmooth(float m, float steps, float softness) {
  float stepT = floor(m * steps) / steps;
  float f = m * steps - floor(m * steps);
  float fw = steps * fwidth(m);
  float s = clamp(softness, 0., .5);
  float smoothed = smoothstep(.5 - s, min(1., .5 + s + fw), f);
  smoothed = mix(smoothed, f, clamp(2. * softness - 1., 0., 1.));
  return stepT + smoothed / steps;
}

} // namespace simplexNoise

fragment half4 simplexNoiseFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace simplexNoise;
  float u_time = seconds * 0.5;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.4);

  float2 shape_uv = v_patternUV;
  shape_uv *= .1;

  float t = .2 * u_time;

  float shape = .5 + .5 * getNoise(shape_uv, t);

  float mixer = (shape - .5 / u_colorsCount) * u_colorsCount;

  float steps = max(1., u_stepsPerColor);

  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;
  for (int i = 1; i < 10; i++) {
    if (i >= int(u_colorsCount)) break;

    float localM = clamp(mixer - float(i - 1), 0., 1.);
    localM = steppedSmooth(localM, steps, u_softness);

    float4 c = u_colors[i];
    c.rgb *= c.a;
    gradient = mix(gradient, c, localM);
  }

  if ((mixer < 0.) || (mixer > (u_colorsCount - 1.))) {
    float localM = mixer + 1.;
    if (mixer > (u_colorsCount - 1.)) {
      localM = mixer - (u_colorsCount - 1.);
    }
    localM = steppedSmooth(localM, steps, u_softness);
    float4 cFst = u_colors[0];
    cFst.rgb *= cFst.a;
    float4 cLast = u_colors[int(u_colorsCount - 1.)];
    cLast.rgb *= cLast.a;
    gradient = mix(cLast, cFst, localM);
  }

  float3 color = gradient.rgb;
  float opacity = gradient.a;

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// voronoi.ts
namespace voronoi {
constant float u_scale = 0.35;
constant float4 u_colors[] = {
    float4(255, 130, 71, 255) / 255.0,
    float4(255, 229, 61, 255) / 255.0
};
constant float u_colorsCount = 2.0;
constant float u_stepsPerColor = 3.0;
constant float4 u_colorGlow = float4(255, 255, 255, 255) / 255.0;
constant float4 u_colorGap = float4(46, 0, 0, 255) / 255.0;
constant float u_distortion = 0.4;
constant float u_gap = 0.04;
constant float u_glow = 0.0;

float4 voronoi(texture2d<float> u_noiseTexture, float2 x, float t) {
  float2 ip = floor(x);
  float2 fp = fract(x);

  float2 mg, mr;
  float md = 8.;
  float rand = 0.;

  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      float2 g = float2(float(i), float(j));
      float2 o = randomGB(u_noiseTexture, ip + g);
      float raw_hash = o.x;
      o = .5 + u_distortion * sin(t + TWO_PI * o);
      float2 r = g + o - fp;
      float d = dot(r, r);

      if (d < md) {
        md = d;
        mr = r;
        mg = g;
        rand = raw_hash;
      }
    }
  }

  md = 8.;
  for (int j = -2; j <= 2; j++) {
    for (int i = -2; i <= 2; i++) {
      float2 g = mg + float2(float(i), float(j));
      float2 o = randomGB(u_noiseTexture, ip + g);
      o = .5 + u_distortion * sin(t + TWO_PI * o);
      float2 r = g + o - fp;
      if (dot(mr - r, mr - r) > .00001) {
        md = min(md, dot(.5 * (mr + r), normalize(r - mr)));
      }
    }
  }

  return float4(md, mr, rand);
}

} // namespace voronoi

fragment half4 voronoiFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace voronoi;
  float u_time = seconds * 0.5;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.35);

  float2 shape_uv = v_patternUV;
  shape_uv *= 1.25;

  float t = u_time;

  float4 voronoiRes = voronoi::voronoi(u_noiseTexture, shape_uv, t);

  float shape = clamp(voronoiRes.w, 0., 1.);
  float mixer = (shape - .5 / u_colorsCount) * u_colorsCount;
  float steps = max(1., u_stepsPerColor);

  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;
  for (int i = 1; i < 5; i++) {
    if (i >= int(u_colorsCount)) break;
    float localT = clamp(mixer - float(i - 1), 0.0, 1.0);
    localT = round(localT * steps) / steps;
    float4 c = u_colors[i];
    c.rgb *= c.a;
    gradient = mix(gradient, c, localT);
  }

  if ((mixer < 0.) || (mixer > (u_colorsCount - 1.))) {
    float localT = mixer + 1.;
    if (mixer > (u_colorsCount - 1.)) {
      localT = mixer - (u_colorsCount - 1.);
    }
    localT = round(localT * steps) / steps;
    float4 cFst = u_colors[0];
    cFst.rgb *= cFst.a;
    float4 cLast = u_colors[int(u_colorsCount - 1.)];
    cLast.rgb *= cLast.a;
    gradient = mix(cLast, cFst, localT);
  }

  float3 cellColor = gradient.rgb;
  float cellOpacity = gradient.a;

  float glows = length(voronoiRes.yz * u_glow);
  glows = pow(glows, 1.5);

  float3 color = mix(cellColor, u_colorGlow.rgb * u_colorGlow.a, u_colorGlow.a * glows);
  float opacity = cellOpacity + u_colorGlow.a * glows;

  float edge = voronoiRes.x;
  float smoothEdge = .02 / (2. * u_scale) * (1. + .5 * u_gap);
  edge = smoothstep(u_gap - smoothEdge, u_gap + smoothEdge, edge);

  color = mix(u_colorGap.rgb * u_colorGap.a, color, edge);
  opacity = mix(u_colorGap.a, opacity, edge);

  return half4(half3(color), half(opacity));
}

// pulsing-border.ts
namespace pulsingBorder {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(13, 193, 253, 255) / 255.0,
    float4(217, 21, 239, 255) / 255.0,
    float4(255, 63, 46, 204) / 255.0
};
constant float u_colorsCount = 3.0;
constant float u_roundness = 0.25;
constant float u_thickness = 0.1;
constant float u_marginLeft = 0.0;
constant float u_marginRight = 0.0;
constant float u_marginTop = 0.0;
constant float u_marginBottom = 0.0;
constant float u_aspectRatio = 0.0;
constant float u_softness = 0.75;
constant float u_intensity = 0.2;
constant float u_bloom = 0.25;
constant float u_spotSize = 0.5;
constant float u_spots = 4.0;
constant float u_pulse = 0.25;
constant float u_smoke = 0.3;
constant float u_smokeSize = 0.6;

float beat(float time) {
  float first = pow(abs(sin(time * TWO_PI)), 10.);
  float second = pow(abs(sin((time - .15) * TWO_PI)), 10.);

  return clamp(first + 0.6 * second, 0.0, 1.0);
}

float sst(float edge0, float edge1, float x) {
  return smoothstep(edge0, edge1, x);
}

float roundedBox(float2 uv, float2 halfSize, float distance, float cornerDistance, float thickness, float softness) {
  float borderDistance = abs(distance);
  float aa = 2. * fwidth(distance);
  float border = 1. - sst(min(mix(thickness, -thickness, softness), thickness + aa), max(mix(thickness, -thickness, softness), thickness + aa), borderDistance);
  float cornerFadeCircles = 0.;
  cornerFadeCircles = mix(1., cornerFadeCircles, sst(0., 1., length((uv + halfSize) / thickness)));
  cornerFadeCircles = mix(1., cornerFadeCircles, sst(0., 1., length((uv - float2(-halfSize.x, halfSize.y)) / thickness)));
  cornerFadeCircles = mix(1., cornerFadeCircles, sst(0., 1., length((uv - float2(halfSize.x, -halfSize.y)) / thickness)));
  cornerFadeCircles = mix(1., cornerFadeCircles, sst(0., 1., length((uv - halfSize) / thickness)));
  aa = fwidth(cornerDistance);
  float cornerFade = sst(0., mix(aa, thickness, softness), cornerDistance);
  cornerFade *= cornerFadeCircles;
  border += cornerFade;
  return border;
}

} // namespace pulsingBorder

fragment half4 pulsingBorderFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace pulsingBorder;
  float u_time = seconds * 1.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_patternUV = patternUV(centered, u_resolution, 0.6);
  float2 v_responsiveUV = centered / 0.6;
  float2 v_responsiveBoxGivenSize = u_resolution;

  const float firstFrameOffset = 109.;
  float t = 1.2 * (u_time + firstFrameOffset);

  float2 borderUV = v_responsiveUV;
  float pulse = u_pulse * beat(.18 * u_time);

  float canvasRatio = v_responsiveBoxGivenSize.x / v_responsiveBoxGivenSize.y;
  float2 halfSize = float2(.5);
  borderUV.x *= max(canvasRatio, 1.);
  borderUV.y /= min(canvasRatio, 1.);
  halfSize.x *= max(canvasRatio, 1.);
  halfSize.y /= min(canvasRatio, 1.);

  float mL = u_marginLeft;
  float mR = u_marginRight;
  float mT = u_marginTop;
  float mB = u_marginBottom;
  float mX = mL + mR;
  float mY = mT + mB;

  if (u_aspectRatio > 0.) {
    float shapeRatio = canvasRatio * (1. - mX) / max(1. - mY, 1e-6);
    float freeX = shapeRatio > 1. ? (1. - mX) * (1. - 1. / max(abs(shapeRatio), 1e-6)) : 0.;
    float freeY = shapeRatio < 1. ? (1. - mY) * (1. - shapeRatio) : 0.;
    mL += freeX * 0.5;
    mR += freeX * 0.5;
    mT += freeY * 0.5;
    mB += freeY * 0.5;
    mX = mL + mR;
    mY = mT + mB;
  }

  float thickness = .5 * u_thickness * min(halfSize.x, halfSize.y);

  halfSize.x *= (1. - mX);
  halfSize.y *= (1. - mY);

  float2 centerShift = float2(
  (mL - mR) * max(canvasRatio, 1.) * 0.5,
  (mB - mT) / min(canvasRatio, 1.) * 0.5
  );

  borderUV -= centerShift;
  halfSize -= mix(thickness, 0., u_softness);

  float radius = mix(0., min(halfSize.x, halfSize.y), u_roundness);
  float2 d = abs(borderUV) - halfSize + radius;
  float outsideDistance = length(max(d, .0001)) - radius;
  float insideDistance = min(max(d.x, d.y), .0001);
  float cornerDistance = abs(min(max(d.x, d.y) - .45 * radius, .0));
  float distance = outsideDistance + insideDistance;

  float borderThickness = mix(thickness, 3. * thickness, u_softness);
  float border = roundedBox(borderUV, halfSize, distance, cornerDistance, borderThickness, u_softness);
  border = pow(border, 1. + u_softness);

  float2 smokeUV = .3 * u_smokeSize * v_patternUV;
  float smoke = clamp(3. * valueNoiseG(u_noiseTexture, 2.7 * smokeUV + .5 * t), 0., 1.);
  smoke -= valueNoiseG(u_noiseTexture, 3.4 * smokeUV - .5 * t);
  float smokeThickness = thickness + .2;
  smokeThickness = min(.4, max(smokeThickness, .1));
  smoke *= roundedBox(borderUV, halfSize, distance, cornerDistance, smokeThickness, 1.);
  smoke = 30. * smoke * smoke;
  smoke *= mix(0., .5, pow(u_smoke, 2.));
  smoke *= mix(1., pulse, u_pulse);
  smoke = clamp(smoke, 0., 1.);
  border += smoke;

  border = clamp(border, 0., 1.);

  float3 blendColor = float3(0.);
  float blendAlpha = 0.;
  float3 addColor = float3(0.);
  float addAlpha = 0.;

  float bloom = 4. * u_bloom;
  float intensity = 1. + (1. + 4. * u_softness) * u_intensity;

  float angle = atan2(borderUV.y, borderUV.x) / TWO_PI;

  float spotShrink = clamp(1. + u_spotSize, 0., 1.);
  float spotGrow = max(u_spotSize, 0.);
  spotGrow = .6 * spotGrow * spotGrow;

  for (int colorIdx = 0; colorIdx < 5; colorIdx++) {
    if (colorIdx >= int(u_colorsCount)) break;
    float colorIdxF = float(colorIdx);

    float3 c = u_colors[colorIdx].rgb * u_colors[colorIdx].a;
    float a = u_colors[colorIdx].a;

    for (int spotIdx = 0; spotIdx < 4; spotIdx++) {
      if (spotIdx >= int(u_spots)) break;
      float spotIdxF = float(spotIdx);

      float2 randVal = randomGB(u_noiseTexture, float2(spotIdxF * 10. + 2., 40. + colorIdxF));

      float time = (.1 + .15 * abs(sin(spotIdxF * (2. + colorIdxF)) * cos(spotIdxF * (2. + 2.5 * colorIdxF)))) * t + randVal.x * 3.;
      time *= mix(1., -1., step(.5, randVal.y));

      float mask = .5 + .5 * mix(
      sin(t + spotIdxF * (5. - 1.5 * colorIdxF)),
      cos(t + spotIdxF * (3. + 1.3 * colorIdxF)),
      step(paperMod(colorIdxF, 2.), .5)
      );

      float p = clamp(2. * u_pulse - randVal.x, 0., 1.);
      mask = mix(mask, pulse, p);

      float atg1 = fract(angle + time);
      float spotSize = (.05 + .05 * randVal.x) * spotShrink + spotGrow;
      spotSize = max(mix(spotSize, .1, p), 1e-3);
      float sector = sst(.5 - spotSize, .5, atg1) * (1. - sst(.5, .5 + spotSize, atg1));
      sector *= spotShrink;

      sector *= mask;
      sector *= border;
      sector *= intensity;
      sector = clamp(sector, 0., 1.);

      float3 srcColor = c * sector;
      float srcAlpha = a * sector;

      blendColor += ((1. - blendAlpha) * srcColor);
      blendAlpha = blendAlpha + (1. - blendAlpha) * srcAlpha;
      addColor += srcColor;
      addAlpha += srcAlpha;
    }
  }

  float3 accumColor = mix(blendColor, addColor, bloom);
  float accumAlpha = mix(blendAlpha, addAlpha, bloom);
  accumAlpha = clamp(accumAlpha, 0., 1.);

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  float3 color = accumColor + (1. - accumAlpha) * bgColor;
  float opacity = accumAlpha + (1. - accumAlpha) * u_colorBack.a;

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// metaballs.ts
namespace metaballs {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(110, 51, 204, 255) / 255.0,
    float4(255, 85, 0, 255) / 255.0,
    float4(255, 193, 5, 255) / 255.0,
    float4(255, 200, 0, 255) / 255.0,
    float4(245, 133, 255, 255) / 255.0
};
constant float u_colorsCount = 5.0;
constant float u_size = 0.83;
constant float u_count = 8.0;

float noise(texture2d<float> u_noiseTexture, float x) {
  float i = floor(x);
  float f = fract(x);
  float u = f * f * (3.0 - 2.0 * f);
  float2 p0 = float2(i, 0.0);
  float2 p1 = float2(i + 1.0, 0.0);
  return mix(randomR(u_noiseTexture, p0), randomR(u_noiseTexture, p1), u);
}

float getBallShape(float2 uv, float2 c, float p) {
  float s = .5 * length(uv - c);
  s = 1. - clamp(s, 0., 1.);
  s = pow(s, p);
  return s;
}

} // namespace metaballs

fragment half4 metaballsFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace metaballs;
  float u_time = seconds * 1.5;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 1.0);

  float2 shape_uv = v_objectUV;

  shape_uv += .5;

  const float firstFrameOffset = 2503.4;
  float t = .2 * (u_time + firstFrameOffset);

  float3 totalColor = float3(0.);
  float totalShape = 0.;
  float totalOpacity = 0.;

  for (int i = 0; i < 20; i++) {
    if (i >= int(ceil(u_count))) break;

    float idxFract = float(i) / float(20);
    float angle = TWO_PI * idxFract;

    float speed = 1. - .2 * idxFract;
    float noiseX = noise(u_noiseTexture, angle * 10. + float(i) + t * speed);
    float noiseY = noise(u_noiseTexture, angle * 20. + float(i) - t * speed);

    float2 pos = float2(.5) + 1e-4 + .9 * (float2(noiseX, noiseY) - .5);

    int safeIndex = i % int(u_colorsCount + 0.5);
    float4 ballColor = u_colors[safeIndex];
    ballColor.rgb *= ballColor.a;

    float sizeFrac = 1.;
    if (float(i) > floor(u_count - 1.)) {
      sizeFrac *= fract(u_count);
    }

    float shape = getBallShape(shape_uv, pos, 45. - 30. * u_size * sizeFrac);
    shape *= pow(u_size, .2);
    shape = smoothstep(0., 1., shape);

    totalColor += ballColor.rgb * shape;
    totalShape += shape;
    totalOpacity += ballColor.a * shape;
  }

  totalColor /= max(totalShape, 1e-4);
  totalOpacity /= max(totalShape, 1e-4);

  float edge_width = fwidth(totalShape);
  float finalShape = smoothstep(.4, .4 + edge_width, totalShape);

  float3 color = totalColor * finalShape;
  float opacity = totalOpacity * finalShape;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1. - opacity);
  opacity = opacity + u_colorBack.a * (1. - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// color-panels.ts
namespace colorPanels {
constant float u_scale = 0.75;
constant float4 u_colors[] = {
    float4(255, 157, 0, 255) / 255.0,
    float4(253, 79, 48, 255) / 255.0,
    float4(128, 155, 255, 255) / 255.0,
    float4(109, 46, 255, 255) / 255.0,
    float4(51, 58, 255, 255) / 255.0,
    float4(241, 92, 255, 255) / 255.0,
    float4(255, 213, 87, 255) / 255.0
};
constant float u_colorsCount = 7.0;
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float u_density = 3.0;
constant float u_angle1 = 0.0;
constant float u_angle2 = 0.0;
constant float u_length = 1.1;
constant bool u_edges = false;
constant float u_blur = 0.0;
constant float u_fadeIn = 1.0;
constant float u_fadeOut = 0.3;
constant float u_gradient = 0.0;

constant float zLimit = .5;

float3 getPanel(float angle, float2 uv, float2 uvPx, float invLength, float aa) {
  float sinA = sin(angle);
  float cosA = cos(angle);

  float denom = sinA - uv.y * cosA;
  if (abs(denom) < 1e-4) return float3(0.);

  float z = uv.y / denom;

  if (z <= 0. || z > zLimit) return float3(0.);

  float zRatio = z / zLimit;
  float panelMap = 1. - zRatio;
  float x = uv.x * (cosA * z + 1.) * invLength;

  float zOffset = zRatio - .5;
  float left = -.5 + zOffset * u_angle1;
  float right = .5 - zOffset * u_angle2;
  float invDenom = 1. / denom;
  float dzRatio = sinA * invDenom * invDenom / zLimit;
  float dxdx = (cosA * z + 1.) * invLength;
  float dxdy = uv.x * cosA * dzRatio * zLimit * invLength;
  float aaLeft = max(aa, dot(abs(float2(dxdx, dxdy - u_angle1 * dzRatio)), uvPx));
  float aaRight = max(aa, dot(abs(float2(dxdx, dxdy + u_angle2 * dzRatio)), uvPx));
  float blur = 2. * panelMap * u_blur;
  float blurLeft = aaLeft + blur;
  float blurRight = aaRight + blur;

  float leftEdge1 = left - blurLeft;
  float leftEdge2 = left + .25 * blurLeft;
  float rightEdge1 = right - .25 * blurRight;
  float rightEdge2 = right + blurRight;

  float panel = smoothstep(leftEdge1, leftEdge2, x) * (1.0 - smoothstep(rightEdge1, rightEdge2, x));
  float mapPx = abs(dzRatio) * uvPx.y;
  panel *= mix(0., panel, smoothstep(0., max(.01 / u_scale, mapPx), panelMap));

  float midScreen = abs(sinA);
  if (u_edges == true) {
    panelMap = mix(.99, panelMap, panel * clamp(panelMap / max(.15 * (1. - pow(midScreen, .1)), 1e-4), 0.0, 1.0));
  } else if (midScreen < .07) {
    panel *= midScreen / .07;
  }

  return float3(panel, panelMap, mapPx);
}

float4 blendColor(float4 colorA, float panelMask, float panelMap, float mapPx) {
  float fade = 1. - smoothstep(min(.97 - .97 * u_fadeIn, 1. - mapPx), 1., panelMap);

  fade *= smoothstep(-.2 * (1. - u_fadeOut), u_fadeOut, panelMap);

  float3 blendedRGB = mix(float3(0.), colorA.rgb, fade);
  float blendedAlpha = mix(0., colorA.a, fade);

  return float4(blendedRGB, blendedAlpha) * panelMask;
}

} // namespace colorPanels

fragment half4 colorPanelsFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]]
) {
  using namespace colorPanels;
  float u_time = seconds * 2.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 0.75);

  float2 uv = v_objectUV;
  uv *= 1.25;

  float t = .048 * u_time + 0.032 * organicDelta(seconds * 0.45, 7.2);
  t = fract(t);
  bool reverseTime = (t < 0.5);

  float3 color = float3(0.);
  float opacity = 0.;

  float aa = .005 / u_scale;
  float2 uvPx = fwidth(uv);
  int colorsCount = int(u_colorsCount);

  float4 premultipliedColors[7];
  for (int i = 0; i < 7; i++) {
    if (i >= colorsCount) break;
    float4 c = u_colors[i];
    c.rgb *= c.a;
    premultipliedColors[i] = c;
  }

  float invLength = 1.5 / max(u_length, .001);

  int panelsNumber = 12;

  float densityNormalizer = 1.;
  if (colorsCount == 4) {
    panelsNumber = 16;
    densityNormalizer = 1.34;
  } else if (colorsCount == 5) {
    panelsNumber = 20;
    densityNormalizer = 1.67;
  } else if (colorsCount == 7) {
    panelsNumber = 14;
    densityNormalizer = 1.17;
  }

  float fPanelsNumber = float(panelsNumber);

  float panelGrad = 1. - clamp(u_gradient, 0., 1.);

  for (int set = 0; set < 2; set++) {
    bool isForward = (set == 0 && !reverseTime) || (set == 1 && reverseTime);
    if (!isForward) continue;

    for (int i = 0; i <= 20; i++) {
      if (i >= panelsNumber) break;

      int idx = panelsNumber - 1 - i;

      float offset = float(idx) / fPanelsNumber;
      if (set == 1) {
        offset += .5;
      }

      float densityFract = densityNormalizer * fract(t + offset);
      float angleNorm = densityFract / u_density;
      if (densityFract >= .5 || angleNorm >= .3) continue;

      float smoothDensity = clamp((.5 - densityFract) / .1, 0., 1.) * clamp(densityFract / .01, 0., 1.);
      float smoothAngle = clamp((.3 - angleNorm) / .05, 0., 1.);
      if (smoothDensity * smoothAngle < .001) continue;

      float3 panel = getPanel(angleNorm * TWO_PI + PI, uv, uvPx, invLength, aa);
      if (panel[0] <= .001) continue;
      float panelMask = panel[0] * smoothDensity * smoothAngle;
      float panelMap = panel[1];

      int colorIdx = idx % colorsCount;
      int nextColorIdx = (idx + 1) % colorsCount;

      float4 colorA = premultipliedColors[colorIdx];
      float4 colorB = premultipliedColors[nextColorIdx];

      colorA = mix(colorA, colorB, max(0., smoothstep(.0, .45, panelMap) - panelGrad));
      float4 blended = blendColor(colorA, panelMask, panelMap, panel[2]);
      color = blended.rgb + color * (1. - blended.a);
      opacity = blended.a + opacity * (1. - blended.a);
    }

    for (int i = 0; i <= 20; i++) {
      if (i >= panelsNumber) break;

      int idx = panelsNumber - 1 - i;

      float offset = float(idx) / fPanelsNumber;
      if (set == 0) {
        offset += .5;
      }

      float densityFract = densityNormalizer * fract(-t + offset);
      float angleNorm = -densityFract / u_density;
      if (densityFract >= .5 || angleNorm < -.3) continue;

      float smoothDensity = clamp((.5 - densityFract) / .1, 0., 1.) * clamp(densityFract / .01, 0., 1.);
      float smoothAngle = clamp((angleNorm + .3) / .05, 0., 1.);
      if (smoothDensity * smoothAngle < .001) continue;

      float3 panel = getPanel(angleNorm * TWO_PI + PI, uv, uvPx, invLength, aa);
      float panelMask = panel[0] * smoothDensity * smoothAngle;
      if (panelMask <= .001) continue;
      float panelMap = panel[1];

      int colorIdx = (colorsCount - (idx % colorsCount)) % colorsCount;
      if (colorIdx < 0) colorIdx += colorsCount;
      int nextColorIdx = (colorIdx + 1) % colorsCount;

      float4 colorA = premultipliedColors[colorIdx];
      float4 colorB = premultipliedColors[nextColorIdx];

      colorA = mix(colorA, colorB, max(0., smoothstep(.0, .45, panelMap) - panelGrad));
      float4 blended = blendColor(colorA, panelMask, panelMap, panel[2]);
      color = blended.rgb + color * (1. - blended.a);
      opacity = blended.a + opacity * (1. - blended.a);
    }
  }

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1.0 - opacity);
  opacity = opacity + u_colorBack.a * (1.0 - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// smoke-ring.ts
namespace smokeRing {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(255, 255, 255, 255) / 255.0
};
constant float u_colorsCount = 1.0;
constant float u_thickness = 0.65;
constant float u_radius = 0.25;
constant float u_innerShape = 0.7;
constant float u_noiseScale = 3.0;
constant float u_noiseIterations = 8.0;

float2 fbm(texture2d<float> u_noiseTexture, float2 n0, float2 n1) {
  float2 total = float2(0.0);
  float amplitude = .4;
  for (int i = 0; i < 8; i++) {
    if (i >= int(u_noiseIterations)) break;
    total.x += valueNoiseRed(u_noiseTexture, n0) * amplitude;
    total.y += valueNoiseRed(u_noiseTexture, n1) * amplitude;
    n0 *= 1.99;
    n1 *= 1.99;
    amplitude *= 0.65;
  }
  return total;
}

float getNoise(texture2d<float> u_noiseTexture, float2 uv, float2 pUv, float t) {
  float2 pUvLeft = pUv + .03 * t;
  float period = max(abs(u_noiseScale * TWO_PI), 1e-6);
  float2 pUvRight = float2(fract(pUv.x / period) * period, pUv.y) + .03 * t;
  float2 noise = fbm(u_noiseTexture, pUvLeft, pUvRight);
  return mix(noise.y, noise.x, smoothstep(-.25, .25, uv.x));
}

float getRingShape(float2 uv) {
  float radius = u_radius;
  float thickness = u_thickness;

  float distance = length(uv);
  float ringValue = 1. - smoothstep(radius, radius + thickness, distance);
  ringValue *= smoothstep(radius - pow(u_innerShape, 3.) * thickness, radius, distance);

  return ringValue;
}

} // namespace smokeRing

fragment half4 smokeRingFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace smokeRing;
  float u_time = seconds * 1.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 0.8);

  float2 shape_uv = v_objectUV;

  float t = u_time;

  float cycleDuration = 3.;
  float period2 = 2.0 * cycleDuration;
  float localTime1 = fract((0.1 * t + cycleDuration) / period2) * period2;
  float localTime2 = fract((0.1 * t) / period2) * period2;
  float timeBlend = .5 + .5 * sin(.1 * t * PI / cycleDuration - .5 * PI);

  float atg = atan2(shape_uv.y, shape_uv.x) + .001;
  float l = length(shape_uv);
  float radialOffset = .5 * l - rsqrt(max(1e-4, l));
  float2 polar_uv1 = float2(atg, localTime1 - radialOffset) * u_noiseScale;
  float2 polar_uv2 = float2(atg, localTime2 - radialOffset) * u_noiseScale;

  float noise1 = getNoise(u_noiseTexture, shape_uv, polar_uv1, t);
  float noise2 = getNoise(u_noiseTexture, shape_uv, polar_uv2, t);

  float noise = mix(noise1, noise2, timeBlend);

  shape_uv *= (.8 + 1.2 * noise);

  float ringShape = getRingShape(shape_uv);

  float mixer = ringShape * ringShape * (u_colorsCount - 1.);
  int idxLast = int(u_colorsCount) - 1;
  float4 gradient = u_colors[idxLast];
  gradient.rgb *= gradient.a;
  for (int i = idxLast - 1; i >= 0; i--) {
    float localT = clamp(mixer - float(idxLast - i - 1), 0., 1.);
    float4 c = u_colors[i];
    c.rgb *= c.a;
    gradient = mix(gradient, c, localT);
  }

  float3 color = gradient.rgb * ringShape;
  float opacity = gradient.a * ringShape;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1. - opacity);
  opacity = opacity + u_colorBack.a * (1. - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// god-rays.ts
namespace godRays {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colorBloom = float4(0, 0, 255, 255) / 255.0;
constant float4 u_colors[] = {
    float4(166, 0, 255, 110) / 255.0,
    float4(98, 0, 255, 240) / 255.0,
    float4(255, 255, 255, 255) / 255.0,
    float4(51, 255, 245, 255) / 255.0
};
constant float u_colorsCount = 4.0;
constant float u_density = 0.3;
constant float u_spotty = 0.3;
constant float u_midSize = 0.2;
constant float u_midIntensity = 0.4;
constant float u_intensity = 0.8;
constant float u_bloom = 0.4;

float raysShape(texture2d<float> u_noiseTexture, float2 uv, float r, float freq, float intensity) {
  float a = atan2(uv.y, uv.x);
  float2 left = float2(a * freq, r);
  float2 right = float2(fract(a / TWO_PI) * TWO_PI * freq, r);
  float n_left = pow(valueNoiseRed(u_noiseTexture, left), intensity);
  float n_right = pow(valueNoiseRed(u_noiseTexture, right), intensity);
  float shape = mix(n_right, n_left, smoothstep(-.15, .15, uv.x));
  return shape;
}

} // namespace godRays

fragment half4 godRaysFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]]
) {
  using namespace godRays;
  float u_time = seconds * 1.25;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 1.0, -0.7);

  float2 shape_uv = v_objectUV;

  float t = .2 * u_time;

  float radius = length(shape_uv);
  float spots = 6.5 * abs(u_spotty);

  float intensity = u_intensity <= 1. ? 4. - 3. * u_intensity : 1. / u_intensity;

  float midSize = 10. * abs(u_midSize);
  float ms_lo = 0.02 * midSize;
  float ms_hi = max(midSize, 1e-6);
  float middleShape = pow(u_midIntensity, 0.3) * (1. - smoothstep(ms_lo, ms_hi, 3.0 * radius));
  middleShape = pow(middleShape, 5.0);

  float3 accumColor = float3(0.0);
  float accumAlpha = 0.0;

  for (int i = 0; i < 5; i++) {
    if (i >= int(u_colorsCount)) break;

    float2 rotatedUV = rotate(shape_uv, float(i) + 1.0);

    float r1 = radius * (1.0 + 0.4 * float(i)) - 3.0 * t;
    float r2 = 0.5 * radius * (1.0 + spots) - 2.0 * t;
    float density = 6. * u_density + step(.5, u_density) * pow(4.5 * (u_density - .5), 4.);
    float f = mix(1.0, 3.0 + 0.5 * float(i), hash11(float(i) * 15.)) * density;

    float ray = raysShape(u_noiseTexture, rotatedUV, r1, 5.0 * f, intensity);
    ray *= raysShape(u_noiseTexture, rotatedUV, r2, 4.0 * f, intensity);
    ray += (1. + 4. * ray) * middleShape;
    ray = clamp(ray, 0.0, 1.0);

    float srcAlpha = u_colors[i].a * ray;
    float3 srcColor = u_colors[i].rgb * srcAlpha;

    float3 alphaBlendColor = accumColor + (1.0 - accumAlpha) * srcColor;
    float alphaBlendAlpha = accumAlpha + (1.0 - accumAlpha) * srcAlpha;

    float3 addBlendColor = accumColor + srcColor;
    float addBlendAlpha = accumAlpha + srcAlpha;

    accumColor = mix(alphaBlendColor, addBlendColor, u_bloom);
    accumAlpha = mix(alphaBlendAlpha, addBlendAlpha, u_bloom);
  }

  float overlayAlpha = u_colorBloom.a;
  float3 overlayColor = u_colorBloom.rgb * overlayAlpha;

  float3 colorWithOverlay = accumColor + accumAlpha * overlayColor;
  accumColor = mix(accumColor, colorWithOverlay, u_bloom);

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;

  float3 color = accumColor + (1. - accumAlpha) * bgColor;
  float opacity = accumAlpha + (1. - accumAlpha) * u_colorBack.a;
  color = clamp(color, 0., 1.);
  opacity = clamp(opacity, 0., 1.);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// Paper gallery image filters and diamond logo animations.
constexpr sampler imageSampler(coord::normalized, address::clamp_to_edge, filter::linear, mip_filter::linear);

static float photoAspect(texture2d<float> image) {
  return float(image.get_width()) / float(image.get_height());
}

static float photoPortraitWeight(float2 resolution) {
  return 1. - smoothstep(.5, .85, resolution.x / resolution.y);
}

static float2 photoUV(float2 centered, float2 resolution, float aspect, float portraitCenterX = .5) {
  float2 box = float2(aspect, 1.0) * max(resolution.x / aspect, resolution.y);
  float2 visible = resolution / box;
  float maxPan = .5 * max(1. - visible.x, 0.);
  float pan = clamp((portraitCenterX - .5) * photoPortraitWeight(resolution), -maxPan, maxPan);
  return centered * visible * float2(1., -1.) + float2(.5 + pan, .5);
}

static float photoPeripheralLight(float y) {
  return 1. - smoothstep(.16, .38, y) + smoothstep(.69, .9, y);
}

static float photoControlArea(float y) {
  float statusArea = 1. - smoothstep(.10, .32, y);
  float timerArea = smoothstep(.22, .38, y) * (1. - smoothstep(.69, .85, y));
  return max(statusArea, timerArea);
}

static float photoEdgeGleam(float2 uv, float seconds) {
  float edge = smoothstep(.56, 1., abs(uv.x * 2. - 1.));
  float2 drift = 0.35 * organicDelta2D(seconds * 0.48, 3.7);
  float n = snoise(uv * float2(2.2, 3.1) + drift + float2(0., 0.14 * seconds));
  float sheen = .5 + .5 * clamp(n * 1.15 + 0.25 * organicWave(seconds * 0.62, 1.9), -1., 1.);
  return edge * photoPeripheralLight(uv.y) * sheen;
}

static float paperRadians(float degrees) {
  return degrees * (PI / 180.);
}

// paper-texture.ts
namespace paperTexture {
constant bool u_isImage = true;
constant float4 u_colorBack = float4(211, 210, 171, 255) / 255.0;
constant float4 u_colorPaper = float4(255, 255, 255, 255) / 255.0;
constant float4 u_colorShadow = float4(204, 204, 204, 255) / 255.0;
constant float u_blending = 1.0;
constant float u_distortion = 0.32;
constant bool u_clip = false;
constant float u_angle = 300.0;
constant float u_seed = 4.0;
constant float u_roughness = 0.4;
constant float u_roughnessSize = 0.5;
constant float u_roughnessRows = 0.0;
constant float u_fiber = 0.4;
constant float u_fiberSize = 0.5;
constant float u_folds = 0.11;
constant float u_foldSizeX = 1.0;
constant float u_foldSizeY = 1.0;
constant float u_foldOffsetX = 0.0;
constant float u_foldOffsetY = 0.0;
constant float u_wrinkles = 1.0;
constant float u_wrinkleSize = 0.65;
constant float u_crumples = 0.0;
constant float u_crumpleCount = 6.0;
constant float u_drops = 0.4;

float getUvFrame(float2 uv) {
  float2 invAA = .5 / clamp(fwidth(uv), 1e-5, .02);
  float2 lo = clamp(uv * invAA + .5, 0., 1.);
  float2 hi = clamp((1. - uv) * invAA + .5, 0., 1.);
  return lo.x * hi.x * lo.y * hi.y;
}

float lst(float edge0, float edge1, float x) {
  return clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0);
}

  float2 hash22(float2 p) {
    p = fract(p * float2(0.3183099, 0.3678794)) + 0.1;
    p += dot(p, p.yx + 19.19);
    return fract(float2(p.x * p.y, p.x + p.y));
  }

float sizeScale(float size, float smallScale, float bigScale) {
  return size <= 1. ? mix(smallScale, bigScale, size) : bigScale / size;
}

float getRoughness(texture2d<float> u_noiseTexture, float2 p, float2 lightDir, float2 seedShift, float basePixel) {
  float2 u = p / float2(2, 4);
  float w = 100. * basePixel;
  float eps = 4. * w;

  float size = sizeScale(u_roughnessSize, 3.2, .8);
  float logLac = log2(2.1);
  float level = -log2(w + 1e-8) / logLac;
  float baseLevel = floor(level) - 2.;
  float fade = fract(level);

  float2 px = (u.x + float2(eps, -eps)) * .1;
  float py = u.y * .1;

  float2 sum = float2(0.);
  float norm = 0., amp = .5;
  float freq = exp2(baseLevel * logLac);
  for (int i = 0; i < 4; i++) {
    float absIdx = baseLevel + float(i);
    float2 qx = size * px * freq;
    float qy = size * py * freq;

    float wi = 1.;
    if (i == 0) wi = 1. - fade;
    if (i == 3) wi = fade;

    float2 fx = fract(qx);
    float fy = fract(qy);
    float2 shift = .5 + absIdx * .3 + seedShift;
    float uvY = floor(qy) / 50. + shift.y;
    float2 s0a = u_noiseTexture.sample(noiseSampler, fract(float2(floor(qx.x) / 50. + shift.x, uvY))).rg;
    float2 s1a = u_noiseTexture.sample(noiseSampler, fract(float2( ceil(qx.x) / 50. + shift.x, uvY))).rg;
    float2 s0b = u_noiseTexture.sample(noiseSampler, fract(float2(floor(qx.y) / 50. + shift.x, uvY))).rg;
    float2 s1b = u_noiseTexture.sample(noiseSampler, fract(float2( ceil(qx.y) / 50. + shift.x, uvY))).rg;
    float2 ny0 = mix(float2(s0a.r, s0b.r), float2(s0a.g, s0b.g), fy);
    float2 ny1 = mix(float2(s1a.r, s1b.r), float2(s1a.g, s1b.g), fy);
    float2 n = mix(ny0, ny1, fx);

    sum += amp * wi * n;
    norm += amp * wi;
    amp *= .8;
    freq *= 2.1;
  }

  float2 r = sum / norm;
  float dx = .5 + r.x - r.y;
  float grain = 3. * dx * dx - .7;

  float rowBand = fract(dot(p, lightDir) * .05 * size);
  return grain + .6 * u_roughnessRows * (rowBand - .5);
}

float getFiber(texture2d<float> u_noiseTexture, float2 p, float2 seedShift, float basePixel) {
  float size = sizeScale(u_fiberSize, 4., 1.);
  float w = 50. * basePixel;
  float level = -log2(w + 1e-8);
  float baseLevel = floor(level) - 3.;
  float fade = fract(level);

  float2 grad = float2(0.);
  float scale = 1.;
  float amp = 1.;
  float freq = pow(1.7, baseLevel);
  for (int i = 0; i < 5; i++) {
    float absIdx = baseLevel + float(i);
    float2 q = size * p * freq;

    float an = absIdx * .8;
    float rc = cos(an), rs = sin(an);
    q = float2(rc * q.x - rs * q.y, rs * q.x + rc * q.y);

    float wi = 1.;
    if (i == 0) wi = 1. - fade;
    if (i == 4) wi = fade;

    float2 iq = floor(q);
    float2 fq = fract(q);
    float shift = absIdx * .3;
    float4 uv = fract(float4(iq, iq + 1.) / 50. + .5 + shift + seedShift.xyxy);
    float aF = u_noiseTexture.sample(noiseSampler, uv.xy).b;
    float bF = u_noiseTexture.sample(noiseSampler, uv.zy).b;
    float cF = u_noiseTexture.sample(noiseSampler, uv.xw).b;
    float dF = u_noiseTexture.sample(noiseSampler, uv.zw).b;
    float2 u = fq * fq * (3. - 2. * fq);
    float2 du = 8. * fq * (1. - fq);
    float dx = du.x * mix(bF - aF, dF - cF, u.y);
    float dy = du.y * mix(cF - aF, dF - bF, u.x);
    grad += wi * amp * scale * float2(rc * dx + rs * dy, -rs * dx + rc * dy);
    scale *= 1.7;
    amp *= .5;
    freq *= 1.7;
  }

  return clamp(.333 * length(grad), 0., 1.);
}

float2 smoothNoise(texture2d<float> u_noiseTexture, float2 p) {
  float2 t = p * 50. - .5;
  float2 i = floor(t);
  float2 f = fract(t);
  f = f * f * (3. - 2. * f);
  return u_noiseTexture.sample(noiseSampler, fract((i + f + .5) / float2(50.))).rg;
}

float getDrops(float2 uv, float2 seedShift) {
  float2 iDropsUV = floor(uv);
  float2 fDropsUV = fract(uv);
  float dropsMinDist = 1.;
  for (int y = -1; y < 2; y += 1) {
    for (int x = -1; x < 2; x += 1) {
      float2 neighbor = float2(float(y), float(x));
      float2 offset = hash22(iDropsUV + neighbor + 50. * seedShift);
      float2 pos = neighbor + offset - fDropsUV;
      dropsMinDist *= min(1., dot(pos, pos));
    }
  }
  return .5 * lst(.09, .08, sqrt(sqrt(dropsMinDist)));
}

float2 getCellTilt(float idx, float radius) {
  float2 rand = hash22(float2(idx + 31., idx * u_seed + 17.));
  float an = rand.x * TWO_PI;
  return float2(cos(an), sin(an)) * mix(.3, 1.7, rand.y * rand.y) * mix(.7, 1., radius);
}

float2 getCrumpleDetail(float2 uv, float freq, float shift, float basePixel, thread float &depth) {
  depth = 0.;
  float2 v = uv * freq;
  float pixel = .9 * freq * basePixel;
  float2 base = floor(v);
  float n1 = 9., n2 = 9.;
  float2 s1 = float2(0.), s2 = float2(0.), q1 = float2(0.), q2 = float2(0.);

  for (int y = -1; y <= 1; y++) {
    for (int x = -1; x <= 1; x++) {
      float2 cell = base + float2(float(x), float(y));
      float2 q = hash22(float2(cell.y * 1.9 + 3.1 + shift, cell.x * 1.3 + .11 * u_seed));
      float keep = .8;
      if (q.y > keep) continue;

      float2 r = hash22(float2(cell.x + .37 * u_seed + shift + 11.1, cell.y - .21 * u_seed + 5.7));
      float2 s = cell + .06 + .88 * r;

      float2 d = v - s;
      float dsq = dot(d, d);
      if (dsq < n1) {
        n2 = n1;
        s2 = s1;
        q2 = q1;
        n1 = dsq;
        s1 = s;
        q1 = q;
      } else if (dsq < n2) {
        n2 = dsq;
        s2 = s;
        q2 = q;
      }
    }
  }

  if (n1 > 8.) return float2(0.);

  float an1 = q1.x * TWO_PI, mag1 = q1.y / .8;
  float2 t1 = float2(cos(an1), sin(an1)) * mix(.3, 1.7, mag1 * mag1);
  float an2 = q2.x * TWO_PI, mag2 = q2.y / .8;
  float2 t2 = float2(cos(an2), sin(an2)) * mix(.3, 1.7, mag2 * mag2);

  float2 span = s1 - s2;
  float spanLen = max(length(span), 1e-4);
  float toEdge = (n2 - n1) / (2. * spanLen);

  float pair = hash21(s1 + s2 + 1.7 * abs(s1 - s2));
  float pairSoft = .05 + .1 * step(pair, .4);
  float b = clamp(toEdge / max(1.5 * pixel, .5 * pairSoft), 0., 1.);
  b = b * b * (3. - 2. * b);
  float d1 = max(sqrt(n1), 1e-4);
  depth = .2 * d1;
  float shoulderAmt = max(0., 1. - toEdge / .42) * b;
  float2 shoulder = float2(0.);
  if (shoulderAmt > 0.) {
    float d2 = max(sqrt(n2), 1e-4);
    shoulder = shoulderAmt * ((v - s2) / d2 - (v - s1) / d1);
  }

  float2 mid = .5 * (t1 + t2);
  return mid + (t1 - mid) * b + .9 * shoulder;
}

float4 getCrumples(float2 uv) {
  float crumpleN = max(2., floor(u_crumpleCount + .5));
  float near = 60000., nearB = 60000.;
  float idx = 0., rad = 0.;
  float2 nearP = float2(0.), nearPb = float2(0.);
  float4 seeds[15];
  for (int i = 0; i < 15; i++) {
    if (float(i) >= crumpleN) break;
    float2 rand = hash22(float2(float(i), float(i) * u_seed));
    float an = rand.x * TWO_PI;
    float2 p = float2(cos(an), sin(an)) * rand.y;
    seeds[i] = float4(p, rand);

    float2 d = uv - p;
    float dsq = dot(d, d);
    if (dsq < near) {
      nearB = near;
      nearPb = nearP;
      near = dsq;
      idx = float(i);
      rad = rand.y;
      nearP = p;
    } else if (dsq < nearB) {
      nearB = dsq;
      nearPb = p;
    }
  }
  float l = sqrt(near), lb = sqrt(nearB);
  float2 dir = (uv - nearP) / max(l, 1e-4);
  float edge = lst(0., .5, lb - l);

  float shoulderLimit = l + .5;

  float2 tilt = getCellTilt(idx, rad);
  float tiltSum = 1.;
  float2 wide = float2(0.);
  float wideSum = 0.;
  float toEdge = 9., edgeSoft = 0.;

  for (int i = 0; i < 15; i++) {
    if (float(i) >= crumpleN) break;
    if (float(i) == idx) continue;
    float4 seed = seeds[i];
    float2 p = seed.xy;
    float2 rand = seed.zw;

    float2 d = uv - p;
    float dsq = dot(d, d);

    if (dsq < shoulderLimit * shoulderLimit) {
      float di = sqrt(dsq);
      float shoulder = lst(.5, 0., di - l);
      wide += shoulder * (d / max(di, 1e-4) - dir);
      wideSum += shoulder;
    }

    float pairSoft = .01 + .05 * step(.2, rand.x) + .3 * rand.y;
    float toBisector = (dsq - near) / (.2 * max(length(p - nearP), 1e-4));
    if (toBisector < toEdge) {
      toEdge = toBisector;
      edgeSoft = pairSoft;
    }

    float w = 1. - toBisector / pairSoft;
    if (w > 0.) {
      w *= w;
      tilt += w * getCellTilt(float(i), rand.y);
      tiltSum += w;
    }
  }

  float blend = clamp(toEdge / edgeSoft, 0., 1.);
  float2 sharp = (1. - edge) * ((uv - nearPb) / max(lb, 1e-4) - dir);
  float2 rounding = mix(sharp, wide / max(wideSum, 1.), min(2. * edgeSoft, 1.));
  float radial = l / max(l + toEdge, 1e-4);

  return float4(tilt / tiltSum + rounding * blend * radial, .2 * l, edge);
}

void getFolds(float2 coord, float2 offset, float2 count, float2 noise, float2 baseFwidth, thread float2 &slope, thread float2 &dark, thread float2 &lift) {
  float2 g = coord * count + .5 * offset + noise;
  float2 dx = fract(g) - .5;
  float2 adx = abs(dx);
  float foldRadius = .3;
  float2 t = clamp(adx / foldRadius, 0., 1.);
  dark = t * t * (3. - 2. * t);
  lift = 1. - t;
  lift *= lift;

  float2 crease = clamp(dx / max(count * baseFwidth, 1e-5), -1., 1.);
  slope = crease * (1. - dark);

  float2 lineWidth = .02 * count * mix(float2(2.5), float2(.8), dark.yx) + .1 * noise;
  slope -= 1. - smoothstep(float2(0.), lineWidth, adx);
}

} // namespace paperTexture

fragment half4 paperTextureFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace paperTexture;
  float imageAspect = photoAspect(u_image);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_imageUV = photoUV(centered, u_resolution, imageAspect, .84);

  float2 patternUV = (v_imageUV - .5) * float2(imageAspect, 1.);
  float basePixel = max(length(dfdx(patternUV)), length(dfdy(patternUV)));
  float2 baseFwidth = fwidth(patternUV);

  float pattern = 0.;

  float crumpleDepth = 0.;
  float wrinkleDepth = 0.;
  float foldDepth = 0.;
  float roughness = 0.;
  float fiber = 0.;
  float drops = 0.;

  float grazing = 0.7 + 0.10 * organicDelta(seconds * 0.38, 5.2);
  float lightRad = paperRadians(u_angle) + 0.34 * organicDelta(seconds * 0.44, 3.1);
  float2 lightDir = float2(sin(lightRad), -cos(lightRad));
  float foldAngleInSector = paperMod(u_angle, 90.);
  float foldLightRad = paperRadians(u_angle - foldAngleInSector + mix(12., 78., foldAngleInSector / 90.))
                     + 0.24 * organicDelta(seconds * 0.44, 3.1);
  float2 foldLightDir = float2(sin(foldLightRad), -cos(foldLightRad));
  float2 relief = float2(0.);
  float2 foldSlope = float2(0.);
  float reliefAmount = 0.;
  float foldInk = 1.;
  float2 crumpleFlow = float2(0.);

  float2 warpNoise = float2(0.);
  if (u_crumples > 0. || u_folds > 0. || u_wrinkles > 0.) {
    warpNoise = smoothNoise(u_noiseTexture, patternUV * .1 + .2 + .6 * fract(.017 * u_seed)) - .5;
  }
  float2 crumplesUV = (patternUV * .9) + .012 * warpNoise;

  if (u_crumples > 0.) {
    float4 crumples = getCrumples(crumplesUV);

    float2 crumpleTilt = .5 * u_crumples * crumples.xy;
    crumpleTilt -= .1 * max(dot(crumpleTilt, lightDir), 0.) * lightDir;
    relief += crumpleTilt;
    reliefAmount += .6 * u_crumples;
    crumpleFlow = crumples.w * crumpleTilt;

    crumpleDepth = clamp(5. * crumples.z, 0., 1.);
  }

  if (u_wrinkles > 0.) {
    float detailFreq = sizeScale(u_wrinkleSize, 10., 1.);
    float detailAmp = .2;
    float2 detailGrad = float2(0.);
    float detailDepth = 0., depthSum = 0.;
    for (int i = 0; i < 3; i++) {
      float layerDepth;
      detailGrad += detailAmp * getCrumpleDetail(crumplesUV, detailFreq, 31. * float(i), basePixel, layerDepth);
      detailDepth += detailAmp * layerDepth;
      depthSum += detailAmp;
      detailAmp *= (.5 + .2 * detailGrad.x);
      detailFreq *= 2.1;
    }

    float2 detailTilt = 1.5 * u_wrinkles * detailGrad;
    detailTilt -= .65 * max(dot(detailTilt, lightDir), 0.) * lightDir;
    relief += detailTilt;
    reliefAmount += .6 * u_wrinkles;

    wrinkleDepth = clamp(5. * detailDepth / max(depthSum, 1e-4), 0., 1.);
  }

  if (u_folds > 0.) {
    float2 foldOffset = float2(1. - 2. * u_foldOffsetX, 1. - 2. * u_foldOffsetY);
    float2 foldCount = float2(sizeScale(u_foldSizeX, 3., .5), sizeScale(u_foldSizeY, 3., .5));
    float2 foldNoise = .005 * warpNoise * foldCount;
    float2 uv = patternUV + .03 * crumpleFlow;

    float2 slope, dark, lift;
    getFolds(uv, foldOffset, foldCount, foldNoise, baseFwidth, slope, dark, lift);

    foldSlope = u_folds * slope;
    reliefAmount += 1. * u_folds;
    float2 ink = mix(float2(.96), float2(1.), dark);
    float flatness = dark.x * dark.y;
    foldInk *= mix(1., ink.x * ink.y * mix(.5, .3, flatness), u_folds);

    foldDepth = u_folds * (lift.y * foldLightDir.y - lift.x * foldLightDir.x);
  }

  float unlit = cos(grazing);
  float lit = unlit;

  if (reliefAmount > 0.) {
    float lightFalloff = clamp(.5 + dot(v_imageUV - .5, lightDir), 0., 1.);
    float lightPower = mix(.5, 1., lightFalloff);
    float slope = clamp(dot(relief, lightDir) + dot(foldSlope, foldLightDir), -1.2, 1.2);
    lit = max(cos(slope + grazing), 0.);

    pattern += (clamp(reliefAmount, 0., 1.) * unlit + (lit - unlit)) * foldInk * lightPower;
  }

  patternUV += .04 * crumpleFlow;

  float2 seedShift = floor(fract(u_seed * float2(.7548776662, .5698402909)) * 50.) / 50.;

  if (u_roughness > 0.) {
    roughness = u_roughness * getRoughness(u_noiseTexture, 1000. * patternUV, lightDir, seedShift, basePixel);
    pattern += roughness;
  }

  if (u_fiber > 0.) {
    fiber = u_fiber * getFiber(u_noiseTexture, 50. * patternUV, seedShift, basePixel);
    pattern += fiber;
  }

  if (u_drops > 0.) {
    drops = u_drops * getDrops(patternUV * 10., seedShift);
  }

  pattern = clamp(pattern, 0., 1.);

  float3 backColor = u_colorBack.rgb * u_colorBack.a;
  float backOpacity = u_colorBack.a;
  float3 baseColor = u_colorPaper.rgb * u_colorPaper.a;
  float baseOpacity = u_colorPaper.a;
  float3 shadowColor = u_colorShadow.rgb * u_colorShadow.a;
  float shadowOpacity = u_colorShadow.a;

  float notClipped = u_clip ? .1 : 1.;
  float2 imageCenteredUV = v_imageUV - .5;
  float edgeDist = 2. * max(abs(imageCenteredUV.x), abs(imageCenteredUV.y));
  float wrinkleDistortion = mix(.38, .0175, smoothstep(0., 1., edgeDist));
  float scaleDistortion = .15 * u_crumples * (crumpleDepth - .5) + wrinkleDistortion * u_wrinkles * (wrinkleDepth - .5) + .05 * foldDepth;
  float2 linearDistortion = notClipped * .002 * lightDir * drops;
  float radialDistortion = notClipped * .02 * (roughness + fiber);
  float2 centeredUV = imageCenteredUV * (1. - u_distortion * scaleDistortion);
  centeredUV -= u_distortion * linearDistortion;
  float2 imageUV = .5 + centeredUV * (1. - abs(u_distortion) * radialDistortion * dot(centeredUV, centeredUV));

  float3 color = shadowColor * pattern;
  float opacity = shadowOpacity * pattern;
  color += baseColor * (1. - opacity);
  opacity += baseOpacity * (1. - opacity);

  if (u_isImage) {
    float frame = getUvFrame(imageUV);
    float4 image = u_image.sample(imageSampler, imageUV);
    image.rgb /= max(image.a, .0001);
    frame *= image.a;

    float maxC = max(max(image.r, image.g), image.b);
    float minC = min(min(image.r, image.g), image.b);
    float sat = maxC > 0. ? (maxC - minC) / maxC : 0.;
    float midC = image.r + image.g + image.b - maxC - minC;
    float secondaryness = maxC > minC ? (midC - minC) / (maxC - minC) : 0.;
    float satDampen = sat * (1. - .5 * secondaryness);
    float darkDampen = 1. - dot(float3(.2126, .7152, .0722), image.rgb);
    float dampen = mix(0., .7, u_blending) * max(satDampen, darkDampen);

    float3 paper = float3(1.) - opacity + color;
    float3 pic = image.rgb * paper * u_blending + image.rgb * (1. - u_blending);
    pic = mix(pic, float3(1.), .6 * pow(dampen, 2. + 3. * pattern));

    color = mix(color, pic, frame);
    opacity = frame + opacity * (1. - frame);

    if (u_clip) {
      color *= frame;
      opacity *= frame;
    }
  }

  color *= mix(float3(1.), .5 * u_colorShadow.rgb, drops * shadowOpacity);

  // Subtle dappled window light drifting across the paper stock.
  float paperLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 sunDrift = float2(seconds * 0.09, -seconds * 0.06) + 0.42 * organicDrift2D(seconds * 0.35, 8.4);
  float canopy = snoise(v_imageUV * float2(2.6, 3.2) + sunDrift);
  color *= 1.0 + 0.055 * canopy * paperLive;

  color += backColor * (1. - opacity);
  opacity += backOpacity * (1. - opacity);

  return half4(half3(color), half(opacity));
}

// fluted-glass.ts
namespace flutedGlass {
constant float4 u_colorBack = float4(0, 0, 0, 0) / 255.0;
constant float4 u_colorShadow = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colorHighlight = float4(255, 255, 255, 255) / 255.0;
constant float u_size = 0.5;
constant float u_shadows = 0.25;
constant float u_angle = 0.0;
constant float u_stretch = 0.0;
constant float u_shape = 1.0;
constant float u_distortion = 0.07;
constant float u_highlights = 0.1;
constant float u_distortionShape = 1.0;
constant float u_shift = 0.0;
constant float u_blur = 0.0;
constant float u_marginLeft = 0.0;
constant float u_marginRight = 0.0;
constant float u_marginTop = 0.0;
constant float u_marginBottom = 0.0;
constant float u_grainMixer = 0.0;
constant float u_grainOverlay = 0.0;

float imageValueNoise(float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = hash21(i);
  float b = hash21(i + float2(1.0, 0.0));
  float c = hash21(i + float2(0.0, 1.0));
  float d = hash21(i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float x1 = mix(a, b, u.x);
  float x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}

float getUvFrame(float2 uv, float softness) {
  float aax = 2. * fwidth(uv.x);
  float aay = 2. * fwidth(uv.y);
  float left   = smoothstep(0., aax + softness, uv.x);
  float right  = 1. - smoothstep(1. - softness - aax, 1., uv.x);
  float bottom = smoothstep(0., aay + softness, uv.y);
  float top    = 1. - smoothstep(1. - softness - aay, 1., uv.y);
  return left * right * bottom * top;
}

constant int MAX_RADIUS = 50;
float4 getBlur(texture2d<float> tex, float2 uv, float2 texelSize, float2 dir, float sigma) {
  if (sigma <= .5) return tex.sample(imageSampler, uv);
  int radius = int(min(float(MAX_RADIUS), ceil(3.0 * sigma)));

  float twoSigma2 = 2.0 * sigma * sigma;
  float gaussianNorm = 1.0 / sqrt(TWO_PI * sigma * sigma);

  float4 sum = tex.sample(imageSampler, uv) * gaussianNorm;
  float weightSum = gaussianNorm;

  for (int i = 1; i <= MAX_RADIUS; i++) {
    if (i > radius) break;

    float x = float(i);
    float w = exp(-(x * x) / twoSigma2) * gaussianNorm;

    float2 offset = dir * texelSize * x;
    float4 s1 = tex.sample(imageSampler, uv + offset);
    float4 s2 = tex.sample(imageSampler, uv - offset);

    sum += (s1 + s2) * w;
    weightSum += 2.0 * w;
  }

  return sum / weightSum;
}

float2 rotateAspect(float2 p, float a, float aspect) {
  p.x *= aspect;
  p = rotate(p, a);
  p.x /= aspect;
  return p;
}

float smoothFract(float x) {
  float f = fract(x);
  float w = fwidth(x);

  float edge = abs(f - 0.5) - 0.5;
  float band = smoothstep(-w, w, edge);

  return mix(f, 1.0 - f, band);
}

float marginMask(float t, float marginStart, float marginEnd, float edgeFrom, float edgeTo, float shift) {
  float fromStart = smoothstep(marginStart + edgeFrom, marginStart + edgeTo, t + shift);
  float fromEnd = smoothstep(marginEnd + edgeFrom, marginEnd + edgeTo, 1. - t + shift);
  return marginStart + marginEnd > 1. ? fromStart + fromEnd - fromStart * fromEnd : fromStart * fromEnd;
}

} // namespace flutedGlass

fragment half4 flutedGlassFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace flutedGlass;
  float imageAspect = photoAspect(u_image);
  float u_pixelRatio = u_resolution.x / 400.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_imageUV = photoUV(centered, u_resolution, imageAspect, .72);

  float patternRotation = -u_angle * PI / 180.;
  float patternSize = u_size <= 1. ? mix(200., 5., u_size) : 5. / u_size;
  float aaSize = min(u_size, 1.);

  float2 uv = v_imageUV;

  float2 uvMask = gl_FragCoord.xy / u_resolution.xy;
  float sw = .005;
  float mask =
  marginMask(uvMask.x, u_marginLeft, u_marginRight, 0., sw, sw) *
  marginMask(uvMask.y, u_marginBottom, u_marginTop, 0., sw, sw);
  float maskOuter =
  marginMask(uvMask.x, u_marginLeft, u_marginRight, -sw, 0., sw) *
  marginMask(uvMask.y, u_marginBottom, u_marginTop, -sw, 0., sw);
  float maskStroke = maskOuter - mask;
  float maskInner =
  marginMask(uvMask.x, u_marginLeft, u_marginRight, -2. * sw, 0., 0.) *
  marginMask(uvMask.y, u_marginBottom, u_marginTop, -2. * sw, 0., 0.);
  float maskStrokeInner = maskInner - mask;

  uv -= .5;
  uv *= patternSize;
  uv = rotateAspect(uv, patternRotation, imageAspect);

  float curve = 0.;
  float patternY = uv.y / imageAspect;
  if (u_shape > 4.5) {
    // pattern
    curve = .5 + .5 * sin(.5 * PI * uv.x) * cos(.5 * PI * patternY);
  } else if (u_shape > 3.5) {
    // zigzag
    curve = 10. * abs(fract(.1 * patternY) - .5);
  } else if (u_shape > 2.5) {
    // wave
    curve = 4. * sin(.23 * patternY);
  } else if (u_shape > 1.5) {
    // lines irregular
    curve = .5 + .5 * sin(.5 * uv.x) * sin(1.7 * uv.x);
  } else {
    // lines
  }

  float2 UvToFract = uv + curve;
  float2 fractOrigUV = fract(uv);
  float2 floorOrigUV = floor(uv);

  float x = smoothFract(UvToFract.x);
  float xNonSmooth = fract(UvToFract.x) + .0001;

  float highlightsWidth = 2. * max(.001, fwidth(UvToFract.x));
  highlightsWidth += 2. * maskStrokeInner;
  float highlights = smoothstep(0., highlightsWidth, xNonSmooth);
  highlights *= smoothstep(1., 1. - highlightsWidth, xNonSmooth);
  highlights = 1. - highlights;
  highlights *= u_highlights;
  highlights = clamp(highlights, 0., 1.);
  highlights *= mask;

  float shadows = pow(x, 1.3);
  float distortion = 0.;
  float fadeX = 1.;
  float frameFade = 0.;

  float aa = fwidth(xNonSmooth);
  aa = max(aa, fwidth(uv.x));
  aa = max(aa, fwidth(UvToFract.x));
  aa = max(aa, .0001);

  if (u_distortionShape == 1.) {
    distortion = -pow(1.5 * x, 3.);
    distortion += (.5 - u_shift);

    frameFade = pow(1.5 * x, 3.);
    aa = max(.2, aa);
    aa += mix(.2, 0., aaSize);
    fadeX = smoothstep(0., aa, xNonSmooth) * smoothstep(1., 1. - aa, xNonSmooth);
    distortion = mix(.5, distortion, fadeX);
  } else if (u_distortionShape == 2.) {
    distortion = 2. * pow(x, 2.);
    distortion -= (.5 + u_shift);

    frameFade = pow(abs(x - .5), 4.);
    aa = max(.2, aa);
    aa += mix(.2, 0., aaSize);
    fadeX = smoothstep(0., aa, xNonSmooth) * smoothstep(1., 1. - aa, xNonSmooth);
    distortion = mix(.5, distortion, fadeX);
    frameFade = mix(1., frameFade, .5 * fadeX);
  } else if (u_distortionShape == 3.) {
    distortion = pow(2. * (xNonSmooth - .5), 6.);
    distortion -= .25;
    distortion -= u_shift;

    frameFade = 1. - 2. * pow(abs(x - .4), 2.);
    aa = .15;
    aa += mix(.1, 0., aaSize);
    fadeX = smoothstep(0., aa, xNonSmooth) * smoothstep(1., 1. - aa, xNonSmooth);
    frameFade = mix(1., frameFade, fadeX);

  } else if (u_distortionShape == 4.) {
    x = xNonSmooth;
    distortion = sin((x + .25) * TWO_PI);
    shadows = .5 + .5 * asin(distortion) / (.5 * PI);
    distortion *= .5;
    distortion -= u_shift;
    frameFade = .5 + .5 * sin(x * TWO_PI);
  } else if (u_distortionShape == 5.) {
    distortion -= pow(abs(x), .2) * x;
    distortion += .33;
    distortion -= 3. * u_shift;
    distortion *= .33;

    frameFade = .3 * (smoothstep(.0, 1., x));
    shadows = pow(x, 2.5);

    aa = max(.1, aa);
    aa += mix(.1, 0., aaSize);
    fadeX = smoothstep(0., aa, xNonSmooth) * smoothstep(1., 1. - aa, xNonSmooth);
    distortion *= fadeX;
  }

  float2 dudx = dfdx(v_imageUV);
  float2 dudy = dfdy(v_imageUV);
  float2 grainUV = v_imageUV - .5;
  grainUV *= (.8 / float2(length(dudx), length(dudy)));
  grainUV += .5;
  if (u_grainMixer > 0.) {
    float grain = imageValueNoise(grainUV);
    grain = smoothstep(.4, .7, grain);
    grain *= u_grainMixer;
    distortion = mix(distortion, 0., grain);
  }

  shadows = min(shadows, 1.);
  shadows += maskStrokeInner;
  shadows *= mask;
  shadows = min(shadows, 1.);
  shadows *= pow(u_shadows, 2.);
  shadows = clamp(shadows, 0., 1.);

  float glassDistortion = u_distortion * (1.0 + 0.18 * organicDelta(seconds * 0.48, 2.7));
  distortion *= 3. * glassDistortion;
  frameFade *= glassDistortion;

  fractOrigUV.x += distortion;
  floorOrigUV = rotateAspect(floorOrigUV, -patternRotation, imageAspect);
  fractOrigUV = rotateAspect(fractOrigUV, -patternRotation, imageAspect);

  uv = (floorOrigUV + fractOrigUV) / patternSize;
  uv += pow(maskStroke, 4.);

  uv += float2(.5);
  // Slowly drift the refracted image behind stationary glass ribs.
  float2 glassShift = 0.020 * organicDelta2D(seconds * 0.56, 6.4);
  uv = clamp(uv + glassShift, float2(0.001), float2(0.999));

  uv = mix(v_imageUV, uv, smoothstep(0., .7, mask));
  float blur = mix(0., 50., u_blur);
  blur = mix(0., blur, smoothstep(.5, 1., mask));

  float stretch = 1. - smoothstep(0., .5, xNonSmooth) * smoothstep(1., 1. - .5, xNonSmooth);
  stretch = pow(stretch, 2.);
  stretch *= mask;
  stretch *= getUvFrame(uv, .1 + .05 * mask * frameFade);
  uv.y = mix(uv.y, .5, u_stretch * stretch);

  float4 image = getBlur(u_image, uv, 1. / u_resolution / u_pixelRatio, float2(0., 1.), blur);
  float4 backColor = u_colorBack;
  backColor.rgb *= backColor.a;
  float4 highlightColor = u_colorHighlight;
  highlightColor.rgb *= highlightColor.a;
  float4 shadowColor = u_colorShadow;

  float3 color = highlightColor.rgb * highlights;
  float opacity = highlightColor.a * highlights;

  shadows = mix(shadows * shadowColor.a, 0., highlights);
  color = mix(color, shadowColor.rgb * shadowColor.a, .5 * shadows);
  color += .5 * pow(shadows, .5) * shadowColor.rgb;
  opacity += shadows;
  color = clamp(color, float3(0.), float3(1.));
  opacity = clamp(opacity, 0., 1.);

  color += image.rgb * (1. - opacity);
  opacity += image.a * (1. - opacity);

  float gleam = photoEdgeGleam(in.uv, seconds) * highlights;
  color += gleam * float3(.12, .16, .21) * (1. - color);

  color += backColor.rgb * (1. - opacity);
  opacity += backColor.a * (1. - opacity);

  if (u_grainOverlay > 0.) {
    float grainOverlay = imageValueNoise(rotate(grainUV, 1.) + float2(3.));
    grainOverlay = mix(grainOverlay, imageValueNoise(rotate(grainUV, 2.) + float2(-1.)), .5);
    grainOverlay = pow(grainOverlay, 1.3);

    float grainOverlayV = grainOverlay * 2. - 1.;
    float3 grainOverlayColor = float3(step(0., grainOverlayV));
    float grainOverlayStrength = (u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainOverlayV);
    grainOverlayStrength = pow(grainOverlayStrength, .8);
    grainOverlayStrength *= mask;
    color = mix(color, grainOverlayColor, min(1., .35 * grainOverlayStrength));

    opacity += .5 * grainOverlayStrength;
  }
  opacity = clamp(opacity, 0., 1.);

  return half4(half3(color), half(opacity));
}

// water.ts
namespace water {
constant float4 u_colorBack = float4(224, 242, 255, 255) / 255.0;

float2x2 rotate2D(float r) {
  return float2x2(cos(r), sin(r), -sin(r), cos(r));
}

float getCausticNoise(float2 uv, float t, float scale) {
  float2 n = float2(.1);
  float2 N = float2(.1);
  float2x2 m = rotate2D(.5);
  for (int j = 0; j < 6; j++) {
    uv *= m;
    n *= m;
    float2 q = uv * scale + float(j) + n + (.5 + .5 * float(j)) * (paperMod(float(j), 2.) - 1.) * t;
    n += sin(q);
    N += cos(q) / scale;
    scale *= 1.1;
  }
  return (N.x + N.y + 1.);
}

} // namespace water

fragment half4 waterFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace water;
  float imageAspect = photoAspect(u_image);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 imageUV = photoUV(centered, u_resolution, imageAspect, .68);
  float controlArea = photoControlArea(in.uv.y);
  float2 imageSize = float2(u_image.get_width(), u_image.get_height());
  float2 texel = imageUV * imageSize;
  float footprint = max(length(dfdx(texel)), length(dfdy(texel)));
  // Preserve the filtering required by the viewport and set a floor for remaining detail.
  float naturalLevel = log2(max(1., footprint));
  float detailLevel = mix(1.45, 2.65, controlArea) + log2(imageSize.y / 1080.);
  // Organic water refraction and drifting caustics. Keep the timer control band calmer.
  float waterLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 waterFlow = 0.55 * organicDelta2D(seconds * 0.42, 4.9);
  float2 field = (imageUV - .5) * float2(imageAspect, 1.) * 10. + waterFlow;
  float caustic = getCausticNoise(field, .38 * seconds + 0.45 * organicDelta(seconds * 0.52, 2.1), 1.7);
  float2 rippleGrad = float2(
      snoise(field * 0.36 + float2(seconds * 0.16, -seconds * 0.11)),
      snoise(field * 0.36 + float2(-seconds * 0.12, seconds * 0.18) + float2(7.3, 2.9))
  );
  float2 refractedUV = clamp(
      imageUV + rippleGrad * mix(0.0085, 0.0025, controlArea) * waterLive,
      float2(0.001), float2(0.999)
  );
  float4 image = u_image.sample(imageSampler, refractedUV, level(max(naturalLevel, detailLevel)));
  float3 color = u_colorBack.rgb * (1. - image.a) + image.rgb;
  float luminance = dot(color, float3(.2126, .7152, .0722));
  color = mix(color, float3(luminance), mix(.08, .25, controlArea));
  color = mix(color, float3(.49, .65, .64), .10 * controlArea);

  float light = smoothstep(1.32, 2.04, caustic) * photoPeripheralLight(in.uv.y);
  light *= 1. - .80 * controlArea;
  color = mix(color, float3(1., .88, .66), .26 * light);
  return half4(half3(color), 1.);
}

// image-dithering.ts
namespace imageDithering {
constant float4 u_colorFront = float4(155, 184, 157, 255) / 255.0;
constant float4 u_colorBack = float4(13, 25, 27, 255) / 255.0;
constant float4 u_colorHighlight = float4(223, 230, 211, 255) / 255.0;
constant float u_type = 4.0;
constant float u_pxSize = 2.0;
constant bool u_originalColors = false;
constant bool u_inverted = false;
constant float u_colorSteps = 2.0;

float4 sampleImage(texture2d<float> u_image, float2 uv) {
  float4 image = u_image.sample(imageSampler, uv);
  image.rgb /= max(image.a, .0001);
  return image;
}

float getUvFrame(float2 uv, float2 pad) {
  float aa = 0.0001;

  float left   = smoothstep(-pad.x, -pad.x + aa, uv.x);
  float right  = smoothstep(1.0 + pad.x, 1.0 + pad.x - aa, uv.x);
  float bottom = smoothstep(-pad.y, -pad.y + aa, uv.y);
  float top    = smoothstep(1.0 + pad.y, 1.0 + pad.y - aa, uv.y);

  return left * right * bottom * top;
}

} // namespace imageDithering

fragment half4 imageDitheringFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace imageDithering;
  float imageAspect = photoAspect(u_image);
  float u_pixelRatio = u_resolution.x / 400.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);

  float pxSize = u_pxSize * u_pixelRatio;
  float2 pxSizeUV = gl_FragCoord.xy - .5 * u_resolution;
  pxSizeUV /= pxSize;
  float2 canvasPixelizedUV = (floor(pxSizeUV) + .5) * pxSize;
  float2 normalizedUV = canvasPixelizedUV / u_resolution;

  float2 imageUV = photoUV(normalizedUV, u_resolution, imageAspect);
  float2 ditheringNoiseUV = canvasPixelizedUV;
  float4 image = sampleImage(u_image, imageUV);
  float frame = getUvFrame(imageUV, pxSize / u_resolution);

  int type = int(floor(u_type));
  float dithering = 0.0;

  float lum = dot(float3(.2126, .7152, .0722), image.rgb);
  lum = u_inverted ? (1. - lum) : lum;
  lum = pow(lum, .68);
  // Subtle dappled light breathing so Bayer stipples gently shimmer along tonal edges.
  float ditherLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 lightFlow = float2(seconds * 0.14, -seconds * 0.10) + 0.55 * organicDrift2D(seconds * 0.42, 4.3);
  float dappled = 0.65 * snoise(imageUV * float2(3.2, 3.8) + lightFlow)
                + 0.35 * snoise(imageUV * float2(6.4, 5.1) - lightFlow * 0.7);
  lum = clamp(lum + 0.085 * dappled * ditherLive, 0.0, 1.0);

  switch (type) {
    case 1: {
      dithering = step(hash21(ditheringNoiseUV), lum);
    } break;
    case 2:
    dithering = dithering::getBayerValue(pxSizeUV, 2);
    break;
    case 3:
    dithering = dithering::getBayerValue(pxSizeUV, 4);
    break;
    default :
    dithering = dithering::getBayerValue(pxSizeUV, 8);
    break;
  }

  float colorSteps = max(floor(u_colorSteps), 1.);
  float3 color = float3(0.0);
  float opacity = 1.;

  dithering -= .5;
  float brightness = clamp(lum + dithering / colorSteps, 0.0, 1.0);
  brightness = mix(0.0, brightness, frame);
  brightness = mix(0.0, brightness, image.a);
  float quantLum = floor(brightness * colorSteps + 0.5) / colorSteps;
  quantLum = mix(0.0, quantLum, frame);

  if (u_originalColors == true) {
    float3 normColor = image.rgb / max(lum, 0.001);
    color = normColor * quantLum;

    float quantAlpha = floor(image.a * colorSteps + 0.5) / colorSteps;
    opacity = mix(quantLum, 1., quantAlpha);
  } else {
    float3 fgColor = u_colorFront.rgb * u_colorFront.a;
    float fgOpacity = u_colorFront.a;
    float3 bgColor = u_colorBack.rgb * u_colorBack.a;
    float bgOpacity = u_colorBack.a;
    float3 hlColor = u_colorHighlight.rgb * u_colorHighlight.a;
    float hlOpacity = u_colorHighlight.a;

    fgColor = mix(fgColor, hlColor, step(1.02 - .02 * u_colorSteps, brightness));
    fgOpacity = mix(fgOpacity, hlOpacity, step(1.02 - .02 * u_colorSteps, brightness));

    color = fgColor * quantLum;
    opacity = fgOpacity * quantLum;
    color += bgColor * (1.0 - opacity);
    opacity += bgOpacity * (1.0 - opacity);
  }

  return half4(half3(color), half(opacity));
}

// halftone-dots.ts
namespace halftoneDots {
constant float4 u_colorFront = float4(43, 43, 43, 255) / 255.0;
constant float4 u_colorBack = float4(242, 241, 232, 255) / 255.0;
constant float u_radius = 1.25;
constant float u_contrast = 0.4;
constant float u_size = 0.5;
constant float u_grainMixer = 0.2;
constant float u_grainOverlay = 0.2;
constant float u_grainSize = 0.5;
constant float u_grid = 1.0;
constant bool u_originalColors = false;
constant bool u_inverted = false;
constant float u_type = 1.0;

float4 sampleImage(texture2d<float> u_image, float2 uv) {
  float4 image = u_image.sample(imageSampler, uv);
  image.rgb /= max(image.a, .0001);
  return image;
}

float imageValueNoise(float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = hash21(i);
  float b = hash21(i + float2(1.0, 0.0));
  float c = hash21(i + float2(0.0, 1.0));
  float d = hash21(i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float x1 = mix(a, b, u.x);
  float x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}

float lst(float edge0, float edge1, float x) {
  return clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0);
}

float sst(float edge0, float edge1, float x) {
  return smoothstep(edge0, edge1, x);
}

float getCircle(float2 uv, float r, float baseR) {
  r = mix(.25 * baseR, 0., r);
  float d = length(uv - .5);
  float aa = fwidth(d);
  return 1. - smoothstep(r - aa, r + aa, d);
}

float getCell(float2 uv) {
  float insideX = step(0.0, uv.x) * (1.0 - step(1.0, uv.x));
  float insideY = step(0.0, uv.y) * (1.0 - step(1.0, uv.y));
  return insideX * insideY;
}

float getCircleWithHole(float2 uv, float r, float baseR) {
  float cell = getCell(uv);

  r = mix(.75 * baseR, 0., r);
  float rMod = paperMod(r, .5);

  float d = length(uv - .5);
  float aa = fwidth(d);
  float circle = 1. - smoothstep(rMod - aa, rMod + aa, d);
  if (r < .5) {
    return circle;
  } else {
    return cell - circle;
  }
}

float getGooeyBall(float2 uv, float r, float baseR) {
  float d = length(uv - .5);
  float sizeRadius = .3;
  if (u_grid == 1.) {
    sizeRadius = .42;
  }
  sizeRadius = mix(sizeRadius * baseR, 0., r);
  d = 1. - sst(0., sizeRadius, d);

  d = pow(d, 2. + baseR);
  return d;
}

float getSoftBall(float2 uv, float r, float baseR) {
  float d = length(uv - .5);
  float sizeRadius = clamp(baseR, 0., 1.);
  sizeRadius = mix(.5 * sizeRadius, 0., r);
  d = 1. - lst(0., sizeRadius, d);
  float powRadius = 1. - lst(0., 2., baseR);
  d = pow(d, 4. + 3. * powRadius);
  return d;
}

float getUvFrame(float2 uv, float2 pad) {
  float aa = 0.0001;

  float left   = smoothstep(-pad.x, -pad.x + aa, uv.x);
  float right  = smoothstep(1.0 + pad.x, 1.0 + pad.x - aa, uv.x);
  float bottom = smoothstep(-pad.y, -pad.y + aa, uv.y);
  float top    = smoothstep(1.0 + pad.y, 1.0 + pad.y - aa, uv.y);

  return left * right * bottom * top;
}

float sigmoid(float x, float k) {
  return 1.0 / (1.0 + exp(-k * (x - 0.5)));
}

float getLumAtPx(texture2d<float> u_image, float2 uv, float contrast) {
  float4 tex = sampleImage(u_image, uv);
  float3 color = float3(
  sigmoid(tex.r, contrast),
  sigmoid(tex.g, contrast),
  sigmoid(tex.b, contrast)
  );
  float lum = dot(float3(0.2126, 0.7152, 0.0722), color);
  lum = mix(1., lum, tex.a);
  lum = u_inverted ? (1. - lum) : lum;
  return lum;
}

float getLumBall(texture2d<float> u_image, float2 p, float2 pad, float2 inCellOffset, float contrast, float baseR, float stepSize, float photoOffsetY, thread float4 &ballColor) {
  p += inCellOffset;
  float2 uv_i = floor(p);
  float2 uv_f = fract(p);
  float2 samplingUV = (uv_i + .5 - inCellOffset) * pad + float2(.5);
  float outOfFrame = getUvFrame(samplingUV, pad * stepSize);
  samplingUV.y += photoOffsetY;
  float lum = getLumAtPx(u_image, samplingUV, contrast);
  ballColor = u_image.sample(imageSampler, samplingUV);
  ballColor *= outOfFrame;

  float ball = 0.;
  if (u_type == 0.) {
    // classic
    ball = getCircle(uv_f, lum, baseR);
  } else if (u_type == 1.) {
    // gooey
    ball = getGooeyBall(uv_f, lum, baseR);
  } else if (u_type == 2.) {
    // holes
    ball = getCircleWithHole(uv_f, lum, baseR);
  } else if (u_type == 3.) {
    // soft
    ball = getSoftBall(uv_f, lum, baseR);
  }

  return ball * outOfFrame;
}

} // namespace halftoneDots

fragment half4 halftoneDotsFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace halftoneDots;
  float imageAspect = photoAspect(u_image);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float viewAspect = u_resolution.x / u_resolution.y;
  float narrowPortrait = 1. - smoothstep(.435, .455, viewAspect);
  // Leave a margin beside the raised wing when the phone crop becomes especially narrow.
  float centeredOnCrane = min(.39, .135 + .5 * viewAspect / imageAspect);
  float2 v_imageUV = photoUV(centered, u_resolution, imageAspect, mix(.39, centeredOnCrane, narrowPortrait));
  // Lift the crane above the timer in portrait and keep its raised wing in phone landscape.
  float phoneLandscape = smoothstep(1.45, 1.9, viewAspect);
  float photoOffsetY = .052 * photoPortraitWeight(u_resolution) - .065 * phoneLandscape;

  float stepMultiplier = 1.;
  if (u_type == 0.) {
    // classic
    stepMultiplier = 2.;
  } else if (u_type == 1. || u_type == 3.) {
    // gooey & soft
    stepMultiplier = 6.;
  }

  float cellsPerSide = mix(300., 7., pow(u_size, .7));
  if (u_size > 1.) {
    cellsPerSide = 7. / u_size;
  }
  cellsPerSide /= stepMultiplier;
  float cellSizeY = 1. / cellsPerSide;
  float2 pad = cellSizeY * float2(1. / imageAspect, 1.);
  if (u_type == 1. && u_grid == 1.) {
    // gooey diagonal grid works differently
    pad *= .7;
  }

  float2 uv = v_imageUV;
  uv -= float2(.5);
  uv /= pad;

  float contrast = mix(0., 15., pow(u_contrast, 1.5));
  float baseRadius = u_radius;
  if (u_originalColors == true) {
    contrast = mix(.1, 4., pow(u_contrast, 2.));
    baseRadius = 2. * pow(.5 * u_radius, .3);
  }
  float halftoneLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 breezeFlow = float2(seconds * 0.15, -seconds * 0.11) + 0.52 * organicDrift2D(seconds * 0.44, 5.7);
  float breeze = 0.65 * snoise(v_imageUV * float2(2.8, 3.4) + breezeFlow)
               + 0.35 * snoise(v_imageUV * float2(5.5, 4.7) - breezeFlow * 0.65);
  baseRadius *= 1.0 + 0.14 * breeze * halftoneLive;

  float totalShape = 0.;
  float3 totalColor = float3(0.);
  float totalOpacity = 0.;

  float4 ballColor;
  float shape;
  float stepSize = 1. / stepMultiplier;
  for (float x = -0.5; x < 0.5; x += stepSize) {
    for (float y = -0.5; y < 0.5; y += stepSize) {
      float2 offset = float2(x, y);

      if (u_grid == 1.) {
        float rowIndex = floor((y + .5) / stepSize);
        float colIndex = floor((x + .5) / stepSize);
        if (stepSize == 1.) {
          rowIndex = floor(uv.y + y + 1.);
          if (u_type == 1.) {
            colIndex = floor(uv.x + x + 1.);
          }
        }
        if (u_type == 1.) {
          if (paperMod(rowIndex + colIndex, 2.) == 1.) {
            continue;
          }
        } else {
          if (paperMod(rowIndex, 2.) == 1.) {
            offset.x += .5 * stepSize;
          }
        }
      }

      shape = getLumBall(u_image, uv, pad, offset, contrast, baseRadius, stepSize, photoOffsetY, ballColor);
      totalColor   += ballColor.rgb * shape;
      totalShape   += shape;
      totalOpacity += shape;
    }
  }

  const float eps = 1e-4;

  totalColor /= max(totalShape, eps);
  totalOpacity /= max(totalShape, eps);

  float finalShape = 0.;
  if (u_type == 0.) {
    finalShape = min(1., totalShape);
  } else if (u_type == 1.) {
    float aa = fwidth(totalShape);
    float th = .5;
    finalShape = smoothstep(th - aa, th + aa, totalShape);
  } else if (u_type == 2.) {
    finalShape = min(1., totalShape);
  } else if (u_type == 3.) {
    finalShape = totalShape;
  }

  float grainDensity = u_grainSize <= 1. ? mix(2000., 200., u_grainSize) : 200. / (u_grainSize * u_grainSize);
  float2 grainSize = grainDensity * float2(1., 1. / imageAspect);
  float2 grainUV = v_imageUV - .5;
  grainUV *= grainSize;
  grainUV += .5;
  if (u_grainMixer > 0.) {
    float grainMixer = min(u_grainMixer, 1.);
    float grainReach = .3 * max(u_grainMixer - 1., 0.);
    float grain = imageValueNoise(grainUV);
    grain = smoothstep(.55 - grainReach, .7 + .2 * grainMixer - grainReach, grain);
    grain *= grainMixer;
    finalShape = mix(finalShape, 0., grain);
  }

  float3 color = float3(0.);
  float opacity = 0.;

  if (u_originalColors == true) {
    color = totalColor * finalShape;
    opacity = totalOpacity * finalShape;

    float3 bgColor = u_colorBack.rgb * u_colorBack.a;
    color = color + bgColor * (1. - opacity);
    opacity = opacity + u_colorBack.a * (1. - opacity);
  } else {
    float3 fgColor = u_colorFront.rgb * u_colorFront.a;
    float fgOpacity = u_colorFront.a;
    float3 bgColor = u_colorBack.rgb * u_colorBack.a;
    float bgOpacity = u_colorBack.a;

    color = fgColor * finalShape;
    opacity = fgOpacity * finalShape;
    color += bgColor * (1. - opacity);
    opacity += bgOpacity * (1. - opacity);
  }

  if (u_grainOverlay > 0.) {
    float grainOverlay = imageValueNoise(rotate(grainUV, 1.) + float2(3.));
    grainOverlay = mix(grainOverlay, imageValueNoise(rotate(grainUV, 2.) + float2(-1.)), .5);
    grainOverlay = pow(grainOverlay, 1.3);

    float grainOverlayV = grainOverlay * 2. - 1.;
    float3 grainOverlayColor = float3(step(0., grainOverlayV));
    float grainOverlayStrength = (u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainOverlayV);
    grainOverlayStrength = pow(grainOverlayStrength, .8);
    color = mix(color, grainOverlayColor, min(1., .5 * grainOverlayStrength));

    opacity += .5 * grainOverlayStrength;
  }
  opacity = clamp(opacity, 0., 1.);

  return half4(half3(color), half(opacity));
}

// halftone-cmyk.ts
namespace halftoneCmyk {
constant float4 u_colorBack = float4(251, 250, 245, 255) / 255.0;
constant float4 u_colorC = float4(0, 180, 255, 255) / 255.0;
constant float4 u_colorM = float4(252, 81, 159, 255) / 255.0;
constant float4 u_colorY = float4(255, 216, 0, 255) / 255.0;
constant float4 u_colorK = float4(35, 31, 32, 255) / 255.0;
constant float u_size = 0.7;
constant float u_contrast = 1.0;
constant float u_grainSize = 0.5;
constant float u_grainMixer = 0.0;
constant float u_grainOverlay = 0.0;
constant float u_gridNoise = 0.2;
constant float u_softness = 0.5;
constant float u_floodC = 0.15;
constant float u_floodM = 0.0;
constant float u_floodY = 0.0;
constant float u_floodK = 0.0;
constant float u_gainC = 0.3;
constant float u_gainM = 0.0;
constant float u_gainY = 0.2;
constant float u_gainK = 0.0;
constant float u_type = 1.0;

float4 sampleImage(texture2d<float> u_image, float2 uv) {
  float4 image = u_image.sample(imageSampler, uv);
  image.rgb /= max(image.a, .0001);
  return image;
}

constant float shiftC = -.5;
constant float shiftM = -.25;
constant float shiftY = .2;
constant float shiftK = 0.;

// Precomputed sin/cos for rotation angles (15°, 75°, 0°, 45°)
constant float cosC = 0.9659258;  constant float sinC = 0.2588190;   // 15°
constant float cosM = 0.2588190;  constant float sinM = 0.9659258;   // 75°
constant float cosY = 1.0;        constant float sinY = 0.0;         // 0°
constant float cosK = 0.7071068;  constant float sinK = 0.7071068;   // 45°

float2 randomRG(texture2d<float> u_noiseTexture, float2 p) {
  float2 uv = floor(p) / 100. + .5;
  return u_noiseTexture.sample(noiseSampler, fract(uv)).rg;
}
float3 hash23(float2 p) {
  float3 p3 = fract(float3(p.xyx) * float3(0.3183099, 0.3678794, 0.3141592)) + 0.1;
  p3 += dot(p3, p3.yzx + 19.19);
  return fract(float3(p3.x * p3.y, p3.y * p3.z, p3.z * p3.x));
}

float sst(float edge0, float edge1, float x) {
  return smoothstep(edge0, edge1, x);
}

float3 valueNoise3(float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float3 a = hash23(i);
  float3 b = hash23(i + float2(1.0, 0.0));
  float3 c = hash23(i + float2(0.0, 1.0));
  float3 d = hash23(i + float2(1.0, 1.0));
  float2 u = f * f * (3.0 - 2.0 * f);
  float3 x1 = mix(a, b, u.x);
  float3 x2 = mix(c, d, u.x);
  return mix(x1, x2, u.y);
}

float getUvFrame(float2 uv, float2 pad) {
  float left   = smoothstep(-pad.x, 0., uv.x);
  float right  = smoothstep(1. + pad.x, 1., uv.x);
  float bottom = smoothstep(-pad.y, 0., uv.y);
  float top    = smoothstep(1. + pad.y, 1., uv.y);

  return left * right * bottom * top;
}

float4 RGBAtoCMYK(float4 rgba) {
  float k = 1. - max(max(rgba.r, rgba.g), rgba.b);
  float denom = 1. - k;
  float3 cmy = float3(0.);
  if (denom > 1e-5) {
    cmy = (1. - rgba.rgb - float3(k)) / denom;
  }
  return float4(cmy, k) * rgba.a;
}

float3 applyContrast(float3 rgb) {
  return clamp((rgb - 0.5) * u_contrast + 0.5, 0.0, 1.0);
}

// Single-component CMYK extractors with contrast built-in, alpha-aware
float getCyan(float4 rgba) {
  float3 c = clamp((rgba.rgb - 0.5) * u_contrast + 0.5, 0.0, 1.0);
  float maxRGB = max(max(c.r, c.g), c.b);
  return (maxRGB > 1e-5 ? (maxRGB - c.r) / maxRGB : 0.) * rgba.a;
}
float getMagenta(float4 rgba) {
  float3 c = clamp((rgba.rgb - 0.5) * u_contrast + 0.5, 0.0, 1.0);
  float maxRGB = max(max(c.r, c.g), c.b);
  return (maxRGB > 1e-5 ? (maxRGB - c.g) / maxRGB : 0.) * rgba.a;
}
float getYellow(float4 rgba) {
  float3 c = clamp((rgba.rgb - 0.5) * u_contrast + 0.5, 0.0, 1.0);
  float maxRGB = max(max(c.r, c.g), c.b);
  return (maxRGB > 1e-5 ? (maxRGB - c.b) / maxRGB : 0.) * rgba.a;
}
float getBlack(float4 rgba) {
  float3 c = clamp((rgba.rgb - 0.5) * u_contrast + 0.5, 0.0, 1.0);
  return (1. - max(max(c.r, c.g), c.b)) * rgba.a;
}

float2 cellCenterPos(texture2d<float> u_noiseTexture, float2 uv, float2 cellOffset, float channelIdx) {
  float2 cellCenter = floor(uv) + .5 + cellOffset;
  return cellCenter + (randomRG(u_noiseTexture, cellCenter + channelIdx * 50.) - .5) * u_gridNoise;
}

float2 gridToImageUV(float2 cellCenter, float cosA, float sinA, float shift, float2 pad) {
  float2 uvGrid = float2x2(cosA, -sinA, sinA, cosA) * (cellCenter - shift);
  return uvGrid * pad + 0.5;
}

void colorMask(float2 pos, float2 cellCenter, float rad, float transparency, float grain, float channelAddon, float channelgain, float generalComp, bool isJoined, thread float &outMask) {
  float dist = length(pos - cellCenter);

  float radius = rad;
  radius *= (1. + generalComp);
  radius += (.15 + channelgain * radius);
  radius = max(0., radius);
  radius = mix(0., radius, transparency);
  radius += channelAddon;
  radius *= (1. - grain);
  radius = max(radius, 1e-4);

  float mask = 1. - sst(0., radius, dist);
  if (isJoined) {
    // ink or sharp (joined)
    mask = pow(mask, 1.2);
  } else {
    // dots (separate)
    mask = sst(.5 - .5 * u_softness, .51 + .49 * u_softness, mask);
  }

  mask *= mix(1., mix(.5, 1., 1.5 * radius), u_softness);
  outMask += mask;
}

float3 applyInk(float3 paper, float3 inkColor, float cov) {
  float3 inkEffect = mix(float3(1.0), inkColor, clamp(cov, 0.0, 1.0));
  return paper * inkEffect;
}

} // namespace halftoneCmyk

fragment half4 halftoneCmykFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_noiseTexture [[texture(0)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace halftoneCmyk;
  float imageAspect = photoAspect(u_image);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_imageUV = photoUV(centered, u_resolution, imageAspect);

  float2 uv = v_imageUV;

  float cellsPerSide = mix(400.0, 7.0, pow(u_size, 0.7));
  if (u_size > 1.) {
    cellsPerSide = 7. / u_size;
  }
  float cellSizeY = 1.0 / cellsPerSide;
  float2 pad = cellSizeY * float2(1.0 / imageAspect, 1.0);
  float2 uvGrid = (uv - .5) / pad;
  float insideImageBox = getUvFrame(uv, pad);

  float generalComp = .1 * u_softness + .1 * u_gridNoise + .1 * (1. - step(0.5, u_type)) * (1.5 - u_softness);

  float2 driftC = 0.22 * organicDelta2D(seconds * 0.52, 1.7);
  float2 driftM = 0.22 * organicDelta2D(seconds * 0.47, 5.3);
  float2 driftY = 0.22 * organicDelta2D(seconds * 0.58, 9.1);
  float2 uvC = float2x2(cosC, sinC, -sinC, cosC) * uvGrid + shiftC + driftC;
  float2 uvM = float2x2(cosM, sinM, -sinM, cosM) * uvGrid + shiftM + driftM;
  float2 uvY = float2x2(cosY, sinY, -sinY, cosY) * uvGrid + shiftY + driftY;
  float2 uvK = float2x2(cosK, sinK, -sinK, cosK) * uvGrid + shiftK;

  float grainDensity = u_grainSize <= 1. ? mix(2000., 200., u_grainSize) : 200. / (u_grainSize * u_grainSize);
  float2 grainSize = grainDensity * float2(1., 1. / imageAspect);
  float2 grainUV = (v_imageUV - .5) * grainSize + .5;
  // shared by the grain mixer and the grain overlay, skip it when neither is on
  float3 noiseValues = float3(0.);
  if (u_grainMixer > 0. || u_grainOverlay > 0.) {
    noiseValues = valueNoise3(grainUV);
  }
  float grain = sst(.55, 1., noiseValues.r);
  grain *= u_grainMixer;

  float outMask[4] = {};
  bool isJoined = u_type > 0.5;

  if (u_type < 1.5) {
    // dots or ink: per-cell color sampling
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        float2 cellOffset = float2(float(dx), float(dy));

        float2 cellCenterC = cellCenterPos(u_noiseTexture, uvC, cellOffset, 0.);
        float4 texC = sampleImage(u_image, gridToImageUV(cellCenterC, cosC, sinC, shiftC, pad));
        colorMask(uvC, cellCenterC, getCyan(texC), insideImageBox * texC.a, grain, u_floodC, u_gainC, generalComp, isJoined, outMask[0]);

        float2 cellCenterM = cellCenterPos(u_noiseTexture, uvM, cellOffset, 1.);
        float4 texM = sampleImage(u_image, gridToImageUV(cellCenterM, cosM, sinM, shiftM, pad));
        colorMask(uvM, cellCenterM, getMagenta(texM), insideImageBox * texM.a, grain, u_floodM, u_gainM, generalComp, isJoined, outMask[1]);

        float2 cellCenterY = cellCenterPos(u_noiseTexture, uvY, cellOffset, 2.);
        float4 texY = sampleImage(u_image, gridToImageUV(cellCenterY, cosY, sinY, shiftY, pad));
        colorMask(uvY, cellCenterY, getYellow(texY), insideImageBox * texY.a, grain, u_floodY, u_gainY, generalComp, isJoined, outMask[2]);

        float2 cellCenterK = cellCenterPos(u_noiseTexture, uvK, cellOffset, 3.);
        float4 texK = sampleImage(u_image, gridToImageUV(cellCenterK, cosK, sinK, shiftK, pad));
        colorMask(uvK, cellCenterK, getBlack(texK), insideImageBox * texK.a, grain, u_floodK, u_gainK, generalComp, isJoined, outMask[3]);
      }
    }
  } else {
    // sharp: direct px color sampling
    float4 tex = sampleImage(u_image, uv);
    tex.rgb = applyContrast(tex.rgb);
    insideImageBox *= tex.a;
    float4 cmykOriginal = RGBAtoCMYK(tex);
    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        float2 cellOffset = float2(float(dx), float(dy));

        colorMask(uvC, cellCenterPos(u_noiseTexture, uvC, cellOffset, 0.), cmykOriginal.x, insideImageBox, grain, u_floodC, u_gainC, generalComp, isJoined, outMask[0]);
        colorMask(uvM, cellCenterPos(u_noiseTexture, uvM, cellOffset, 1.), cmykOriginal.y, insideImageBox, grain, u_floodM, u_gainM, generalComp, isJoined, outMask[1]);
        colorMask(uvY, cellCenterPos(u_noiseTexture, uvY, cellOffset, 2.), cmykOriginal.z, insideImageBox, grain, u_floodY, u_gainY, generalComp, isJoined, outMask[2]);
        colorMask(uvK, cellCenterPos(u_noiseTexture, uvK, cellOffset, 3.), cmykOriginal.w, insideImageBox, grain, u_floodK, u_gainK, generalComp, isJoined, outMask[3]);
      }
    }
  }

  float shape;

  float C = outMask[0];
  float M = outMask[1];
  float Y = outMask[2];
  float K = outMask[3];

  if (isJoined) {
    // ink or sharp: apply threshold for joined dots
    float th = .5;
    float sLeft = th * u_softness;
    float sRight = (1. - th) * u_softness + .01;
    C = smoothstep(th - sLeft - fwidth(C), th + sRight, C);
    M = smoothstep(th - sLeft - fwidth(M), th + sRight, M);
    Y = smoothstep(th - sLeft - fwidth(Y), th + sRight, Y);
    K = smoothstep(th - sLeft - fwidth(K), th + sRight, K);
  }

  C *= u_colorC.a;
  M *= u_colorM.a;
  Y *= u_colorY.a;
  K *= u_colorK.a;

  float3 ink = float3(1.);
  ink = applyInk(ink, u_colorK.rgb, K);
  ink = applyInk(ink, u_colorC.rgb, C);
  ink = applyInk(ink, u_colorM.rgb, M);
  ink = applyInk(ink, u_colorY.rgb, Y);

  shape = clamp(max(max(C, M), max(Y, K)), 0., 1.);

  float3 color = u_colorBack.rgb * u_colorBack.a;

  float opacity = u_colorBack.a;
  color = mix(color, ink, shape);
  opacity += shape;
  opacity = clamp(opacity, 0., 1.);

  if (u_grainOverlay > 0.) {
    float grainOverlay = mix(noiseValues.g, noiseValues.b, .5);
    grainOverlay = pow(grainOverlay, 1.3);

    float grainOverlayV = grainOverlay * 2. - 1.;
    float3 grainOverlayColor = float3(step(0., grainOverlayV));
    float grainOverlayStrength = (u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainOverlayV);
    grainOverlayStrength = pow(grainOverlayStrength, .8);
    color = mix(color, grainOverlayColor, min(1., .5 * grainOverlayStrength));

    opacity += .5 * grainOverlayStrength;
    opacity = clamp(opacity, 0., 1.);
  }

  // Use the photograph as the paper stock and leave light, low-chroma areas largely unprinted.
  float4 source = sampleImage(u_image, v_imageUV);
  float3 stock = mix(u_colorBack.rgb, source.rgb, source.a);
  float luminance = dot(stock, float3(.2126, .7152, .0722));
  float chroma = max(max(stock.r, stock.g), stock.b) - min(min(stock.r, stock.g), stock.b);
  float paper = smoothstep(.65, .86, luminance) * (1. - smoothstep(.07, .24, chroma));
  float controlArea = photoControlArea(in.uv.y);
  stock = mix(float3(luminance), stock, mix(.87, .72, controlArea));
  stock = mix(stock, u_colorBack.rgb, .62 * paper);
  float inkStrength = mix(.60, .30, controlArea) * mix(1., .06, paper);
  color = mix(stock, color, inkStrength);
  float cmykLive = smoothstep(0.0, 0.001, abs(seconds));
  float2 printLightFlow = float2(seconds * 0.11, -seconds * 0.08) + 0.45 * organicDrift2D(seconds * 0.38, 6.2);
  float printLight = snoise(v_imageUV * float2(2.4, 3.0) + printLightFlow);
  color *= 1.0 + 0.045 * printLight * cmykLive;

  return half4(half3(color), half(opacity));
}

// lens-distortion.ts
namespace lensDistortion {
constant float u_spread = 0.48;
constant float u_bias = 1.0;
constant float u_angle = 0.0;
constant float u_perspective = 0.1;
constant float u_count = 35.0;
constant float u_dispersion = 0.72;
constant float u_dispersionShift = 0.0;
constant float u_dispersionColor = 0.6;
constant float u_focusCenter = 0.8;
constant float u_focusEdges = 1.0;
constant float u_swirl = 0.35;
constant float u_noise = 0.0;
constant float u_noiseFrequency = 0.25;
constant float u_noiseOffset = 0.0;
constant float u_lensBulge = 0.0;
constant float u_lensCircle = 0.0;
constant float u_grainMixer = 0.0;
constant float u_grainOverlay = 0.0;
constant float u_imageX = 0.0;
constant float u_imageY = 0.0;

float imageValueNoise(float2 st) {
  float2 i = floor(st);
  float2 f = fract(st);
  float a = hash21(i);
  float b = hash21(i + float2(1., 0.));
  float c = hash21(i + float2(0., 1.));
  float d = hash21(i + float2(1., 1.));
  float2 u = f * f * (3. - 2. * f);
  return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float getUvFrame(float2 uv) {
  float2 invAA = 1. / clamp(fwidth(uv), 1e-5, .02);
  float2 lo = clamp(uv * invAA + .5, 0., 1.);
  float2 hi = clamp((1. - uv) * invAA + .5, 0., 1.);
  return lo.x * hi.x * lo.y * hi.y;
}

float4 sampleOverWhite(texture2d<float> u_image, float2 uv) {
  float4 img = u_image.sample(imageSampler, uv);
  float frame = getUvFrame(uv);
  float cover = img.a * frame;
  return float4(1. - cover + img.rgb * frame, cover);
}

float3 hueColor(float hue) {
  float3 rgb = clamp(abs(paperMod(hue * 6. + float3(0., 4., 2.), 6.) - 3.) - 1., 0., 1.);
  rgb = rgb * rgb * (3. - 2. * rgb);
  return rgb;
}

float boxInradius(float imageAspect) {
  return .5 * min(imageAspect, 1.);
}

float boxOutradius(float imageAspect) {
  return .5 * length(float2(imageAspect, 1.));
}

float spreadReach() {
  float spread = abs(u_spread);
  return .7 * pow(spread, 1.3 + 2.7 * spread);
}

float innerCircleMask(float radius, float inradius) {
  return 1. - smoothstep(.5 * inradius, 1.1 * inradius, radius);
}

float dispersionCurve(float t, float biasPow) {
  float mirroredT = u_bias < 0. ? 1. - t : t;
  float curved = pow(mirroredT, biasPow);
  return u_bias < 0. ? 1. - curved : curved;
}

float2 getSpread(float2 fromCenter, float radius, float2 warpedUV, float edgeAA, float inradius, float outradius, float reach, float imageAspect, thread float &outStrength) {
  float angleRad = paperRadians(u_angle);
  float2 uniformDir = float2(cos(angleRad), sin(angleRad));

  float invInradius = 1. / inradius;
  float2 radialDir = fromCenter * invInradius;
  float maxLen = (outradius + reach) * invInradius;
  float radialLen = radius * invInradius;
  if (radialLen > maxLen) radialDir *= maxLen / radialLen;
  float2 spreadDir = mix(uniformDir, radialDir, u_perspective);

  float bandProximity = smoothstep(inradius * .8, inradius, radius);
  float lensCircleMaxing = bandProximity * u_lensCircle * u_lensCircle * u_lensCircle;
  spreadDir = mix(spreadDir, radialDir, lensCircleMaxing);

  float2 warpedAbs = abs(warpedUV - .5);
  float inner = mix(1., smoothstep(0., mix(inradius, outradius, u_focusCenter), radius), u_focusCenter);
  float boxDist = max(warpedAbs.x, warpedAbs.y) * 2.;
  float outer = mix(1., 1. - min(boxDist, 1.), u_focusEdges);
  float strength = inner * outer;

  strength *= mix(1., mix(.15, .03, max(-u_lensBulge, 0.)), lensCircleMaxing);

  float2 outside = max(warpedAbs - .5, 0.);
  float margin = max(reach * length(spreadDir) * (1. - u_lensCircle), edgeAA);
  strength *= 1. - smoothstep(0., margin, length(outside));

  outStrength = strength;
  float2 axis = spreadDir * (reach * strength);

  if (u_noise > 0.) {
    float turn = (imageValueNoise(fromCenter * u_noiseFrequency * 18. + u_noiseOffset * 30.) - .5) * 2. * u_noise;
    float cs = cos(turn), sn = sin(turn);
    axis = float2x2(cs, -sn, sn, cs) * axis;
  }

  axis.x /= imageAspect;
  return axis;
}

float2 lensWarp(float2 fromCenter, float radius, float inradius, float imageAspect, thread float &bulgeFade) {
  bulgeFade = 1.;
  if (u_lensBulge == 0. && u_lensCircle <= 0.) return fromCenter;
  if (radius < 1e-5) return fromCenter;

  float r = radius;

  if (u_lensBulge != 0.) {
    float rn = radius / inradius;
    float bulge = abs(u_lensBulge) * (u_lensBulge > 0. ? 1.4 : 1.2);
    if (u_lensBulge > 0.) bulgeFade = 1. - smoothstep(1.45, 1.53, rn * bulge);
    float map = u_lensBulge > 0.
      ? tan(min(rn * bulge, 1.53)) / tan(bulge)
      : atan(rn * tan(bulge)) / bulge;
    float bulgeScale = map / rn;
    fromCenter *= bulgeScale;
    r *= bulgeScale;
  }

  if (u_lensCircle > 0.) {
    float2 dir = fromCenter / max(r, 1e-5);
    float2 halfBox = float2(imageAspect, 1.) * .5;
    float rBox = min(halfBox.x / max(abs(dir.x), 1e-4), halfBox.y / max(abs(dir.y), 1e-4));
    float band = inradius * mix(.03, .2, .5 * (u_lensBulge + 1.));
    float innerEdge = inradius - band;
    float over = smoothstep(0., 1., (r - innerEdge) / band);
    float g = r + (rBox - inradius) * pow(over, 14.);
    fromCenter = dir * mix(r, g, u_lensCircle);
  }

  return fromCenter;
}

} // namespace lensDistortion

fragment half4 lensDistortionFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace lensDistortion;
  float imageAspect = photoAspect(u_image);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_imageUV = photoUV(centered, u_resolution, imageAspect, .83);

  float2 uv = v_imageUV;

  float invAspect = 1. / imageAspect;
  float inradius = boxInradius(imageAspect);
  float outradius = boxOutradius(imageAspect);
  float reach = spreadReach();

  float2 lensShift = 0.032 * organicDelta2D(seconds * 0.58, 5.2);
  float2 fromCenter = uv - .5 + lensShift;
  fromCenter.x *= imageAspect;
  float radius = length(fromCenter);

  float bulgeFade;
  float2 warpedFromCenter = lensWarp(fromCenter, radius, inradius, imageAspect, bulgeFade);
  float2 baseUV = float2(warpedFromCenter.x * invAspect, warpedFromCenter.y) + .5;

  float2 baseDerivative = fwidth(baseUV);
  float edgeAA = clamp(2. * max(baseDerivative.x, baseDerivative.y), .001, .02);

  float spreadStrength;
  float2 spreadAxis = getSpread(fromCenter, radius, baseUV, edgeAA, inradius, outradius, reach, imageAspect, spreadStrength);
  if (u_spread < 0.) spreadAxis = -spreadAxis;

  float2 grainUV = float2(0.);
  if (u_grainMixer > 0. || u_grainOverlay > 0.) {
    float2 dudx = dfdx(v_imageUV);
    float2 dudy = dfdy(v_imageUV);
    grainUV = (v_imageUV - .5) * (.8 / float2(length(dudx), length(dudy))) + .5;
  }

  if (u_grainMixer > 0.) {
    float grainSeed = imageValueNoise(grainUV);
    float2 jit = fract(grainSeed * float2(157.31, 113.57)) * 2. - 1.;
    spreadAxis += jit * .3 * u_grainMixer * length(spreadAxis);
  }

  float count = floor(u_count);
  int countInteger = int(count);

  float invCount = 1. / count;
  float invSpan = 1. / max(count - 1., 1.);
  float hueBase = u_dispersionColor + .5 + 0.06 * organicDelta(seconds * 0.36, 1.9);
  float biasPower = 1. + 2. * abs(u_bias);
  float2 tapBias = .5 - float2(u_imageX, u_imageY);

  float centerAmount = clamp(1. - u_dispersionShift, 0., 1.);
  float edgesAmount = clamp(1. + u_dispersionShift, 0., 1.);
  float shiftCircle = exp2(u_dispersionShift - clamp(u_dispersionShift, -1., 1.));
  float dispersion = u_dispersion * mix(edgesAmount, centerAmount, innerCircleMask(radius, inradius * shiftCircle));
  float dispersionPower = pow(dispersion, .8) * (1.0 + 0.15 * organicDelta(seconds * 0.46, 8.1));

  float warpedRadius = length(warpedFromCenter);
  float swirlAngle = u_swirl * .4 * PI * spreadStrength * u_spread * min(1., inradius / max(warpedRadius, 1e-4));

  float3 colorSum = float3(0.);
  float3 weightSum = float3(0.);
  float coverSum = 0.;

  for (int i = 0; i < 50; i++) {
    if (i >= countInteger) break;

    float layer = float(i);
    float hue = hueBase + layer * invCount;

    float spread = layer * invSpan;
    if (u_bias != 0.) spread = dispersionCurve(spread, biasPower);

    // mix(axis, -axis, spread) is axis scaled by the signed position along the fan
    float fanPos = 1. - 2. * spread;
    float2 tapUV = baseUV + spreadAxis * fanPos - .5;

    if (u_swirl != 0.) {
      tapUV.x *= imageAspect;
      tapUV = rotate(tapUV, swirlAngle * fanPos);
      tapUV.x *= invAspect;
    }

    float4 tap = sampleOverWhite(u_image, tapUV + tapBias);
    float3 weight = 1. - dispersionPower * hueColor(hue);

    colorSum += tap.rgb * weight;
    weightSum += weight;
    coverSum += tap.a;
  }

  float3 color = colorSum / max(weightSum, 1e-4);
  float coverAvg = coverSum * invCount;

  float ground = min(color.r, min(color.g, color.b));
  float alpha = max(coverAvg, 1. - ground);
  float3 premult = max(color - (1. - alpha), 0.);
  float4 fragColor = float4(premult, alpha) * bulgeFade;

  float3 fringe = max(premult - min(premult.r, min(premult.g, premult.b)), 0.);
  float gleam = photoEdgeGleam(in.uv, seconds);
  fragColor.rgb += .18 * gleam * fringe * (fragColor.a - fragColor.rgb);
  float brightness = dot(fragColor.rgb, float3(.2126, .7152, .0722));
  float timerZone = 1. - photoPeripheralLight(in.uv.y);
  fragColor.rgb *= 1. - .34 * timerZone * smoothstep(.12, .65, brightness);

  if (u_grainOverlay > 0.) {
    float grain = imageValueNoise(rotate(grainUV, 1.) + float2(3.));
    grain = mix(grain, imageValueNoise(rotate(grainUV, 2.) + float2(-1.)), .5);
    grain = pow(grain, 1.3);
    float grainV = grain * 2. - 1.;
    float grainStrength = pow((u_grainOverlay <= 1. ? u_grainOverlay : sqrt(u_grainOverlay)) * abs(grainV), .8) * fragColor.a;
    fragColor.rgb = mix(fragColor.rgb, float3(step(0., grainV)) * fragColor.a, min(1., .35 * grainStrength));
  }
  return half4(fragColor);
}

// heatmap.ts
namespace heatmap {
constant float4 u_colorBack = float4(0, 0, 0, 255) / 255.0;
constant float4 u_colors[] = {
    float4(17, 32, 106, 255) / 255.0,
    float4(31, 59, 162, 255) / 255.0,
    float4(47, 99, 231, 255) / 255.0,
    float4(107, 215, 255, 255) / 255.0,
    float4(255, 230, 121, 255) / 255.0,
    float4(255, 153, 30, 255) / 255.0,
    float4(255, 76, 0, 255) / 255.0
};
constant float u_colorsCount = 7.0;
constant float u_angle = 0.0;
constant float u_noise = 0.0;
constant float u_innerGlow = 0.5;
constant float u_outerGlow = 0.5;
constant float u_contour = 0.5;

float getImgFrame(float2 uv, float th) {
  float frame = 1.;
  frame *= smoothstep(0., th, uv.y);
  frame *= 1. - smoothstep(1. - th, 1., uv.y);
  frame *= smoothstep(0., th, uv.x);
  frame *= 1. - smoothstep(1. - th, 1., uv.x);
  return frame;
}

float circle(float2 uv, float2 c, float2 r) {
  return 1. - smoothstep(r[0], r[1], length(uv - c));
}

float lst(float edge0, float edge1, float x) {
  return clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0);
}

float sst(float edge0, float edge1, float x) {
  return smoothstep(edge0, edge1, x);
}

float shadowShape(float2 uv, float t, float contour) {
  float2 scaledUV = uv;

  // base shape tranjectory
  float posY = mix(-1., 2., t);

  // scaleX when it's moving down
  scaledUV.y -= .5;
  float mainCircleScale = sst(0., .8, posY) * lst(1.4, .9, posY);
  scaledUV *= float2(1., 1. + 1.5 * mainCircleScale);
  scaledUV.y += .5;

  // base shape
  float innerR = .4;
  float outerR = 1. - .3 * (sst(.1, .2, t) * (1. - sst(.2, .5, t)));
  float s = circle(scaledUV, float2(.5, posY - .2), float2(innerR, outerR));
  s = pow(s, 1.4);
  s *= 1.2;

  // flat gradient to take over the shadow shape
  float topFlattener = 0.;
  {
    float pos = posY - uv.y;
    float edge = 1.2;
    topFlattener = lst(-.4, 0., pos) * (1. - sst(.0, edge, pos));
    topFlattener = pow(topFlattener, 3.);
    float topFlattenerMixer = (1. - sst(.0, .3, pos));
    s = mix(topFlattener, s, topFlattenerMixer);
  }

  // apple right circle
  {
    float visibility = sst(.6, .7, t) * (1. - sst(.8, .9, t));
    float angle = -2. -t * TWO_PI;
    float rightCircle = circle(uv, float2(.95 - .2 * cos(angle), .4 - .1 * sin(angle)), float2(.15, .3));
    rightCircle *= visibility;
    s = mix(s, 0., rightCircle);
  }

  // apple top circle
  {
    float topCircle = circle(uv, float2(.5, .19), float2(.05, .25));
    topCircle += 2. * contour * circle(uv, float2(.5, .19), float2(.2, .5));
    float visibility = .55 * sst(.2, .3, t) * (1. - sst(.3, .45, t));
    topCircle *= visibility;
    s = mix(s, 0., topCircle);
  }

  float leafMask = circle(uv, float2(.53, .13), float2(.08, .19));
  leafMask = mix(leafMask, 0., 1. - sst(.4, .54, uv.x));
  leafMask = mix(0., leafMask, sst(.0, .2, uv.y));
  leafMask *= (sst(.5, 1.1, posY) * sst(1.5, 1.3, posY));
  s += leafMask;

  // apple bottom circle
  {
    float visibility = sst(.0, .4, t) * (1. - sst(.6, .8, t));
    s = mix(s, 0., visibility * circle(uv, float2(.52, .92), float2(.09, .25)));
  }

  // random balls that are invisible if apple logo is selected
  {
    float pos = sst(.0, .6, t) * (1. - sst(.6, 1., t));
    s = mix(s, .5, circle(uv, float2(.0, 1.2 - .5 * pos), float2(.1, .3)));
    s = mix(s, .0, circle(uv, float2(1., .5 + .5 * pos), float2(.1, .3)));

    s = mix(s, 1., circle(uv, float2(.95, .2 + .2 * sst(.3, .4, t) * sst(.7, .5, t)), float2(.07, .22)));
    s = mix(s, 1., circle(uv, float2(.95, .2 + .2 * sst(.3, .4, t) * (1. - sst(.5, .7, t))), float2(.07, .22)));
    s /= max(1e-4, sst(1., .85, uv.y));
  }

  s = clamp(0., 1., s);
  return s;
}

float blurEdge3x3(texture2d<float> tex, float2 uv, float2 dudx, float2 dudy, float radius, float centerSample) {
  float2 texel = 1.0 / float2(float2(tex.get_width(), tex.get_height()));
  float2 r = radius * texel;

  float w1 = 1.0, w2 = 2.0, w4 = 4.0;
  float norm = 16.0;
  float sum = w4 * centerSample;

  sum += w2 * tex.sample(imageSampler, uv + float2(0.0, -r.y), gradient2d(dudx, dudy)).g;
  sum += w2 * tex.sample(imageSampler, uv + float2(0.0, r.y), gradient2d(dudx, dudy)).g;
  sum += w2 * tex.sample(imageSampler, uv + float2(-r.x, 0.0), gradient2d(dudx, dudy)).g;
  sum += w2 * tex.sample(imageSampler, uv + float2(r.x, 0.0), gradient2d(dudx, dudy)).g;

  sum += w1 * tex.sample(imageSampler, uv + float2(-r.x, -r.y), gradient2d(dudx, dudy)).g;
  sum += w1 * tex.sample(imageSampler, uv + float2(r.x, -r.y), gradient2d(dudx, dudy)).g;
  sum += w1 * tex.sample(imageSampler, uv + float2(-r.x, r.y), gradient2d(dudx, dudy)).g;
  sum += w1 * tex.sample(imageSampler, uv + float2(r.x, r.y), gradient2d(dudx, dudy)).g;

  return sum / norm;
}

} // namespace heatmap

fragment half4 heatmapFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace heatmap;
  float u_time = seconds * 1.0 + 5.8;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 0.9);
  float2 v_imageUV = objectUV(centered, u_resolution, 0.9) * float2(1.0, -1.0) + 0.5;

  float2 uv = v_objectUV + .5;
  uv.y = 1. - uv.y;

  float2 imgUV = v_imageUV;
  imgUV -= .5;
  imgUV *= 0.5714285714285714;
  imgUV += .5;
  float imgSoftFrame = getImgFrame(imgUV, .03);

  float4 img = u_image.sample(imageSampler, imgUV);
  float2 dudx = dfdx(imgUV);
  float2 dudy = dfdy(imgUV);

  if (img.a == 0.) {
    return half4(u_colorBack);
  }

  float t = .1 * u_time;
  t -= .3;

  float tCopy = t + 1. / 3.;
  float tCopy2 = t + 2. / 3.;

  t = paperMod(t, 1.);
  tCopy = paperMod(tCopy, 1.);
  tCopy2 = paperMod(tCopy2, 1.);

  float2 animationUV = imgUV - float2(.5);
  float angle = -u_angle * PI / 180.;
  float cosA = cos(angle);
  float sinA = sin(angle);
  animationUV = float2(
  animationUV.x * cosA - animationUV.y * sinA,
  animationUV.x * sinA + animationUV.y * cosA
  ) + float2(.5);

  float shape = img[0];

  img[1] = blurEdge3x3(u_image, imgUV, dudx, dudy, 8., img[1]);

  float outerBlur = 1. - mix(1., img[1], shape);
  float innerBlur = mix(img[1], 0., shape);
  float contour = mix(img[2], 0., shape);

  outerBlur *= imgSoftFrame;

  float shadow = shadowShape(animationUV, t, innerBlur);
  float shadowCopy = shadowShape(animationUV, tCopy, innerBlur);
  float shadowCopy2 = shadowShape(animationUV, tCopy2, innerBlur);

  float inner = .8 + .8 * innerBlur;
  inner = mix(inner, 0., shadow);
  inner = mix(inner, 0., shadowCopy);
  inner = mix(inner, 0., shadowCopy2);

  inner *= mix(0., 2., u_innerGlow);

  inner += (u_contour * 2.) * contour;
  inner = min(1., inner);
  inner *= (1. - shape);

  float outer = 0.;
  {
    t *= 3.;
    t = paperMod(t - .1, 1.);

    outer = .9 * pow(outerBlur, .8);
    float y = paperMod(animationUV.y - t, 1.);
    float animatedMask = sst(.3, .65, y) * (1. - sst(.65, 1., y));
    animatedMask = .5 + animatedMask;
    outer *= animatedMask;
    outer *= mix(0., 5., pow(u_outerGlow, 2.));
    outer *= imgSoftFrame;
  }

  inner = pow(inner, 1.2);
  float heat = clamp(inner + outer, 0., 1.);

  heat += (.005 + .35 * u_noise) * (fract(sin(dot(uv, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  float mixer = heat * u_colorsCount;
  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;
  float outerShape = 0.;
  for (int i = 1; i < 11; i++) {
    if (i > int(u_colorsCount)) break;
    float m = clamp(mixer - float(i - 1), 0., 1.);
    if (i == 1) {
      outerShape = m;
    }
    float4 c = u_colors[i - 1];
    c.rgb *= c.a;
    gradient = mix(gradient, c, m);
  }

  float3 color = gradient.rgb * outerShape;
  float opacity = gradient.a * outerShape;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1.0 - opacity);
  opacity = opacity + u_colorBack.a * (1.0 - opacity);

  color += .02 * (fract(sin(dot(uv + 1., float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// liquid-metal.ts
namespace liquidMetal {
constant float4 u_colorBack = float4(170, 170, 172, 255) / 255.0;
constant float4 u_colorTint = float4(255, 255, 255, 255) / 255.0;
constant float u_softness = 0.1;
constant float u_repetition = 2.0;
constant float u_shiftRed = 0.3;
constant float u_shiftBlue = 0.3;
constant float u_distortion = 0.07;
constant float u_contour = 0.4;
constant float u_angle = 70.0;

float getColorChanges(float c1, float c2, float stripe_p, float3 w, float blur, float bump, float tint) {

  float ch = mix(c2, c1, smoothstep(.0, 2. * blur, stripe_p));

  float border = w[0];
  ch = mix(ch, c2, smoothstep(border, border + 2. * blur, stripe_p));

  {
    bump = smoothstep(.2, .8, bump);
  }
  border = w[0] + .4 * (1. - bump) * w[1];
  ch = mix(ch, c1, smoothstep(border, border + 2. * blur, stripe_p));

  border = w[0] + .5 * (1. - bump) * w[1];
  ch = mix(ch, c2, smoothstep(border, border + 2. * blur, stripe_p));

  border = w[0] + w[1];
  ch = mix(ch, c1, smoothstep(border, border + 2. * blur, stripe_p));

  float gradient_t = (stripe_p - w[0] - w[1]) / w[2];
  float gradient = mix(c1, c2, smoothstep(0., 1., gradient_t));
  ch = mix(ch, gradient, smoothstep(border, border + .5 * blur, stripe_p));

  // Tint color is applied with color burn blending
  ch = mix(ch, 1. - min(1., (1. - ch) / max(tint, 0.0001)), u_colorTint.a);
  return ch;
}

float getImgFrame(float2 uv, float th) {
  float frame = 1.;
  frame *= smoothstep(0., th, uv.y);
  frame *= 1.0 - smoothstep(1. - th, 1., uv.y);
  frame *= smoothstep(0., th, uv.x);
  frame *= 1.0 - smoothstep(1. - th, 1., uv.x);
  return frame;
}

float blurEdge3x3(texture2d<float> tex, float2 uv, float2 dudx, float2 dudy, float radius, float centerSample) {
  float2 texel = 1.0 / float2(float2(tex.get_width(), tex.get_height()));
  float2 r = radius * texel;

  float w1 = 1.0, w2 = 2.0, w4 = 4.0;
  float norm = 16.0;
  float sum = w4 * centerSample;

  sum += w2 * tex.sample(imageSampler, uv + float2(0.0, -r.y), gradient2d(dudx, dudy)).r;
  sum += w2 * tex.sample(imageSampler, uv + float2(0.0, r.y), gradient2d(dudx, dudy)).r;
  sum += w2 * tex.sample(imageSampler, uv + float2(-r.x, 0.0), gradient2d(dudx, dudy)).r;
  sum += w2 * tex.sample(imageSampler, uv + float2(r.x, 0.0), gradient2d(dudx, dudy)).r;

  sum += w1 * tex.sample(imageSampler, uv + float2(-r.x, -r.y), gradient2d(dudx, dudy)).r;
  sum += w1 * tex.sample(imageSampler, uv + float2(r.x, -r.y), gradient2d(dudx, dudy)).r;
  sum += w1 * tex.sample(imageSampler, uv + float2(-r.x, r.y), gradient2d(dudx, dudy)).r;
  sum += w1 * tex.sample(imageSampler, uv + float2(r.x, r.y), gradient2d(dudx, dudy)).r;

  return sum / norm;
}

float lst(float edge0, float edge1, float x) {
  return clamp((x - edge0) / (edge1 - edge0), 0.0, 1.0);
}

} // namespace liquidMetal

fragment half4 liquidMetalFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace liquidMetal;
  float u_time = seconds * 1.0 + 0.0;
  float2 gl_FragCoord = float2(in.position.x, u_resolution.y - in.position.y);
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_imageUV = objectUV(centered, u_resolution, 0.9) * float2(1.0, -1.0) + 0.5;

  const float firstFrameOffset = 2.8;
  float t = .3 * (u_time + firstFrameOffset);

  float2 uv = v_imageUV;
  float2 dudx = dfdx(v_imageUV);
  float2 dudy = dfdy(v_imageUV);
  float4 img = u_image.sample(imageSampler, uv, gradient2d(dudx, dudy));

  float cycleWidth = u_repetition;
  float edge = 0.;

  float2 rotatedUV = uv - float2(.5);
  float angle = (-u_angle + 70.) * PI / 180.;
  float cosA = cos(angle);
  float sinA = sin(angle);
  rotatedUV = float2(
  rotatedUV.x * cosA - rotatedUV.y * sinA,
  rotatedUV.x * sinA + rotatedUV.y * cosA
  ) + float2(.5);

  // u_contour is applied in 2 separate ranges:
  // - 0 to .4 sets the edge hardness, saturated above .4 (both branches below)
  // - .5 to 1 warps the stripes direction along the edges, inactive below .5 (see u_contour range 2)
  {
    float edgeRaw = img.r;
    edge = blurEdge3x3(u_image, uv, dudx, dudy, 6., edgeRaw);
    edge = pow(edge, 1.6);
    edge *= mix(0.0, 1.0, smoothstep(0.0, 0.4, u_contour));
  }

  float opacity = 0.;
  {
    opacity = img.g;
    float frame = getImgFrame(v_imageUV, 0.);
    opacity *= frame;
  }

  float diagBLtoTR = rotatedUV.x - rotatedUV.y;
  float diagTLtoBR = rotatedUV.x + rotatedUV.y;

  float3 color = float3(0.);
  float3 color1 = float3(.98, 0.98, 1.);
  float3 color2 = float3(.1, .1, .1 + .1 * smoothstep(.7, 1.3, diagTLtoBR));

  float2 grad_uv = uv - .5;

  float dist = length(grad_uv + float2(0., .2 * diagBLtoTR));
  grad_uv = rotate(grad_uv, (.25 - .2 * diagBLtoTR) * PI);
  float direction = grad_uv.x;

  float bump = pow(1.8 * dist, 1.2);
  bump = 1. - bump;
  bump *= pow(uv.y, .3);

  float thin_strip_1_ratio = .12 / cycleWidth * (1. - .4 * bump);
  float thin_strip_2_ratio = .07 / cycleWidth * (1. + .4 * bump);
  float wide_strip_ratio = (1. - thin_strip_1_ratio - thin_strip_2_ratio);

  float thin_strip_1_width = cycleWidth * thin_strip_1_ratio;
  float thin_strip_2_width = cycleWidth * thin_strip_2_ratio;

  float noise = snoise(uv - t);

  edge += (1. - edge) * u_distortion * noise;

  direction += diagBLtoTR;
  direction -= 2. * noise * diagBLtoTR * (smoothstep(0., 1., edge) * (1.0 - smoothstep(0., 1., edge)));
  // u_contour range 2
  direction *= mix(1., 1. - edge, smoothstep(.5, 1., u_contour));
  direction -= 1.7 * edge * smoothstep(.5, 1., u_contour);
  direction += .2 * pow(u_contour, 4.) * (1.0 - smoothstep(0., 1., edge));

  bump *= clamp(pow(uv.y, .1), .3, 1.);
  direction *= (.1 + (1.1 - edge) * bump);

  direction *= (.4 + .6 * (1.0 - smoothstep(.5, 1., edge)));
  direction += .18 * (smoothstep(.1, .2, uv.y) * (1.0 - smoothstep(.2, .4, uv.y)));
  direction += .03 * (smoothstep(.1, .2, 1. - uv.y) * (1.0 - smoothstep(.2, .4, 1. - uv.y)));

  direction *= (.5 + .5 * pow(uv.y, 2.));
  direction *= cycleWidth;
  direction -= t;

  float colorDispersion = (1. - bump);
  colorDispersion = clamp(colorDispersion, 0., 1.);
  float dispersionRed = colorDispersion;
  dispersionRed += .03 * bump * noise;
  dispersionRed += 5. * (smoothstep(-.1, .2, uv.y) * (1.0 - smoothstep(.1, .5, uv.y))) * (smoothstep(.4, .6, bump) * (1.0 - smoothstep(.4, 1., bump)));
  dispersionRed -= diagBLtoTR;

  float dispersionBlue = colorDispersion;
  dispersionBlue *= 1.3;
  dispersionBlue += (smoothstep(0., .4, uv.y) * (1.0 - smoothstep(.1, .8, uv.y))) * (smoothstep(.4, .6, bump) * (1.0 - smoothstep(.4, .8, bump)));
  dispersionBlue -= .2 * edge;

  dispersionRed *= (u_shiftRed / 20.);
  dispersionBlue *= (u_shiftBlue / 20.);

  float blur = 0.;
  float rExtraBlur = 0.;
  float gExtraBlur = 0.;
  {
    float softness = 0.05 * u_softness;
    blur = softness + .5 * smoothstep(1., 10., u_repetition) * smoothstep(.0, 1., edge);
    float smallCanvasT = 1.0 - smoothstep(100., 500., min(u_resolution.x, u_resolution.y));
    blur += smallCanvasT * smoothstep(.0, 1., edge);
    rExtraBlur = softness * (0.05 + .1 * (u_shiftRed / 20.) * bump);
    gExtraBlur = softness * 0.05 / max(0.001, abs(1. - diagBLtoTR));
  }

  float3 w = float3(thin_strip_1_width, thin_strip_2_width, wide_strip_ratio);
  w[1] -= .02 * smoothstep(.0, 1., edge + bump);
  float stripe_r = fract(direction + dispersionRed);
  float r = getColorChanges(color1.r, color2.r, stripe_r, w, blur + fwidth(stripe_r) + rExtraBlur, bump, u_colorTint.r);
  float stripe_g = fract(direction);
  float g = getColorChanges(color1.g, color2.g, stripe_g, w, blur + fwidth(stripe_g) + gExtraBlur, bump, u_colorTint.g);
  float stripe_b = fract(direction - dispersionBlue);
  float b = getColorChanges(color1.b, color2.b, stripe_b, w, blur + fwidth(stripe_b), bump, u_colorTint.b);

  color = float3(r, g, b);
  color *= opacity;

  float3 bgColor = u_colorBack.rgb * u_colorBack.a;
  color = color + bgColor * (1. - opacity);
  opacity = opacity + u_colorBack.a * (1. - opacity);

  color += 1. / 256. * (fract(sin(dot(.014 * gl_FragCoord.xy, float2(12.9898, 78.233))) * 43758.5453123) - .5);

  return half4(half3(color), half(opacity));
}

// gem-smoke.ts
namespace gemSmoke {
constant float4 u_colors[] = {
    float4(51, 51, 51, 255) / 255.0,
    float4(231, 230, 223, 255) / 255.0
};
constant float u_colorsCount = 2.0;
constant float4 u_colorBack = float4(240, 239, 234, 255) / 255.0;
constant float4 u_colorInner = float4(250, 250, 245, 255) / 255.0;
constant float u_innerDistortion = 0.8;
constant float u_outerDistortion = 0.6;
constant float u_outerGlow = 0.4;
constant float u_innerGlow = 1.0;
constant float u_offset = 0.0;
constant float u_angle = 0.0;
constant float u_size = 0.5;

// 9x9 Gaussian blur on R and G channels
float2 gaussBlur9x9RG(texture2d<float> tex, float2 uv, float radius) {
  float2 texel = 1.0 / float2(float2(tex.get_width(), tex.get_height()));
  float2 r = max(radius, 0.0) * texel;
  // Pascal's row 8: sum = 256, 2D norm = 65536
  const float k[9] = {1.0, 8.0, 28.0, 56.0, 70.0, 56.0, 28.0, 8.0, 1.0};
  float2 sum = float2(0.0);

  for (int j = -4; j <= 4; ++j) {
    float wy = k[j + 4];
    for (int i = -4; i <= 4; ++i) {
      float w = k[i + 4] * wy;
      float2 off = float2(float(i) * r.x, float(j) * r.y);
      sum += w * tex.sample(imageSampler, uv + off).rg;
    }
  }

  return sum / 65536.0;
}

float sst(float a, float b, float x) {
  return smoothstep(a, b, x);
}

} // namespace gemSmoke

fragment half4 gemSmokeFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &u_resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace gemSmoke;
  float u_time = seconds * 1.0 + 1.0;
  float2 centered = (in.uv - 0.5) * float2(1.0, -1.0);
  float2 v_objectUV = objectUV(centered, u_resolution, 0.9);
  float2 v_imageUV = objectUV(centered, u_resolution, 0.9) * float2(1.0, -1.0) + 0.5;

  float time = u_time;

  float roundness = 0.;
  float imgAlpha = 0.;

  {
    // Image sampling (UV scaled inward to account for padding)
    float2 imageUV = v_imageUV;
    imageUV -= .5;
    imageUV *= .95;
    imageUV += .5;

    // Blurred image: x = roundness, y = alpha
    float2 blurred = gaussBlur9x9RG(u_image, imageUV, 10.);
    roundness = 1. - blurred.x;
    float2 texelA = 1.0 / float2(float2(u_image.get_width(), u_image.get_height()));
    const float k3[3] = {1.0, 2.0, 1.0};
    for (int j = -1; j <= 1; ++j) {
      for (int i = -1; i <= 1; ++i) {
        imgAlpha += k3[i + 1] * k3[j + 1] * u_image.sample(imageSampler, imageUV + float2(float(i) * texelA.x, float(j) * texelA.y)).g;
      }
    }
    imgAlpha /= 16.0;
  }

// Smoke UV setup
  float2 smokeUV = v_objectUV;
  smokeUV = rotate(smokeUV, u_angle * PI / 180.);
  smokeUV *= u_size <= 1. ? mix(4., 1., u_size) : 1. / u_size;

  // Two swirl paths: inner (shape-masked) and outer (free), each with independent distortion
  float2 innerUV = smokeUV;
  float2 outerUV = smokeUV;

  // Vertical displacement — applied independently to inner and outer
  innerUV.y += u_innerDistortion * (1. - sst(0., 1., length(.4 * innerUV)));
  innerUV.y -= .4 * u_innerDistortion;
  innerUV.y += .7 * u_offset * roundness;

  outerUV.y += u_outerDistortion * (1. - sst(0., 1., length(.4 * outerUV)));
  outerUV.y -= .4 * u_outerDistortion;

  float innerSwirl = u_innerDistortion * roundness;
  float outerSwirl = u_outerDistortion;

  for (int i = 1; i < 5; i++) {
    float fi = float(i);

    float stretchIn = max(length(dfdx(innerUV)), length(dfdy(innerUV)));
    float dampenIn = 1. / (1. + stretchIn * 8.);
    float sIn = innerSwirl * dampenIn;
    innerUV.x += sIn / fi * cos(time + fi * 2.9 * innerUV.y);
    innerUV.y += sIn / fi * cos(time + fi * 1.5 * innerUV.x);

    float stretchOut = max(length(dfdx(outerUV)), length(dfdy(outerUV)));
    float dampenOut = 1. / (1. + stretchOut * 8.);
    float sOut = outerSwirl * dampenOut;
    outerUV.x += sOut / fi * cos(time + fi * 2.9 * outerUV.y);
    outerUV.y += sOut / fi * cos(time + fi * 1.5 * outerUV.x);
  }

  // Smoke shapes from swirl fields
  float innerShape = exp(-1.5 * dot(innerUV, innerUV));
  float outerShape = exp(-1.5 * dot(outerUV, outerUV));

  // Visibility masks
  float outerMask = pow(u_outerGlow, 2.) * (1. - imgAlpha);
  float innerMask = (.01 + .99 * u_innerGlow) * imgAlpha;

  innerShape *= innerMask;
  outerShape *= outerMask;

  // Color gradient
  float mixer = (innerShape + outerShape) * u_colorsCount;
  float4 gradient = u_colors[0];
  gradient.rgb *= gradient.a;

  float smokeMask = 0.;
  for (int i = 1; i < 7; i++) {
    if (i > int(u_colorsCount)) break;

    float m = sst(0., 1., clamp(mixer - float(i - 1), 0., 1.));
    if (i == 1) smokeMask = m;

    float4 c = u_colors[i - 1];
    c.rgb *= c.a;
    gradient = mix(gradient, c, m);
  }

  // Compositing (premultiplied alpha, front-to-back)
  float3 color = gradient.rgb * smokeMask;
  float opacity = gradient.a * smokeMask;

  float innerOpacity = u_colorInner.a * imgAlpha;
  float3 innerColor = u_colorInner.rgb * innerOpacity;
  color += innerColor * (1.0 - opacity);
  opacity += innerOpacity * (1.0 - opacity);

  float3 backColor = u_colorBack.rgb * u_colorBack.a;
  color += backColor * (1.0 - opacity);
  opacity += u_colorBack.a * (1.0 - opacity);

  return half4(half3(color), half(opacity));
}

// ============================================================================
// Flagship Organic Metal Shaders (Domain Warping, Curl Noise, Bokeh, Caustics)
// ============================================================================

namespace organicKit {

static float2 hash22(float2 p) {
  float3 p3 = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.xx + p3.yz) * p3.zy);
}

static float fbm2(float2 p) {
  float value = 0.0;
  float amp = 0.62;
  const float2x2 rot = float2x2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 2; i++) {
    value += amp * snoise(p);
    p = rot * p * 1.92 + float2(13.7, 29.3);
    amp *= 0.38;
  }
  return value;
}

static float fbm4(float2 p) {
  float value = 0.0;
  float amp = 0.5;
  const float2x2 rot = float2x2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 4; i++) {
    value += amp * snoise(p);
    p = rot * p * 2.03 + float2(17.1, 31.7);
    amp *= 0.5;
  }
  return value;
}

static float ridgedFbm(float2 p) {
  float value = 0.0;
  float amp = 0.52;
  const float2x2 rot = float2x2(0.80, -0.60, 0.60, 0.80);
  for (int i = 0; i < 4; i++) {
    float n = 1.0 - abs(snoise(p));
    value += amp * n * n;
    p = rot * p * 2.07 + float2(11.3, 23.9);
    amp *= 0.5;
  }
  return value;
}

static float2 curlField(float2 p) {
  const float eps = 0.08;
  float n1 = snoise(p + float2(0.0, eps));
  float n2 = snoise(p - float2(0.0, eps));
  float n3 = snoise(p + float2(eps, 0.0));
  float n4 = snoise(p - float2(eps, 0.0));
  return float2((n1 - n2) / (2.0 * eps), -(n3 - n4) / (2.0 * eps));
}

static float smin(float a, float b, float k) {
  float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
  return mix(b, a, h) - k * h * (1.0 - h);
}

static float2 aspectUV(float2 uv, float2 res) {
  float2 p = uv - 0.5;
  return p * (res / max(min(res.x, res.y), 1.0));
}

static float evalSolarCaustic(float2 uv, float timeVal) {
  float2 i = uv;
  float c = 0.0;
  float inten = 0.055;
  for (int n = 0; n < 4; n++) {
    float fn = float(n + 1);
    float tn = timeVal * (1.0 - 2.6 / (fn + 1.2));
    i = uv + float2(
        cos(tn - i.x) + sin(tn + i.y),
        sin(tn - i.y) + cos(tn + i.x)
    );
    float2 d = float2(sin(i.x + tn) / inten, cos(i.y + tn) / inten);
    c += 1.0 / max(length(d), 0.18);
  }
  c /= 4.0;
  c = 1.16 - pow(clamp(c, 0.0, 1.5), 1.35);
  return pow(clamp(abs(c), 0.0, 1.0), 6.5);
}

} // namespace organicKit

// 1. Aurora Silk — Broad, low-spatial-frequency silk curtains (Soft Fascination / 1/f calm)
fragment half4 auroraSilkFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  // Wide spatial scale + gentle 2-octave warp prevents marble folding & visual discomfort.
  float2 p = aspectUV(in.uv, resolution) * 0.62;
  float t = seconds * 0.28;

  float2 q = float2(
      fbm2(p + float2(t * 0.85, -t * 0.55)),
      fbm2(p + float2(4.1, 1.7) + float2(-t * 0.65, t * 0.72))
  );
  float2 r = float2(
      fbm2(p * 1.1 + 0.68 * q + float2(2.3, 6.8) + float2(t * 0.70, t * 0.45)),
      fbm2(p * 1.1 + 0.68 * q + float2(7.1, 3.4) + float2(-t * 0.55, -t * 0.62))
  );
  float f = clamp(0.5 + 0.5 * fbm2(p * 0.95 + 0.55 * r), 0.0, 1.0);

  float3 deep = float3(0.035, 0.068, 0.112);
  float3 teal = float3(0.078, 0.295, 0.355);
  float3 emerald = float3(0.145, 0.465, 0.435);
  float3 slateBlue = float3(0.135, 0.225, 0.355);
  float3 highlight = float3(0.52, 0.74, 0.76);

  float3 col = mix(deep, teal, smoothstep(0.15, 0.80, f));
  col = mix(col, slateBlue, smoothstep(0.10, 0.90, length(q)) * 0.35);
  col = mix(col, emerald, smoothstep(0.25, 0.85, r.x * 0.5 + 0.5) * smoothstep(0.20, 0.88, f) * 0.55);
  float veil = smoothstep(0.58, 0.96, f * (0.62 + 0.42 * (r.y * 0.5 + 0.5)));
  col = mix(col, highlight, veil * 0.28);

  // Subtle vignette so the Liquid Glass timer pill sits over calm, low-clutter depth
  col *= 1.0 - 0.32 * dot(p, p);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.020;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 2. Curl Ink — Broad, tranquil sumi wash clouds on warm rice paper
fragment half4 curlInkFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution) * 0.72;
  float t = seconds * 0.26;

  // Gentle curl advection for wide watercolor clouds without busy veins
  float2 v1 = curlField(p * 0.95 + float2(t * 0.75, -t * 0.52));
  float2 p1 = p + 0.22 * v1;
  float2 v2 = curlField(p1 * 1.25 + float2(-t * 0.58, t * 0.68) + float2(4.2, 1.9));
  float2 p2 = p1 + 0.14 * v2;

  float inkA = clamp(0.5 + 0.5 * fbm2(p2 * 1.1 + float2(0.0, -t * 0.42)), 0.0, 1.0);
  float inkB = clamp(0.5 + 0.5 * fbm2(p1 * 1.35 - float2(t * 0.36, t * 0.48)), 0.0, 1.0);

  float3 paper = float3(0.955, 0.945, 0.922);
  float3 warmMist = float3(0.865, 0.848, 0.812);
  float3 slateWash = float3(0.54, 0.58, 0.60);
  float3 softInk = float3(0.38, 0.42, 0.46);
  float3 goldMist = float3(0.84, 0.76, 0.62);

  float3 col = mix(paper, warmMist, smoothstep(0.22, 0.78, inkA));
  float wash = smoothstep(0.45, 0.88, inkA * 0.65 + inkB * 0.35);
  col = mix(col, slateWash, wash * 0.52);
  col = mix(col, softInk, smoothstep(0.70, 0.96, inkA * inkB * 1.25) * 0.35);
  col = mix(col, goldMist, smoothstep(0.48, 0.78, inkB) * (1.0 - wash) * 0.32);

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.024;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 3. Bokeh Drift — 3-layer parallax out-of-focus luminous bokeh orbs (flagship dot theme)
fragment half4 bokehDriftFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 0.26;

  // Calm twilight-to-charcoal canvas with low-blue-light evening warmth
  float3 col = mix(float3(0.042, 0.050, 0.068), float3(0.078, 0.068, 0.060), smoothstep(-0.6, 0.6, p.y));
  float ambient = 0.5 + 0.5 * fbm4(p * 1.4 + float2(t * 0.18, -t * 0.12));
  col += float3(0.045, 0.042, 0.036) * ambient;

  const float3 palette[4] = {
    float3(0.92, 0.72, 0.44), // warm candlelight amber
    float3(0.78, 0.84, 0.76), // soft sage mist
    float3(0.62, 0.76, 0.84), // muted twilight blue
    float3(0.94, 0.87, 0.72)  // warm champagne
  };

  // Three parallax depth layers: sparse, deeply blurred, low-contrast evening bokeh
  for (int layer = 0; layer < 3; layer++) {
    float fl = float(layer);
    float scale = mix(4.2, 1.85, fl / 2.0);
    float speed = mix(0.22, 0.50, fl / 2.0);
    float blur = mix(0.22, 0.36, fl / 2.0);
    float2 drift = float2(t * speed * 0.22, -t * speed * 0.32)
                 + 0.30 * organicDrift2D(t * 0.42 + fl * 3.7, 2.3 + fl * 5.1);

    float2 gp = p * scale + drift;
    float2 cell = floor(gp);
    float2 local = fract(gp) - 0.5;

    for (int dy = -1; dy <= 1; dy++) {
      for (int dx = -1; dx <= 1; dx++) {
        float2 nb = float2(float(dx), float(dy));
        float2 id = cell + nb;
        float2 rnd = hash22(id + fl * 37.1);
        float seed = rnd.x * 23.1 + rnd.y * 41.7 + fl * 7.3;

        // Generous negative space keeps visual clutter low
        if (fract(seed * 0.713) < 0.44) continue;

        float2 offset = (rnd - 0.5) * 0.58 + 0.20 * organicDrift2D(t * (0.45 + 0.25 * rnd.y) + seed, seed);
        float2 diff = nb + offset - local;
        float d = length(diff);

        float breath = 0.5 + 0.5 * organicWave(t * (0.55 + 0.35 * rnd.x) + seed, seed * 0.41);
        float rad = mix(0.20, 0.42, rnd.x) * mix(0.84, 1.14, breath);

        float disc = smoothstep(rad + blur, rad - blur * 0.6, d);
        float glow = exp(-d * d / max(rad * rad * 3.4, 0.06)) * 0.22;

        int cIdx = int(floor(fract(seed * 0.37) * 4.0)) & 3;
        float3 orbCol = palette[cIdx];
        float alpha = (disc * 0.36 + glow) * mix(0.42, 0.78, breath) * mix(0.60, 0.92, fl / 2.0);
        col += orbCol * alpha * 0.46;
      }
    }
  }

  col = 1.0 - exp(-col * 1.35);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.022;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 4. Solar Caustics — Broad, gentle underwater light reflections (low spatial frequency)
fragment half4 solarCausticsFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution) * 1.25;
  float t = seconds * 0.22;

  float2 warp = 0.22 * curlField(p * 0.48 + float2(t * 0.12, -t * 0.08));
  float2 q = p + warp;

  float2 disp = float2(0.012, -0.008);
  float cR = pow(evalSolarCaustic(q + disp, t), 0.58);
  float cG = pow(evalSolarCaustic(q, t), 0.58);
  float cB = pow(evalSolarCaustic(q - disp, t), 0.58);

  float depthGrad = smoothstep(-0.7, 0.7, in.uv.y - 0.5);
  float3 deepSea = float3(0.025, 0.115, 0.175);
  float3 midSea = float3(0.048, 0.245, 0.325);
  float3 shallow = float3(0.095, 0.385, 0.445);
  float3 col = mix(shallow, midSea, smoothstep(0.0, 0.55, depthGrad));
  col = mix(col, deepSea, smoothstep(0.45, 1.0, depthGrad));

  // Keep center slightly calmer for crisp Liquid Glass readability
  float centerCalm = 1.0 - 0.35 * exp(-pow((in.uv.y - 0.52) * 3.5, 2.0));
  float3 causticCol = float3(cR * 0.90, cG * 0.98, cB * 1.02) * float3(0.55, 0.82, 0.86);
  col += causticCol * mix(0.46, 0.22, depthGrad) * centerCalm;

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.02;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 5. Molten Glass — Smooth-min organic metaballs with subsurface glow & specular rim
fragment half4 moltenGlassFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution) * 1.25;
  float t = seconds * 0.42;

  float d = 1e5;
  float3 weightedCol = float3(0.0);
  float totalW = 0.0;

  const float3 blobCols[6] = {
    float3(0.78, 0.58, 0.36), // muted warm amber
    float3(0.42, 0.62, 0.56), // calm jade sage
    float3(0.32, 0.50, 0.58), // deep slate teal
    float3(0.72, 0.64, 0.48), // warm sandstone
    float3(0.48, 0.66, 0.60), // misty eucalyptus
    float3(0.84, 0.68, 0.46)  // soft honey glass
  };

  for (int i = 0; i < 6; i++) {
    float fi = float(i);
    float2 center = organicDrift2D(t * (0.34 + 0.07 * fi), 1.9 + fi * 4.7) * float2(0.44, 0.56);
    float rad = mix(0.20, 0.30, fract(fi * 0.37)) * (1.0 + 0.10 * organicWave(t * 0.5 + fi, fi * 2.3));
    float bi = length(p - center) - rad;
    d = (i == 0) ? bi : smin(d, bi, 0.36);

    float w = exp(-max(bi, -0.3) * 5.2);
    weightedCol += blobCols[i] * w;
    totalW += w;
  }

  float3 blobTint = weightedCol / max(totalW, 1e-4);

  // Soft diffused glass rim without harsh specular edges
  float2 grad = float2(dfdx(d), dfdy(d));
  float3 n = normalize(float3(grad * 24.0, 1.0));
  float3 lightDir = normalize(float3(-0.45, -0.65, 0.62));
  float diff = clamp(dot(n, lightDir), 0.0, 1.0);
  float fresnel = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.5);

  float3 bg = mix(float3(0.042, 0.048, 0.052), float3(0.072, 0.068, 0.060), smoothstep(-0.7, 0.7, p.y));
  float outerHalo = exp(-max(d, 0.0) * 3.8) * 0.42;
  float3 col = bg + blobTint * outerHalo;

  float inside = 1.0 - smoothstep(-0.055, 0.055, d);
  float coreDepth = smoothstep(0.0, -0.26, d);
  float3 glassBody = mix(blobTint * 0.56, blobTint * 0.92 + float3(0.08, 0.06, 0.03), coreDepth * 0.7 + diff * 0.25);
  glassBody += float3(0.95, 0.90, 0.84) * fresnel * 0.22;
  col = mix(col, glassBody, inside);

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.022;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 6. Velvet Contour — Broad, serene topographic ridges with subtle champagne hairlines
fragment half4 velvetContourFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution) * 0.78;
  float t = seconds * 0.065;

  float2 warp = float2(
      fbm2(p * 0.85 + float2(t * 0.55, -t * 0.35)),
      fbm2(p * 0.85 + float2(4.1, 7.3) + float2(-t * 0.35, t * 0.45))
  );
  float h = fbm2(p + 0.42 * warp + float2(t * 0.18, t * 0.12));

  float levels = 6.0;
  float scaled = h * levels;
  float fw = max(fwidth(scaled), 0.014);
  float lineDist = abs(fract(scaled + 0.5) - 0.5);
  float line = 1.0 - smoothstep(0.018, 0.018 + fw * 1.8, lineDist);

  float majorScaled = h * (levels / 2.0);
  float majorFw = max(fwidth(majorScaled), 0.012);
  float majorLine = 1.0 - smoothstep(0.016, 0.016 + majorFw * 1.8, abs(fract(majorScaled + 0.5) - 0.5));

  float elev = clamp(0.5 + 0.52 * h, 0.0, 1.0);
  float3 groundLow = float3(0.068, 0.062, 0.058);
  float3 groundHigh = float3(0.145, 0.124, 0.110);
  float3 goldLine = float3(0.84, 0.73, 0.56);
  float3 terraLine = float3(0.72, 0.48, 0.38);

  float3 col = mix(groundLow, groundHigh, elev);
  float3 lineCol = mix(terraLine, goldLine, smoothstep(0.25, 0.82, elev));
  col = mix(col, lineCol, line * 0.24);
  col = mix(col, goldLine, majorLine * 0.44);

  col *= 1.0 - 0.24 * dot(p * 0.8, p * 0.8);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.024;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 7. Prism Mist — Ultra-silky light-mode morning glass mist (low spatial frequency)
fragment half4 prismMistFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution) * 0.68;
  float t = seconds * 0.26;

  float2 q = float2(
      fbm2(p * 0.95 + float2(t * 0.72, -t * 0.48)),
      fbm2(p * 0.95 + float2(3.7, 6.1) + float2(-t * 0.55, t * 0.62))
  );
  float n = fbm2(p * 1.05 + 0.65 * q);
  float phase = n * 1.9 + length(q) * 1.05 + t * 0.55;

  float3 irid = 0.5 + 0.5 * cos(phase + float3(0.0, 2.05, 4.15));
  float3 pearl = float3(0.962, 0.962, 0.968);
  float3 sky = float3(0.84, 0.90, 0.96);
  float3 mint = float3(0.84, 0.93, 0.90);
  float3 warmSand = float3(0.96, 0.92, 0.86);

  float3 col = mix(pearl, sky, smoothstep(-0.35, 0.65, q.x) * 0.85);
  col = mix(col, mint, smoothstep(0.10, 0.88, irid.y) * 0.45);
  col = mix(col, warmSand, smoothstep(0.25, 0.92, irid.x) * 0.42);

  float sheen = smoothstep(0.55, 0.95, 0.5 + 0.5 * n);
  col = mix(col, float3(0.99, 0.99, 0.99), sheen * 0.30);

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.020;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 8. Nebula Drift — Deep, smooth midnight cosmic clouds & gentle sparse starlight
fragment half4 nebulaDriftFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution) * 0.68;
  float t = seconds * 0.22;

  float2 q = float2(
      fbm2(p * 0.95 + float2(t * 0.68, -t * 0.42)),
      fbm2(p * 0.95 + float2(6.4, 2.1) + float2(-t * 0.54, t * 0.60))
  );
  float cloudA = clamp(0.5 + 0.5 * fbm2(p * 1.05 + 0.68 * q + float2(t * 0.38, 0.0)), 0.0, 1.0);
  float cloudB = clamp(0.5 + 0.5 * fbm2(p * 1.45 - 0.52 * q + float2(0.0, -t * 0.42)), 0.0, 1.0);

  float3 voidCol = float3(0.024, 0.036, 0.058);
  float3 indigo = float3(0.085, 0.155, 0.255);
  float3 sageMist = float3(0.18, 0.34, 0.38);
  float3 cyanGas = float3(0.26, 0.46, 0.56);
  float3 goldCore = float3(0.76, 0.70, 0.58);

  float3 col = mix(voidCol, indigo, smoothstep(0.18, 0.80, cloudA));
  col = mix(col, sageMist, smoothstep(0.38, 0.88, cloudA * cloudB * 1.35) * 0.62);
  col = mix(col, cyanGas, smoothstep(0.45, 0.92, cloudB * (0.6 + 0.4 * q.x)) * 0.36);
  col += goldCore * pow(clamp(cloudA * cloudB, 0.0, 1.0), 3.6) * 0.34;

  // Delicate, sparse twinkling micro-starfield
  float2 starUV = p * 22.0 + float2(t * 0.42, -t * 0.25);
  float2 sCell = floor(starUV);
  float2 sLocal = fract(starUV) - 0.5;
  float2 sRnd = hash22(sCell);
  if (sRnd.x > 0.84) {
    float2 sPos = (sRnd - 0.5) * 0.7;
    float sd = length(sLocal - sPos);
    float twinkle = 0.55 + 0.45 * organicWave(seconds * (0.55 + 0.45 * sRnd.y) + sRnd.x * 30.0, sRnd.y * 17.0);
    float star = exp(-sd * sd * 110.0) * twinkle;
    col += mix(float3(0.80, 0.88, 0.96), float3(0.96, 0.88, 0.76), sRnd.y) * star * 0.65;
  }

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.02;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// ============================================================================
// Composition-Driven Editorial Focus Shaders (Architectural, Optical, Zen)
// ============================================================================

// 9. Window Light — Warm gallery plaster wall with afternoon window frame & swaying tree shadows
fragment half4 windowLightFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 uv = in.uv;
  float2 p = aspectUV(uv, resolution);
  float t = seconds * 0.22;

  // Base warm gallery plaster wall with gentle top-to-bottom light falloff
  float3 shadowWall = float3(0.755, 0.728, 0.688);
  float3 midWall = float3(0.845, 0.818, 0.775);
  float3 litWall = float3(0.962, 0.938, 0.892);
  float3 col = mix(midWall, shadowWall, smoothstep(-0.35, 0.65, p.y - p.x * 0.35));

  // Perspective-skewed architectural window projection cast diagonally onto the wall
  float2 w = p;
  w.x += w.y * 0.36; // diagonal afternoon sun angle
  w += 0.025 * organicDelta2D(seconds * 0.72, 2.7); // gentle breathing of sunlight

  // Softly defocused window aperture (tall minimalist architectural frame)
  float2 winSize = float2(0.36, 0.52);
  float2 winCenter = float2(-0.02, -0.02);
  float2 dBox = abs(w - winCenter) - winSize;
  float aperture = 1.0 - smoothstep(-0.045, 0.055, max(dBox.x, dBox.y));

  // Architectural mullions (one vertical bar, two horizontal transoms), softly blurred like real sunlight
  float vBar = smoothstep(0.014, 0.048, abs(w.x - winCenter.x));
  float hBar1 = smoothstep(0.014, 0.048, abs(w.y - (winCenter.y - 0.14)));
  float hBar2 = smoothstep(0.014, 0.048, abs(w.y - (winCenter.y + 0.16)));
  float windowMask = aperture * vBar * hBar1 * hBar2;

  // Soft out-of-focus tree canopy shadows visibly swaying in an afternoon breeze
  float2 breeze = float2(0.52 * organicWave(seconds * 1.05, 1.3) + 0.18 * sin(seconds * 0.43),
                         0.36 * organicWave(seconds * 0.88, 5.9));
  float2 leafUV = (w - winCenter) * float2(2.4, 1.9) + breeze;
  float canopyA = snoise(leafUV + 0.35 * snoise(leafUV * 0.85 + float2(seconds * 0.22, -seconds * 0.16)));
  float canopyB = snoise(leafUV * 1.65 - breeze * 0.65 + float2(3.7, 8.2));
  // Keep canopy shadows graceful across the lit window panes
  float canopyZone = smoothstep(0.55, -0.45, p.y) * 0.75 + 0.25;
  float leaves = smoothstep(-0.08, 0.48, canopyA * 0.65 + canopyB * 0.35) * canopyZone;

  float sunBeam = windowMask * (1.0 - 0.68 * leaves);

  // Subtle warm atmospheric bounce around the lit panes
  float bounce = (1.0 - smoothstep(-0.02, 0.26, max(dBox.x, dBox.y))) * 0.28;
  col = mix(col, litWall, clamp(sunBeam * 0.88 + bounce, 0.0, 1.0));

  // Fine mineral plaster micro-texture
  float plaster = snoise(p * 34.0) * 0.012 + (filmGrain(floor(uv * resolution)) - 0.5) * 0.024;
  col += plaster;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 10. Solar Horizon — Minimalist atmospheric horizon & tranquil twilight lake reflection
fragment half4 solarHorizonFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 uv = in.uv;
  float2 p = aspectUV(uv, resolution);
  float t = seconds * 0.16;

  float horizonY = 0.615 + 0.010 * organicDelta(seconds * 0.72, 3.1);
  float dy = uv.y - horizonY;

  // Gently drifting sun position & breathing glow along the horizon
  float sunX = 0.12 * organicDelta(seconds * 0.68, 1.7);
  float sunBreath = 0.88 + 0.16 * organicWave(seconds * 0.92, 6.4);

  // Sky Rayleigh-style twilight gradient
  float skyH = clamp((horizonY - uv.y) / max(horizonY, 0.01), 0.0, 1.0);
  float3 zenith = float3(0.032, 0.062, 0.118);
  float3 midSky = float3(0.095, 0.185, 0.285);
  float3 duskBand = float3(0.42, 0.34, 0.32);
  float3 warmGlow = float3(0.86, 0.58, 0.38);

  float3 sky = mix(duskBand, midSky, smoothstep(0.0, 0.42, skyH));
  sky = mix(sky, zenith, smoothstep(0.28, 1.0, skyH));

  // Soft solar halo hugging the horizon
  float2 sunVec = float2((p.x - sunX) * 0.85, (uv.y - horizonY) * 2.2);
  float halo = exp(-dot(sunVec, sunVec) * 4.8) * sunBreath;
  float horizonLine = exp(-abs(dy) * 32.0) * (0.45 + 0.55 * exp(-pow((p.x - sunX) * 1.6, 2.0)));
  sky += warmGlow * (halo * 0.56 + horizonLine * 0.30);

  // Subtle high-altitude cirrus veil drifting visibly across the dusk sky
  float cirrus = smoothstep(0.2, 0.85, 0.5 + 0.5 * fbm2(float2(p.x * 1.2 + seconds * 0.085, skyH * 4.2)))
               * smoothstep(0.08, 0.45, skyH) * (1.0 - smoothstep(0.55, 0.95, skyH));
  sky = mix(sky, float3(0.62, 0.50, 0.48), cirrus * 0.20);

  // Water reflection below horizon with living horizontal shimmer ripples
  float waterDepth = clamp(dy / max(1.0 - horizonY, 0.01), 0.0, 1.0);
  float persp = 1.0 / (waterDepth + 0.08);
  float ripple = snoise(float2(p.x * 3.8 + seconds * 0.28, persp * 1.15 - seconds * 0.85)) * 0.55
               + snoise(float2(p.x * 7.2 - seconds * 0.22, persp * 2.1 + seconds * 0.58)) * 0.45;
  float reflectDist = abs(p.x - sunX + ripple * 0.085 * (0.3 + waterDepth));
  float shimmer = exp(-reflectDist * reflectDist * mix(16.0, 4.8, waterDepth))
                * exp(-waterDepth * 2.0) * (0.62 + 0.38 * ripple) * sunBreath;

  float3 deepWater = float3(0.025, 0.052, 0.082);
  float3 nearHorizonWater = float3(0.085, 0.135, 0.175);
  float3 water = mix(nearHorizonWater, deepWater, smoothstep(0.0, 0.78, waterDepth));
  water += warmGlow * shimmer * 0.62;
  water += float3(0.32, 0.44, 0.52) * exp(-waterDepth * 6.0) * (0.14 + 0.08 * ripple);

  // Softly blend right at the horizon seam
  float blend = smoothstep(-0.008, 0.010, dy);
  float3 col = mix(sky, water, blend);
  // Crisp yet gentle atmospheric horizon gleam
  col += float3(0.95, 0.78, 0.60) * exp(-dy * dy * 14000.0) * 0.22 * sunBreath;

  col += (filmGrain(floor(uv * resolution)) - 0.5) * 0.020;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 11. Silk Ribbon — 3 sweeping 3D-shaded satin ribbons arching across deep midnight space
fragment half4 silkRibbonFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 0.18;

  // Deep calm slate-navy studio backdrop
  float3 col = mix(float3(0.032, 0.052, 0.078), float3(0.058, 0.095, 0.128), smoothstep(-0.6, 0.6, -p.y + p.x * 0.3));

  // Three gracefully arching silk ribbons with distinct depth, tilt, and satin shading
  const float3 ribbonBase[3] = {
    float3(0.11, 0.25, 0.32), // deep glacial slate
    float3(0.14, 0.36, 0.37), // serene teal silk
    float3(0.24, 0.44, 0.45)  // pale sage-mist silk
  };
  const float3 ribbonSpec[3] = {
    float3(0.45, 0.66, 0.74),
    float3(0.56, 0.78, 0.76),
    float3(0.76, 0.88, 0.86)
  };

  for (int i = 0; i < 3; i++) {
    float fi = float(i);
    float angle = -0.32 + fi * 0.26 + 0.11 * organicWave(seconds * 0.65 + fi * 2.1, 1.4 + fi * 3.7);
    float2 q = rotate(p, angle);

    float swayA = 0.14 * organicWave(seconds * (0.78 + 0.14 * fi) + q.x * 1.85, 2.1 + fi * 4.3);
    float swayB = 0.065 * sin(q.x * 2.6 - seconds * (0.58 + 0.12 * fi) + fi * 2.0);
    float centerY = (fi - 1.0) * 0.20 + swayA + swayB;

    float width = 0.19 + 0.055 * cos(q.x * 1.9 + seconds * 0.55 + fi * 1.7);
    float dist = (q.y - centerY) / width;

    // Soft cast shadow beneath the ribbon fold for real 3D layering
    float shadow = exp(-pow(max(dist + 0.65, 0.0), 2.0) * 2.2) * smoothstep(-1.4, -0.3, dist) * 0.34;
    col *= (1.0 - shadow);

    // Smooth ribbon mask & cylindrical 3D silk normal shading
    float mask = smoothstep(1.18, 0.62, abs(dist));
    float zNorm = sqrt(max(1.0 - clamp(dist * dist * 0.72, 0.0, 1.0), 0.0));
    float sheen = pow(clamp(0.55 * zNorm + 0.45 * (1.0 - abs(dist + 0.22)), 0.0, 1.0), 2.4);
    float rim = exp(-pow((dist - 0.52) * 3.8, 2.0)) * 0.45;

    float3 silkCol = mix(ribbonBase[i] * 0.68, ribbonBase[i] * 1.18, zNorm);
    silkCol = mix(silkCol, ribbonSpec[i], sheen * 0.42 + rim * 0.38);

    float alpha = mask * mix(0.62, 0.82, fi / 2.0);
    col = mix(col, silkCol, alpha);
  }

  col *= 1.0 - 0.22 * dot(p, p);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.020;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 12. Zen Ripple — Still dark ink pond with organically timed, slowly expanding water rings
fragment half4 zenRippleFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 1.05;

  // Tranquil deep ink-teal pond surface
  float3 pondDeep = float3(0.032, 0.068, 0.082);
  float3 pondLit = float3(0.068, 0.135, 0.152);
  float3 col = mix(pondDeep, pondLit, smoothstep(-0.6, 0.55, -p.y * 0.7 - p.x * 0.3));

  float height = 0.0;
  float2 grad = float2(0.0);

  // 5 staggered raindrop cycles at pseudo-random locations that respawn after fading
  for (int i = 0; i < 5; i++) {
    float fi = float(i);
    float period = 4.2 + fi * 0.87; // incommensurate periods -> never repeats in sync
    float shifted = t + fi * 1.73;
    float cycle = floor(shifted / period);
    float age = fract(shifted / period); // 0..1

    float2 rnd = hash22(float2(cycle * 13.7 + fi * 29.1, fi * 7.3 + cycle * 5.9));
    // Place drops across the pond with pleasing composition
    float2 center = (rnd - 0.5) * float2(0.68, 1.08);

    float2 diff = p - center;
    float r = length(diff);
    float2 dir = diff / max(r, 1e-4);

    // Expanding wavefront with gentle damping & soft fade-in / fade-out
    float waveFront = age * 0.85;
    float envelope = exp(-pow((r - waveFront) * 8.0, 2.0))
                   * smoothstep(0.0, 0.08, age)
                   * pow(1.0 - age, 1.25);
    float phase = (r - waveFront) * 30.0;
    float w = sin(phase) * envelope;
    float dw = cos(phase) * 30.0 * envelope;

    height += w;
    grad += dir * dw * 0.032;
  }

  // Soft overhead studio skylight reflecting off the subtle water normal
  float3 n = normalize(float3(grad.x, grad.y, 1.0));
  float3 lightDir = normalize(float3(-0.28, -0.52, 0.81));
  float diffLight = clamp(dot(n, lightDir), 0.0, 1.0);
  float spec = pow(clamp(dot(n, normalize(lightDir + float3(0.0, 0.0, 1.0))), 0.0, 1.0), 20.0);

  col = mix(col * 0.84, col * 1.32, diffLight);
  col += float3(0.64, 0.84, 0.86) * spec * 0.72;
  col += float3(0.30, 0.56, 0.58) * clamp(height, 0.0, 1.0) * 0.34;

  col *= 1.0 - 0.25 * dot(p, p);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.020;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 13. Breathe Halo — 0.1 Hz (4s inhale / 6s exhale) optical halo anchored around the timer
fragment half4 breatheHaloFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);

  // Scientifically validated 0.12 Hz calm breathing rhythm: 3.2s smooth inhale, 4.8s gentle exhale
  float cycle = fract(seconds / 8.0);
  float breath = cycle < 0.4
      ? smoothstep(0.0, 1.0, cycle / 0.4)
      : 1.0 - smoothstep(0.0, 1.0, (cycle - 0.4) / 0.6);
  // Ease-in-out cubic for silky lung-like motion
  breath = breath * breath * (3.0 - 2.0 * breath);

  float3 col = mix(float3(0.026, 0.044, 0.068), float3(0.048, 0.082, 0.108), smoothstep(0.75, 0.0, length(p)));

  // 5 layered eccentric optical rings gently blooming outward on inhale
  const float3 ringCols[5] = {
    float3(0.22, 0.52, 0.58),
    float3(0.32, 0.62, 0.64),
    float3(0.45, 0.68, 0.76),
    float3(0.30, 0.56, 0.66),
    float3(0.68, 0.82, 0.82)
  };

  for (int i = 0; i < 5; i++) {
    float fi = float(i);
    float ang = fi * (TWO_PI / 5.0) + seconds * 0.14 + 0.25 * organicWave(seconds * 0.65, fi * 2.7);
    float ecc = mix(0.02, 0.125, breath);
    float2 offset = float2(cos(ang), sin(ang)) * ecc;
    float d = length(p - offset);

    float targetR = mix(0.14, 0.39, breath) + (fi - 2.0) * 0.028;
    float softDisc = smoothstep(targetR + 0.14, targetR - 0.10, d) * 0.20;
    float ringEdge = exp(-pow((d - targetR) * 10.5, 2.0)) * mix(0.22, 0.44, breath);
    col += ringCols[i] * (softDisc + ringEdge) * 0.52;
  }

  // Calm inner core luminance behind the timer pill
  float coreGlow = exp(-dot(p, p) * mix(12.0, 5.5, breath)) * mix(0.10, 0.22, breath);
  col += float3(0.46, 0.72, 0.76) * coreGlow;

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.020;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 14. Warm Prism — Low-blue-light darkroom optical prism shafts for late-night focus
fragment half4 warmPrismFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 0.16;

  // Deep warm charcoal-espresso ground (virtually zero blue light)
  float3 col = mix(float3(0.048, 0.042, 0.038), float3(0.082, 0.068, 0.056), smoothstep(-0.6, 0.6, -p.y + p.x * 0.35));

  // Primary diagonal studio prism beam with subtle warm chromatic dispersion
  float2 pA = rotate(p, -0.58 + 0.09 * organicDelta(seconds * 0.85, 1.9));
  float shiftA = 0.18 * organicDelta(seconds * 0.92, 3.3);
  float beamCenterA = pA.x - shiftA + 0.08 * sin(pA.y * 1.4 + seconds * 0.45);

  float beamWarmR = exp(-pow((beamCenterA - 0.024) * 3.8, 2.0));
  float beamWarmG = exp(-pow((beamCenterA) * 4.1, 2.0));
  float beamWarmB = exp(-pow((beamCenterA + 0.026) * 4.5, 2.0));
  float falloffA = smoothstep(-0.95, 0.15, -pA.y) * 0.85 + 0.15;

  float3 prismA = float3(beamWarmR * 0.88, beamWarmG * 0.60, beamWarmB * 0.34) * falloffA;

  // Secondary softer counter-beam for architectural balance
  float2 pB = rotate(p, -0.44 + 0.10 * organicDelta(seconds * 0.76, 7.1));
  float shiftB = 0.24 + 0.16 * organicDelta(seconds * 0.82, 8.9);
  float beamCenterB = pB.x - shiftB;
  float beamB = exp(-pow(beamCenterB * 3.2, 2.0)) * (smoothstep(-0.8, 0.5, pB.y) * 0.7 + 0.3);

  col += prismA * 0.62;
  col += float3(0.74, 0.56, 0.38) * beamB * 0.34;

  // Subtle warm atmospheric haze where the beams cross the upper frame
  float haze = exp(-dot(p - float2(-0.12, -0.25), p - float2(-0.12, -0.25)) * 2.2) * (0.14 + 0.07 * organicWave(seconds * 0.85, 4.1));
  col += float3(0.82, 0.58, 0.36) * haze;

  col *= 1.0 - 0.24 * dot(p, p);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.026;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// ============================================================================
// Flow-Inspired Ultra-Minimalist Quiet Canvases (Obsidian, Alabaster, Sage...)
// ============================================================================

namespace quietSurface {

static half4 renderQuietCanvas(
    float2 uv,
    float2 resolution,
    float seconds,
    float3 baseBottom,
    float3 baseTop,
    float3 ambientGlow,
    float glowStrength,
    float grainStrength,
    float seed
) {
  float2 p = organicKit::aspectUV(uv, resolution);
  // Whisper-quiet ambient light drift — calm enough to disappear in peripheral vision.
  float2 glowCenter = float2(0.0, -0.06) + 0.09 * organicDelta2D(seconds * 0.42, seed);
  float breath = 0.88 + 0.12 * organicWave(seconds * 0.48, seed + 4.3);

  float vert = smoothstep(-0.65, 0.65, -p.y + 0.15 * p.x);
  float3 col = mix(baseBottom, baseTop, vert);

  float d2 = dot(p - glowCenter, p - glowCenter);
  float glow = exp(-d2 * 2.2) * glowStrength * breath;
  col += ambientGlow * glow;

  // Fine tactile paper/anodized micro-grain prevents 8-bit gradient banding
  col += (filmGrain(floor(uv * resolution)) - 0.5) * grainStrength;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

} // namespace quietSurface

// 15. Obsidian — True OLED deep matte black with whisper-quiet silver-charcoal breath
fragment half4 obsidianFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  return quietSurface::renderQuietCanvas(
      in.uv, resolution, seconds,
      float3(0.018, 0.019, 0.024),
      float3(0.036, 0.038, 0.046),
      float3(0.11, 0.115, 0.13),
      0.34, 0.016, 1.7
  );
}

// 16. Alabaster — Warm Moleskine gallery paper white for serene daylight focus
fragment half4 alabasterFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  return quietSurface::renderQuietCanvas(
      in.uv, resolution, seconds,
      float3(0.918, 0.900, 0.866),
      float3(0.962, 0.950, 0.925),
      float3(0.045, 0.040, 0.032),
      0.65, 0.020, 3.3
  );
}

// 17. Sage Mist — Restorative Nordic muted sage-grey for zero eye fatigue
fragment half4 sageMistFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  return quietSurface::renderQuietCanvas(
      in.uv, resolution, seconds,
      float3(0.792, 0.832, 0.800),
      float3(0.872, 0.902, 0.878),
      float3(0.065, 0.080, 0.068),
      0.55, 0.020, 5.9
  );
}

// 18. Midnight Slate — Disciplined, calm deep slate-navy for deep analytical work
fragment half4 midnightSlateFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  return quietSurface::renderQuietCanvas(
      in.uv, resolution, seconds,
      float3(0.045, 0.068, 0.098),
      float3(0.088, 0.125, 0.172),
      float3(0.14, 0.21, 0.28),
      0.36, 0.018, 8.1
  );
}

// 19. Warm Espresso — Ultra-low-blue-light warm charcoal for late-night deep focus
fragment half4 warmEspressoFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  return quietSurface::renderQuietCanvas(
      in.uv, resolution, seconds,
      float3(0.062, 0.052, 0.046),
      float3(0.106, 0.088, 0.075),
      float3(0.24, 0.17, 0.12),
      0.34, 0.020, 11.4
  );
}

// ============================================================================
// TIDE-Style Live Nature Scenes (Real Photography + Physical Metal Motion)
// ============================================================================

namespace natureScene {

static float2 coverUV(float2 uv, float2 res, texture2d<float> img) {
  float viewAspect = res.x / max(res.y, 1.0);
  float imgAspect = float(img.get_width()) / max(float(img.get_height()), 1.0);
  float2 p = uv - 0.5;
  if (viewAspect > imgAspect) {
    p.y *= imgAspect / viewAspect;
  } else {
    p.x *= viewAspect / imgAspect;
  }
  return clamp(p + 0.5, float2(0.002), float2(0.998));
}

// Procedural sliding raindrop layer returning (refractionOffset.xy, dropMask, trailMask)
static float4 rainLayer(float2 uv, float t, float2 gridScale, float seed) {
  float2 gv = uv * gridScale;
  float2 id = floor(gv);
  float n = organicKit::hash22(id + seed).x;
  float2 rnd = organicKit::hash22(id + seed * 3.17);

  // Stagger vertical fall per column so drops never move in lockstep
  float colOffset = organicKit::hash22(float2(id.x, seed)).y;
  float yShift = t * (0.28 + 0.16 * rnd.y) + colOffset * 6.0;
  gv.y -= yShift;
  id = floor(gv);
  rnd = organicKit::hash22(id + seed * 1.91);

  float2 local = fract(gv) - 0.5;
  // Organic horizontal wobble as droplet slides down glass
  float wobbleX = (rnd.x - 0.5) * 0.55 + 0.14 * sin(gv.y * 2.4 + rnd.y * 12.0);
  float dropY = sin(t * (0.65 + 0.45 * rnd.x) + rnd.y * 6.2831) * 0.22;
  // Smooth intermittent sliding motion (stick-slip like real glass droplets)
  float slide = -0.32 + 0.64 * fract(rnd.y + t * 0.08);
  float2 dropPos = float2(wobbleX, clamp(dropY + slide * 0.25, -0.38, 0.38));

  float2 d = (local - dropPos) * float2(1.0, 0.68); // slightly elongated teardrop
  float r = length(d);
  float dropRadius = mix(0.11, 0.20, rnd.x);
  float dropMask = smoothstep(dropRadius, dropRadius * 0.42, r) * step(0.32, n);

  // Delicate wet condensation trail above the sliding droplet
  float trailX = abs(local.x - wobbleX);
  float trailY = smoothstep(dropPos.y, dropPos.y - 0.48, local.y)
               * smoothstep(dropPos.y + 0.04, dropPos.y - 0.02, local.y);
  float trailBead = smoothstep(dropRadius * 0.48, 0.0, trailX) * trailY
                  * (0.45 + 0.55 * sin(local.y * 38.0 + rnd.x * 20.0)) * step(0.32, n);

  float2 refr = d * dropMask * 2.2;
  return float4(refr, dropMask, trailBead * 0.55);
}

} // namespace natureScene

// 20. Dusk Ocean — Real twilight coastal photography with living rolling waves & sea mist
fragment half4 tideOceanFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace natureScene;
  float2 uv = coverUV(in.uv, resolution, u_image);
  float t = seconds * 0.55;

  // Mask strictly below the ocean horizon so the twilight sky stays serene & crisp
  float waterMask = smoothstep(0.49, 0.56, uv.y);
  float depth = clamp((uv.y - 0.50) / 0.50, 0.0, 1.0);
  float persp = 1.0 / (depth + 0.14);

  // Rolling horizontal ocean swells & gentle shoreward foam motion
  float waveA = snoise(float2(uv.x * 5.2 + t * 0.16, persp * 1.4 - t * 0.62));
  float waveB = snoise(float2(uv.x * 11.5 - t * 0.12, persp * 2.8 - t * 0.95));
  float swell = waveA * 0.65 + waveB * 0.35;

  float2 sampleUV = uv;
  sampleUV.x += swell * 0.0085 * waterMask * (0.4 + 0.6 * depth);
  sampleUV.y += waveA * 0.0045 * waterMask * (0.3 + 0.7 * depth);
  // Subtle slow cinema breathing
  sampleUV = (sampleUV - 0.5) * (0.985 + 0.008 * organicWave(seconds * 0.32, 1.9)) + 0.5;
  sampleUV = clamp(sampleUV, float2(0.002), float2(0.998));

  float3 col = u_image.sample(imageSampler, sampleUV).rgb;

  // Soft twilight shimmer catching the crests of the rolling ocean swells
  float shimmer = smoothstep(0.38, 0.88, swell) * waterMask * (1.0 - depth * 0.55);
  col += float3(0.94, 0.86, 0.80) * shimmer * 0.11;

  // Whisper-soft drifting coastal sea mist near the horizon
  float mist = (0.5 + 0.5 * organicKit::fbm2(float2(uv.x * 2.2 + seconds * 0.055, uv.y * 4.5)))
             * exp(-pow((uv.y - 0.52) * 7.5, 2.0));
  col = mix(col, float3(0.84, 0.78, 0.76), mist * 0.14);

  // Gentle upper vignette so white timer numerals stay effortlessly readable
  float topCalm = smoothstep(0.55, 0.10, in.uv.y);
  col *= 1.0 - 0.10 * topCalm;
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.016;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 21. Rainy Window — Defocused misty forest seen through gently sliding raindrops on glass
fragment half4 rainWindowFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace natureScene;
  float2 uv = coverUV(in.uv, resolution, u_image);
  float t = seconds * 0.72;

  float viewAspect = resolution.x / max(resolution.y, 1.0);
  float2 glassUV = float2(in.uv.x * viewAspect, in.uv.y);

  // Two layered raindrop planes: slow larger drops + finer background droplets
  float4 r1 = rainLayer(glassUV, t, float2(5.5, 3.6), 1.3);
  float4 r2 = rainLayer(glassUV, t * 0.78 + 4.1, float2(9.2, 6.2), 7.9);

  float2 totalRefr = r1.xy * 0.042 + r2.xy * 0.022;
  float dropMask = clamp(r1.z + r2.z * 0.75, 0.0, 1.0);
  float trailMask = clamp(r1.w + r2.w * 0.65, 0.0, 1.0);

  // Sample crisp image inside drops/trails and subtly frosted image on the foggy glass
  float2 refrUV = clamp(uv - totalRefr, float2(0.002), float2(0.998));
  float3 sharpCol = u_image.sample(imageSampler, refrUV, level(0.0)).rgb;
  float3 mistyCol = u_image.sample(imageSampler, uv, level(2.0)).rgb;

  // Soft condensation veil gently breathing across the window pane
  float fog = 0.5 + 0.5 * organicKit::fbm2(glassUV * 1.4 + float2(seconds * 0.03, -seconds * 0.02));
  float3 baseGlass = mix(mistyCol, mistyCol * 0.92 + float3(0.08, 0.10, 0.12), fog * 0.28);

  float3 col = mix(baseGlass, sharpCol * 1.08, clamp(dropMask + trailMask * 0.55, 0.0, 1.0));

  // Delicate specular glint on the lower rim of each sliding water droplet
  float glint = smoothstep(0.012, 0.035, totalRefr.y) * dropMask;
  col += float3(0.82, 0.88, 0.92) * glint * 0.42;

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.016;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 22. Silent Forest — Nordic twilight pines with 4-layer parallax softly falling snow
fragment half4 silentSnowFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace natureScene;
  float2 uv = coverUV(in.uv, resolution, u_image);
  float3 col = u_image.sample(imageSampler, uv).rgb;

  // Subtle drifting winter valley mist around the pine silhouettes
  float mistZone = smoothstep(0.38, 0.82, uv.y);
  float mist = 0.5 + 0.5 * organicKit::fbm2(float2(uv.x * 2.0 + seconds * 0.045, uv.y * 3.0));
  col = mix(col, float3(0.68, 0.74, 0.80), mist * mistZone * 0.16);

  // 4 parallax depth layers of gentle, organically swaying snowflakes
  float viewAspect = resolution.x / max(resolution.y, 1.0);
  float2 p = float2(in.uv.x * viewAspect, in.uv.y);

  for (int layer = 0; layer < 4; layer++) {
    float fl = float(layer);
    float depth = fl / 3.0; // 0 = far/small, 1 = near/soft bokeh
    float scale = mix(15.0, 5.2, depth);
    float fallSpeed = mix(0.28, 0.68, depth);
    float windX = 0.14 * seconds + 0.22 * organicWave(seconds * 0.42 + fl * 2.1, fl * 4.3);

    float2 sp = p * scale;
    sp.y -= seconds * fallSpeed;
    sp.x -= windX * mix(0.6, 1.3, depth);

    float2 cell = floor(sp);
    float2 local = fract(sp) - 0.5;
    float2 rnd = organicKit::hash22(cell + fl * 41.7);

    // Keep snow serene and sparse rather than a blizzard
    if (rnd.x < mix(0.35, 0.62, depth)) continue;

    float sway = 0.26 * sin(seconds * (0.9 + 0.7 * rnd.y) + rnd.x * 25.0);
    float2 flakePos = (rnd - 0.5) * 0.55 + float2(sway, 0.0);
    float d = length(local - flakePos);

    float radius = mix(0.055, 0.135, depth) * mix(0.75, 1.25, rnd.y);
    float softness = mix(0.04, 0.12, depth);
    float flake = smoothstep(radius + softness, radius * 0.25, d);
    float alpha = flake * mix(0.36, 0.68, depth) * (0.72 + 0.28 * sin(seconds * 1.4 + rnd.x * 18.0));

    col = mix(col, float3(0.94, 0.96, 0.99), alpha * 0.72);
  }

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.016;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 23. Morning Mist — Layered Japanese/Nordic mountain ridges with slow drifting valley clouds
fragment half4 mountainMistFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]],
    texture2d<float> u_image [[texture(1)]]
) {
  using namespace natureScene;
  float2 uv = coverUV(in.uv, resolution, u_image);

  // Subtle slow breathing camera drift
  float2 breathUV = (uv - 0.5) * (0.985 + 0.008 * organicWave(seconds * 0.28, 3.1))
                  + 0.5 + float2(0.006 * organicDelta(seconds * 0.35, 5.7), 0.0);
  breathUV = clamp(breathUV, float2(0.002), float2(0.998));
  float3 col = u_image.sample(imageSampler, breathUV).rgb;

  // Three staggered layers of silky morning valley fog drifting across the ridges
  float2 p = organicKit::aspectUV(in.uv, resolution);
  float mistA = smoothstep(0.18, 0.85, 0.5 + 0.5 * organicKit::fbm2(float2(p.x * 1.45 - seconds * 0.065, p.y * 2.2)));
  float mistB = smoothstep(0.24, 0.88, 0.5 + 0.5 * organicKit::fbm2(float2(p.x * 2.30 - seconds * 0.105, p.y * 3.1 + 4.2)));
  float mistC = smoothstep(0.30, 0.90, 0.5 + 0.5 * organicKit::fbm2(float2(p.x * 1.05 + seconds * 0.042, p.y * 1.6 + 9.1)));

  float bandA = exp(-pow((in.uv.y - 0.62) * 4.2, 2.0));
  float bandB = exp(-pow((in.uv.y - 0.78) * 3.6, 2.0));
  float bandC = smoothstep(0.25, 0.68, in.uv.y) * (1.0 - smoothstep(0.70, 0.98, in.uv.y));

  float3 fogColA = float3(0.85, 0.86, 0.87);
  float3 fogColB = float3(0.90, 0.89, 0.87);

  col = mix(col, fogColA, mistA * bandA * 0.34);
  col = mix(col, fogColB, mistB * bandB * 0.38);
  col = mix(col, fogColA, mistC * bandC * 0.16);

  // Subtle warm dawn breath across the upper sky
  float dawnBreath = 0.045 * (0.5 + 0.5 * organicWave(seconds * 0.45, 2.3)) * exp(-pow((in.uv.y - 0.44) * 3.2, 2.0));
  col += float3(0.95, 0.84, 0.74) * dawnBreath;

  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.016;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// ============================================================================
// Solem Signature Metal Collection (Sculptural Composition + Tactile Film Grain)
// ============================================================================

// 24. Tidal Dots — High-contrast organic cloud field quantized into a crisp breathing dot matrix
fragment half4 tidalDotsFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 uv = in.uv;
  float minDim = max(min(resolution.x, resolution.y), 1.0);
  // Consistent crisp dot spacing across both full-screen and preview cards
  float cellsAcross = minDim < 320.0 ? 28.0 : 42.0;
  float cellPx = minDim / cellsAcross;

  float2 px = uv * resolution;
  float2 cellIdx = floor(px / cellPx);
  float2 local = fract(px / cellPx) - 0.5;
  float2 cellCenterNorm = ((cellIdx + 0.5) * cellPx) / resolution;
  float2 p = aspectUV(cellCenterNorm, resolution) * 1.45;

  float t = seconds * 0.24;
  float2 q = float2(
      fbm2(p * 0.95 + float2(t * 0.72, -t * 0.48)),
      fbm2(p * 0.95 + float2(3.7, 8.1) + float2(-t * 0.54, t * 0.62))
  );
  float cloud = 0.5 + 0.5 * fbm2(p * 1.15 + 0.75 * q + float2(t * 0.28, -t * 0.20));

  // Dramatic negative space: dots vanish cleanly in quiet troughs, swell boldly on tidal crests
  float density = smoothstep(0.30, 0.86, cloud);
  float dotRadius = density * 0.44;
  float d = length(local);
  float aa = max(1.2 / cellPx, 0.03);
  float dotMask = (1.0 - smoothstep(dotRadius - aa, dotRadius + aa, d)) * step(0.02, density);

  float3 bg = float3(0.020, 0.028, 0.032);
  float3 coolDot = float3(0.54, 0.66, 0.64);
  float3 brightDot = float3(0.92, 0.93, 0.89);
  float3 dotCol = mix(coolDot, brightDot, smoothstep(0.25, 0.92, density));

  // Subtle ambient glow under the densest tidal wave crests
  float underGlow = smoothstep(0.45, 0.95, cloud) * 0.045;
  float3 col = bg + float3(0.26, 0.40, 0.38) * underGlow;
  col = mix(col, dotCol, dotMask);

  col += (filmGrain(floor(px)) - 0.5) * 0.022;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 25. Eclipse Mist — Fine-art monochrome chiaroscuro smoke & lunar eclipse with 35mm Tri-X grain
fragment half4 eclipseMistFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 0.22;

  // Sculptural broad monochrome mist sweeping diagonally from shadow into silver light
  float2 q = float2(
      fbm2(p * 1.15 + float2(t * 0.62, -t * 0.42)),
      fbm2(p * 1.15 + float2(5.1, 2.3) + float2(-t * 0.46, t * 0.55))
  );
  float mist = clamp(0.5 + 0.5 * fbm2(p * 1.25 + 0.72 * q), 0.0, 1.0);

  // Gently drifting dark eclipse silhouette carving dramatic sculptural contrast
  float2 eclipseCenter = float2(-0.08, -0.04) + 0.14 * organicDelta2D(seconds * 0.52, 2.9);
  float r = length(p - eclipseCenter);
  float eclipseShadow = smoothstep(0.18, 0.68, r);
  float corona = exp(-pow((r - 0.34) * 4.2, 2.0)) * (0.45 + 0.55 * mist);

  // Diagonal chiaroscuro light sweep from lower-right to upper-left
  float diag = smoothstep(-0.55, 0.65, p.x * 0.75 + p.y * 0.45 + (mist - 0.5) * 0.55);
  float lum = mix(0.035, 0.86, pow(clamp(diag * eclipseShadow * (0.55 + 0.60 * mist) + corona * 0.38, 0.0, 1.0), 1.28));

  // Warm-neutral silver-gelatin monochrome tone
  float3 col = mix(float3(0.032, 0.033, 0.035), float3(0.91, 0.90, 0.88), lum);

  // Rich tactile 35mm monochrome film grain
  float g1 = filmGrain(floor(in.uv * resolution)) - 0.5;
  float g2 = filmGrain(floor(in.uv * resolution * 0.5)) - 0.5;
  col += (g1 * 0.65 + g2 * 0.35) * 0.072;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 26. Nocturne Grain — Rich midnight indigo with warm sand-amber & lunar glows + tactile risograph grain
fragment half4 nocturneGrainFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);

  // Deep velvety midnight indigo canvas
  float3 deepIndigo = float3(0.048, 0.082, 0.215);
  float3 royalSlate = float3(0.085, 0.145, 0.335);
  float3 col = mix(deepIndigo, royalSlate, smoothstep(-0.65, 0.65, -p.y * 0.6 + p.x * 0.4));

  // Sculptural warm sand-amber glow drifting slowly in the lower-mid field
  float2 warmPos = float2(0.06, 0.20) + 0.14 * organicDelta2D(seconds * 0.62, 1.7);
  float warmBreath = 0.88 + 0.14 * organicWave(seconds * 0.58, 4.3);
  float dWarm = length((p - warmPos) * float2(1.05, 1.25));
  float warmGlow = exp(-dWarm * dWarm * 5.2) * warmBreath;

  // Counter-balancing cool moonlit silver-blue glow in the upper field
  float2 coolPos = float2(-0.14, -0.26) + 0.12 * organicDelta2D(seconds * 0.54, 7.9);
  float dCool = length((p - coolPos) * float2(0.95, 1.15));
  float coolGlow = exp(-dCool * dCool * 3.8);

  col = mix(col, float3(0.22, 0.34, 0.54), coolGlow * 0.52);
  col = mix(col, float3(0.84, 0.58, 0.44), warmGlow * 0.72);
  col += float3(0.96, 0.78, 0.58) * pow(warmGlow, 2.4) * 0.28;

  // Tactile analog print / risograph grain
  float g1 = filmGrain(floor(in.uv * resolution)) - 0.5;
  float g2 = filmGrain(floor(in.uv * resolution * 0.5)) - 0.5;
  col += (g1 * 0.65 + g2 * 0.35) * 0.070;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 27. Architectural Glass — Frosted vertical architectural louvers refracting calm twilight bands
fragment half4 architecturalGlassFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 uv = in.uv;
  float minDim = max(min(resolution.x, resolution.y), 1.0);
  float cols = minDim < 320.0 ? 7.0 : 9.0;

  float panelCoord = uv.x * cols;
  float panelIdx = floor(panelCoord);
  float f = fract(panelCoord); // 0..1 inside each vertical glass louver

  // Cylindrical glass refraction bends the underlying light field inside each louver
  float centeredF = f * 2.0 - 1.0;
  float refractX = centeredF * abs(centeredF) * 0.14;
  float panelPhase = hash22(float2(panelIdx, 3.7)).x * 6.2831;

  float t = seconds * 0.38;
  float yShift = 0.22 * organicWave(t + panelIdx * 0.65, 2.3 + panelIdx * 1.1);
  float sampleY = uv.y + yShift + 0.06 * sin(panelPhase + t * 0.7);
  float sampleX = uv.x + refractX;

  // Serene architectural twilight palette behind the frosted glass
  float3 deepSlate = float3(0.085, 0.125, 0.185);
  float3 softCerulean = float3(0.24, 0.39, 0.52);
  float3 celadon = float3(0.32, 0.50, 0.48);
  float3 warmAmber = float3(0.76, 0.56, 0.42);
  float3 paleMist = float3(0.72, 0.78, 0.80);

  float bandA = 0.5 + 0.5 * sin(sampleY * 3.1 + sampleX * 1.8 - t * 0.45);
  float bandB = 0.5 + 0.5 * cos(sampleY * 2.3 - sampleX * 2.4 + t * 0.35 + panelIdx * 0.4);

  float3 col = mix(deepSlate, softCerulean, smoothstep(0.15, 0.85, bandA));
  col = mix(col, celadon, smoothstep(0.30, 0.88, bandB) * 0.58);
  col = mix(col, warmAmber, smoothstep(0.55, 0.96, bandA * (1.0 - bandB) * 1.8) * 0.72);
  col = mix(col, paleMist, smoothstep(0.72, 0.98, bandA * bandB * 1.5) * 0.32);

  // Crisp subtle frosted louver bevel shading & vertical specular seam
  float bevel = mix(-0.045, 0.055, smoothstep(0.0, 1.0, f));
  float seam = exp(-pow(min(f, 1.0 - f) * 28.0, 2.0)) * 0.085;
  col += bevel + seam;

  // Frosted glass matte grain
  col += (filmGrain(floor(uv * resolution)) - 0.5) * 0.048;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 28. Celadon Arc — Gallery porcelain canvas with a single sculptural soft-focus celadon & sand ribbon
fragment half4 celadonArcFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 0.52;

  // Clean warm gallery porcelain paper canvas
  float3 paper = mix(float3(0.925, 0.912, 0.885), float3(0.962, 0.954, 0.936), smoothstep(-0.6, 0.6, -p.y + 0.2 * p.x));

  // Single sculptural sweeping architectural arc gently breathing across the canvas
  float arcY = 0.06
             + 0.26 * sin(p.x * 2.25 + 0.35 * organicWave(t * 0.75, 1.9))
             + 0.08 * cos(p.x * 1.35 - t * 0.42)
             + 0.06 * organicDelta(t * 0.62, 5.1);

  float dist = p.y - arcY;
  float absDist = abs(dist);

  // Soft volumetric 3D tube profile with Gaussian-like feathered optical edges
  float thickness = 0.145 + 0.025 * cos(p.x * 1.8 + t * 0.45);
  float mask = smoothstep(thickness * 1.95, thickness * 0.42, absDist);
  float zShade = sqrt(max(1.0 - clamp((absDist / max(thickness * 1.6, 0.05)) * (absDist / max(thickness * 1.6, 0.05)), 0.0, 1.0), 0.0));

  // Harmonious oriental celadon -> misty slate -> warm sand ochre along the arc
  float along = clamp(p.x * 0.95 + 0.5 + 0.12 * organicWave(t * 0.5, 3.7), 0.0, 1.0);
  float3 slateBlue = float3(0.24, 0.40, 0.50);
  float3 celadon = float3(0.32, 0.56, 0.50);
  float3 warmSand = float3(0.84, 0.64, 0.44);
  float3 softClay = float3(0.76, 0.48, 0.38);

  float3 ribbonCol = mix(slateBlue, celadon, smoothstep(0.05, 0.45, along));
  ribbonCol = mix(ribbonCol, warmSand, smoothstep(0.42, 0.78, along));
  ribbonCol = mix(ribbonCol, softClay, smoothstep(0.74, 1.0, along));

  // Soft 3D cylindrical studio lighting on the ribbon
  float topHighlight = smoothstep(-thickness, thickness * 0.6, -dist);
  ribbonCol = mix(ribbonCol * 0.78, ribbonCol * 1.12 + float3(0.06, 0.06, 0.05), topHighlight * 0.75 + zShade * 0.25);

  // Soft cast shadow on the gallery paper below the ribbon
  float shadow = exp(-pow((dist - thickness * 0.95) / (thickness * 1.25), 2.0)) * 0.075;
  float3 col = paper - shadow;
  col = mix(col, ribbonCol, mask * 0.94);

  // Tactile archival paper & film grain
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.042;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

// 29. Brushed Titanium — Natural dark brushed titanium with sweeping studio grazing light
fragment half4 brushedTitaniumFragment(
    VertexOut in [[stage_in]],
    constant float &seconds [[buffer(0)]],
    constant float2 &resolution [[buffer(1)]]
) {
  using namespace organicKit;
  float2 p = aspectUV(in.uv, resolution);
  float t = seconds * 0.48;

  // Anisotropic brushed metal micro-striations (horizontal grain)
  float brushA = snoise(float2(in.uv.x * 16.0, in.uv.y * 340.0));
  float brushB = snoise(float2(in.uv.x * 42.0 + 5.1, in.uv.y * 620.0));
  float brush = (brushA * 0.6 + brushB * 0.4) * 0.028;

  // Sculptural curved metallic normal field gently breathing under overhead studio skylight
  float curve = 0.26 * sin(p.x * 2.1 + 0.45 * organicWave(t * 0.72, 2.1))
              + 0.16 * cos(p.y * 1.9 - 0.35 * organicWave(t * 0.60, 6.7));
  float ridgeDist = (p.x * 0.78 - p.y * 0.52) - curve - 0.18 * organicDelta(t * 0.55, 4.3);

  // Anodized dark titanium base tones
  float3 darkTi = float3(0.088, 0.092, 0.098);
  float3 midTi = float3(0.185, 0.190, 0.198);
  float3 silverSheen = float3(0.68, 0.69, 0.70);
  float3 champagneRim = float3(0.76, 0.67, 0.56);

  float broadFold = smoothstep(-0.55, 0.55, ridgeDist);
  float3 col = mix(darkTi, midTi, broadFold);

  // Sculptural grazing specular highlight band + subtle warm champagne edge reflection
  float specBroad = exp(-ridgeDist * ridgeDist * 10.5);
  float specSharp = exp(-pow((ridgeDist - 0.06) * 14.0, 2.0));
  float warmEdge = exp(-pow((ridgeDist + 0.12) * 8.5, 2.0));

  col = mix(col, silverSheen, specBroad * 0.46 + specSharp * 0.32);
  col += champagneRim * warmEdge * 0.18;

  // Apply brushed metal texture + subtle fine grain
  col += brush * (0.65 + 0.75 * specBroad);
  col += (filmGrain(floor(in.uv * resolution)) - 0.5) * 0.028;
  return half4(half3(clamp(col, 0.0, 1.0)), 1.0);
}

#include <SwiftUI/SwiftUI_Metal.h>

// Project the glass outward from its fixed central setting. The upper petals
// open first, followed by the sides and the lower petals, with no cut seams.
[[ stitchable ]] half4 solemBloom(float2 position, SwiftUI::Layer layer,
                                 float diameter, float inset, float time) {
    float2 p = position * (2.0 / diameter) - 1.0;
    float r = length(p);
    if (r <= inset) return layer.sample(position);
    if (r > 1.0) return half4(0.0h);

    float2 direction = p / r;
    float delay = 0.38 * (1.0 + direction.y);
    float opened = smoothstep(0.68, 1.88, time - delay);
    float tilt = 1.50 * (1.0 - opened);
    float distanceFromSeat = (r - inset) / cos(tilt);
    if (distanceFromSeat > 1.0 - inset) return half4(0.0h);
    float2 source = direction * (inset + distanceFromSeat);
    half4 glass = layer.sample((source + 1.0) * (0.5 * diameter));

    // Catch the raised edge, then let a soft reflection cross the open facets.
    float height = distanceFromSeat * sin(tilt);
    float grazing = sin(tilt * 2.0) * smoothstep(0.0, 0.28, height);
    float band = dot(p, float2(0.92, 0.39)) + 0.18 * r * r
                 - mix(-1.25, 1.55, smoothstep(1.56, 3.0, time));
    float light = 0.24 * grazing + 0.36 * exp(-band * band * 34.0)
                  + 0.25 * exp(-band * band * 570.0);
    glass.rgb = mix(glass.rgb, half3(glass.a), half(light));
    return glass;
}
