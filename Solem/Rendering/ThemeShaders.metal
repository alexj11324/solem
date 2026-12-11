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

static float hash21(float2 p) {
    p = fract(p * float2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

static float2 hash22(float2 p) {
    float3 p3 = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 19.19);
    return fract(float2((p3.x + p3.y) * p3.z, (p3.x + p3.z) * p3.y));
}

static float noise(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + float2(1.0, 0.0));
    float c = hash21(i + float2(0.0, 1.0));
    float d = hash21(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}


static float3 permuteNoise(float3 x) {
    return fmod(((x * 34.0) + 1.0) * x, 289.0);
}

static float snoise(float2 v) {
    const float4 C = float4(0.211324865405187, 0.366025403784439,
                            -0.577350269189626, 0.024390243902439);
    float2 i = floor(v + dot(v, C.yy));
    float2 x0 = v - i + dot(i, C.xx);
    float2 i1 = (x0.x > x0.y) ? float2(1.0, 0.0) : float2(0.0, 1.0);
    float4 x12 = x0.xyxy + C.xxzz;
    x12.x -= i1.x;
    x12.y -= i1.y;
    i = fmod(i, 289.0);
    float3 permuted = permuteNoise(permuteNoise(i.y + float3(0.0, i1.y, 1.0)) + i.x + float3(0.0, i1.x, 1.0));
    float3 m = max(0.5 - float3(dot(x0, x0), dot(x12.xy, x12.xy), dot(x12.zw, x12.zw)), 0.0);
    m = m * m;
    m = m * m;
    float3 x = 2.0 * fract(permuted * C.www) - 1.0;
    float3 h = abs(x) - 0.5;
    float3 ox = floor(x + 0.5);
    float3 a0 = x - ox;
    m *= 1.79284291400159 - 0.85373472095314 * (a0 * a0 + h * h);
    float3 g;
    g.x = a0.x * x0.x + h.x * x0.y;
    g.y = a0.y * x12.x + h.y * x12.y;
    g.z = a0.z * x12.z + h.z * x12.w;
    return 130.0 * dot(m, g);
}

static float causticNoise(float2 uv, float time, float scale) {
    float2 n = float2(0.1);
    float2 N = float2(0.1);
    float c = cos(0.5);
    float s = sin(0.5);
    for (int j = 0; j < 6; j++) {
        uv = float2(uv.x * c - uv.y * s, uv.x * s + uv.y * c);
        n = float2(n.x * c - n.y * s, n.x * s + n.y * c);
        float fj = float(j);
        float direction = (fmod(fj, 2.0) - 1.0);
        float2 q = uv * scale + fj + n + (0.5 + 0.5 * fj) * direction * time;
        n += sin(q);
        N += cos(q) / scale;
        scale *= 1.1;
    }
    return N.x + N.y + 1.0;
}

static float fbm(float2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; i++) {
        value += amplitude * noise(p);
        p = p * 2.03 + float2(7.1, 3.7);
        amplitude *= 0.5;
    }
    return value;
}

static float bayer4(float2 position) {
    int x = int(fmod(position.x, 4.0));
    int y = int(fmod(position.y, 4.0));
    int index = y * 4 + x;
    float matrix[16] = {
        0.0, 8.0, 2.0, 10.0,
        12.0, 4.0, 14.0, 6.0,
        3.0, 11.0, 1.0, 9.0,
        15.0, 7.0, 13.0, 5.0
    };
    return (matrix[index] + 0.5) / 16.0;
}

static float softBlob(float2 p, float2 center, float radius) {
    float d = length(p - center);
    return 1.0 - smoothstep(radius * 0.22, radius, d);
}

static float elongatedBlob(float2 p, float2 center, float radius, float verticalStretch) {
    float2 q = p - center;
    float d = length(float2(q.x, q.y / max(verticalStretch, 0.001)));
    return 1.0 - smoothstep(radius * 0.24, radius, d);
}

static float flowerCluster(float2 p, float2 center, float radius, float rotation) {
    float bloom = 0.0;
    for (int i = 0; i < 6; i++) {
        float angle = rotation + float(i) * 1.04719755;
        float2 petalCenter = center + float2(cos(angle), sin(angle)) * radius * 0.42;
        bloom = max(bloom, elongatedBlob(p, petalCenter, radius * 0.32, 1.35));
    }
    bloom = max(bloom, elongatedBlob(p, center, radius * 0.30, 1.25) * 0.78);
    return clamp(bloom, 0.0, 1.0);
}


static float organicMass(float2 p, float2 center, float radius, float seed) {
    float2 q = p - center;
    q.x += 0.028 * sin(q.y * 9.0 + seed);
    q.y += 0.020 * sin(q.x * 13.0 - seed * 0.7);

    float mass = 0.0;
    mass = max(mass, elongatedBlob(q, float2(0.0, 0.0), radius * 0.72, 1.18));
    mass = max(mass, elongatedBlob(q, float2(radius * 0.24, radius * 0.20), radius * 0.52, 1.28));
    mass = max(mass, elongatedBlob(q, float2(-radius * 0.24, radius * 0.12), radius * 0.50, 1.22));
    mass = max(mass, elongatedBlob(q, float2(radius * 0.12, -radius * 0.25), radius * 0.48, 1.34));
    mass = max(mass, elongatedBlob(q, float2(-radius * 0.15, -radius * 0.22), radius * 0.44, 1.26));
    return clamp(mass, 0.0, 1.0);
}

static float leafShape(float2 p, float2 center, float radius, float angle) {
    float2 q = p - center;
    float c = cos(angle);
    float s = sin(angle);
    q = float2(q.x * c - q.y * s, q.x * s + q.y * c);
    float body = 1.0 - smoothstep(radius * 0.45, radius, length(float2(q.x * 1.85, q.y)));
    float tip = smoothstep(-radius * 0.9, radius * 0.3, q.y);
    float notch = smoothstep(0.0, radius * 0.30, abs(q.x));
    return clamp(body * tip * (0.52 + 0.48 * notch), 0.0, 1.0);
}

static float2 voronoiCell(float2 x, float time) {
    float2 n = floor(x);
    float2 f = fract(x);
    float f1 = 8.0;
    float f2 = 8.0;

    for (int j = -1; j <= 1; j++) {
        for (int i = -1; i <= 1; i++) {
            float2 g = float2(float(i), float(j));
            float2 o = hash22(n + g);
            o = 0.5 + 0.38 * sin(time + 6.28318 * o);
            float2 r = g + o - f;
            float d = dot(r, r);
            if (d < f1) {
                f2 = f1;
                f1 = d;
            } else if (d < f2) {
                f2 = d;
            }
        }
    }

    return float2(sqrt(f1), sqrt(f2) - sqrt(f1));
}

// Soft bands of evening light. Keep the grain fixed as the light moves.
fragment half4 duskFragment(VertexOut in [[stage_in]],
                            constant float &time [[buffer(0)]],
                            constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float x = uv.x;
    float y = uv.y;
    float drift = 0.046 * sin(time * 0.30);
    float curve = x - 0.99 * sin(1.67 * y) - drift;
    float3 sky = mix(float3(0.49, 0.51, 0.65), float3(0.91, 0.69, 0.64),
                     smoothstep(-0.18, 0.66, x + 0.16 * sin(y * 10.0)));
    float3 coral = mix(float3(0.89, 0.30, 0.16), float3(0.98, 0.67, 0.49),
                       smoothstep(0.0, 0.47, y));
    sky = mix(sky, coral, smoothstep(0.36, 0.81, x - y * 0.06));
    float beam = y - 0.046 - 0.46 * x * x - drift;
    sky = mix(sky, float3(1.0, 0.72, 0.55), 0.58 * exp(-beam * beam * 170.0));
    sky = mix(sky, float3(0.86, 0.65, 0.60), 0.80 * exp(-powr(abs(y - 0.38 + 0.12 * x), 2.0) * 115.0));

    float3 teal = mix(float3(0.34, 0.51, 0.51), float3(0.15, 0.27, 0.20),
                      smoothstep(0.56, 0.98, y));
    float3 color = mix(sky, teal, smoothstep(0.44, 0.77, y));
    float greenEdge = 0.51 + 0.65 * x * x + drift;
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
    float grain = hash21(floor(uv * resolution)) - 0.5;
    return half4(half3(color + grain * 0.055), 1.0);
}

fragment half4 flutedGlassFragment(VertexOut in [[stage_in]],
                                   constant float &time [[buffer(0)]],
                                   constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float aspect = resolution.x / max(resolution.y, 1.0);
    float2 p = uv - 0.5;
    p.x *= aspect;
    float t = time * 0.15;

    float3 ivory = float3(0.955, 0.910, 0.815);
    float3 cream = float3(0.985, 0.955, 0.885);
    float3 base = mix(cream, ivory, smoothstep(0.05, 1.0, uv.y));

    float bend = 0.018 * sin(uv.y * 8.0 + t * 1.4);
    float ribbedX = uv.x + bend;
    float fineRib = sin(ribbedX * 210.0);
    float broadRib = sin(ribbedX * 47.0 + 0.35 * sin(t));
    base += fineRib * 0.0055 + broadRib * 0.009;
    base += smoothstep(0.94, 1.0, fineRib) * 0.010;

    float2 fp = p;
    fp.x += 0.040 * sin(fp.y * 8.0 + t * 1.8);
    fp.y += 0.018 * sin(fp.x * 18.0 - t);

    float orb = 0.0;
    orb += 1.00 * organicMass(fp, float2(0.185, -0.345), 0.225, 0.7);
    orb += 0.82 * organicMass(fp, float2(-0.205, -0.045), 0.185, 2.1);
    orb += 0.95 * organicMass(fp, float2(-0.185, 0.365), 0.225, 3.4);
    orb += 0.76 * organicMass(fp, float2(0.180, 0.435), 0.172, 4.8);
    orb = clamp(orb, 0.0, 1.0);
    orb *= 0.84 + 0.16 * fbm(fp * 7.0 + float2(1.8, -0.6));

    float centers = 0.0;
    centers += softBlob(fp, float2(0.185, -0.345), 0.060);
    centers += softBlob(fp, float2(-0.195, -0.045), 0.052);
    centers += softBlob(fp, float2(-0.175, 0.365), 0.060);
    centers += softBlob(fp, float2(0.180, 0.435), 0.045);
    centers = clamp(centers, 0.0, 1.0);

    float centerQuiet = smoothstep(0.025, 0.125, abs(p.x));
    orb *= 0.30 + 0.70 * centerQuiet;

    float amberRib = 0.82 + 0.18 * sin((uv.x + fp.y * 0.050) * 178.0);
    float3 amberDeep = float3(0.84, 0.31, 0.010);
    float3 amberLight = float3(1.0, 0.62, 0.045);
    float3 amber = mix(amberDeep, amberLight, clamp(fp.y + 0.62, 0.0, 1.0));
    amber *= amberRib;

    float3 color = mix(base, amber, orb * 0.60);
    color = mix(color, float3(0.56, 0.11, 0.006), centers * 0.22);
    color += float3(1.0, 0.55, 0.08) * orb * (1.0 - orb) * 0.065;
    color += fineRib * 0.006 * (1.0 - orb * 0.45);

    return half4(half3(max(color, float3(0.0))), 1.0);
}

fragment half4 waterFragment(VertexOut in [[stage_in]],
                             constant float &time [[buffer(0)]],
                             constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float aspect = resolution.x / max(resolution.y, 1.0);
    float2 p = uv - 0.5;
    p.x *= aspect;
    float t = time * 0.32;

    float3 shallow = float3(0.72, 0.90, 0.90);
    float3 middle = float3(0.43, 0.77, 0.82);
    float3 deep = float3(0.22, 0.59, 0.69);
    float3 color = mix(shallow, middle, smoothstep(0.0, 0.68, uv.y));
    color = mix(color, deep, smoothstep(0.55, 1.0, uv.y) * 0.42);

    float2 patternUV = p * 8.2;
    float wavesNoise = snoise((0.3 + 0.1 * sin(t)) * 0.1 * patternUV + float2(0.0, 0.4 * t));
    float2 waveOffset = 0.30 * float2(1.0, -1.0) * wavesNoise;

    float caustic = causticNoise(patternUV + waveOffset, 2.0 * t, 1.5);
    caustic += 0.5 * causticNoise(patternUV + 2.0 * waveOffset, 1.5 * t, 2.0);
    caustic = caustic * caustic;

    float lens = fbm(p * 3.4 + float2(t * 0.035, -t * 0.025));
    float broad = smoothstep(0.25, 0.86, lens);
    float highlight = clamp(caustic * 0.006, 0.0, 0.065);
    highlight *= 0.56 + 0.44 * broad;

    float2 flow = float2(
        fbm(p * 3.0 + float2(t * 0.10, 0.0)) - 0.5,
        fbm(p * 3.0 + float2(4.3, -t * 0.08)) - 0.5
    ) * 0.34;
    float2 warped = p + flow + waveOffset * 0.035;
    float2 cellA = voronoiCell(warped * 4.0 + float2(0.0, t * 0.03), t * 0.28);
    float2 cellB = voronoiCell(warped * 5.8 + float2(1.7, t * 0.02), t * 0.34 + 2.1);
    float rimA = 1.0 - smoothstep(0.0, 0.030, cellA.y);
    float rimB = 1.0 - smoothstep(0.0, 0.018, cellB.y);
    float dome = (1.0 - smoothstep(0.02, 0.34, cellA.x)) * 0.060;
    float rimLine = rimA * 0.046 + rimB * 0.018;

    float fineCaustic = smoothstep(5.2, 13.0, caustic) * 0.070;
    fineCaustic += smoothstep(12.0, 28.0, caustic) * 0.040;
    fineCaustic *= 0.70 + 0.30 * broad;

    float poolShade = smoothstep(0.36, 0.86, fbm(p * 4.1 + float2(3.1, t * 0.04))) * 0.045;
    float surfaceGlow = smoothstep(0.78, 0.03, uv.y) * 0.055;

    color += float3(0.62, 0.93, 0.95) * dome;
    color += float3(1.0, 0.96, 0.80) * (fineCaustic + rimLine);
    color = mix(color, float3(0.88, 0.98, 0.97), highlight);
    color += float3(0.54, 0.88, 0.91) * broad * 0.040;
    color += float3(1.0, 1.0, 0.92) * surfaceGlow;
    color -= float3(0.00, 0.12, 0.15) * poolShade;

    return half4(half3(color), 1.0);
}

fragment half4 ditheringFragment(VertexOut in [[stage_in]],
                                 constant float &time [[buffer(0)]],
                                 constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float aspect = resolution.x / max(resolution.y, 1.0);
    float2 p = uv - 0.5;
    p.x *= aspect;
    float t = time * 0.18;
    p.x += 0.018 * sin(2.2 * t + 6.0 * p.y);
    p.y += 0.008 * sin(1.6 * t - 5.0 * p.x);

    float3 paper = mix(float3(0.84, 0.89, 0.55), float3(0.91, 0.93, 0.68), uv.y);
    paper += (noise(uv * 25.0) - 0.5) * 0.022;

    float plant = 0.0;
    plant += 0.92 * flowerCluster(p, float2(0.175, -0.330), 0.205, 0.16);
    plant += 0.86 * flowerCluster(p, float2(-0.200, 0.015), 0.178, -0.44);
    plant += 0.95 * flowerCluster(p, float2(-0.145, 0.350), 0.215, 0.58);
    plant += 0.78 * flowerCluster(p, float2(0.178, 0.350), 0.160, -0.24);

    plant += 0.32 * leafShape(p, float2(0.112, -0.165), 0.070, -0.70);
    plant += 0.30 * leafShape(p, float2(-0.105, 0.145), 0.078, 0.54);
    plant += 0.28 * leafShape(p, float2(-0.060, 0.245), 0.064, -0.52);

    float centerQuiet = smoothstep(0.025, 0.130, abs(p.x));
    plant *= 0.30 + 0.70 * centerQuiet;
    plant = clamp(plant, 0.0, 1.0);

    float stemLeft = 1.0 - smoothstep(0.0015, 0.0050, abs(p.x + 0.135 + 0.028 * sin(p.y * 4.0 + t)));
    stemLeft *= smoothstep(0.00, 0.06, p.y) * (1.0 - smoothstep(0.42, 0.50, p.y));
    float stemRight = 1.0 - smoothstep(0.0015, 0.0045, abs(p.x - 0.135 - 0.025 * sin(p.y * 3.6 - t)));
    stemRight *= smoothstep(-0.30, -0.22, p.y) * (1.0 - smoothstep(0.30, 0.42, p.y));
    float stem = max(stemLeft, stemRight) * centerQuiet;

    float2 pixel = floor(uv * resolution.xy / 2.0);
    float threshold = bayer4(pixel);
    float grain = noise(p * 34.0 + float2(t * 0.4, -t * 0.2));
    float density = clamp(plant * (0.45 + 0.55 * grain) + stem * 0.11, 0.0, 1.0);
    float ditheredPlant = step(threshold, density);
    float innerTone = clamp(plant * 0.78 + grain * 0.14, 0.0, 1.0);

    float3 darkLeaf = float3(0.065, 0.155, 0.035);
    float3 midLeaf = float3(0.20, 0.32, 0.085);
    float3 botanical = mix(midLeaf, darkLeaf, innerTone);
    float3 color = mix(paper, botanical, ditheredPlant * 0.90);

    return half4(half3(color), 1.0);
}

fragment half4 liquidMetalFragment(VertexOut in [[stage_in]],
                                   constant float &time [[buffer(0)]],
                                   constant float2 &resolution [[buffer(1)]]) {
    float2 uv = in.uv;
    float aspect = resolution.x / max(resolution.y, 1.0);
    float2 p = uv - 0.5;
    p.x *= aspect;
    float t = time * 0.14;

    float3 base = mix(float3(0.67, 0.67, 0.66), float3(0.88, 0.87, 0.84), uv.y);
    base += (noise(uv * 18.0) - 0.5) * 0.018;

    float2 c = float2(0.0, -0.02 + 0.010 * sin(t));
    float2 q = p - c;
    q.x += 0.050 * sin(q.y * 5.0 + t * 1.8);
    q.y += 0.022 * sin(q.x * 8.0 - t);
    float d = length(q * float2(0.78, 1.08));

    float disc = 1.0 - smoothstep(0.27, 0.40, d);
    float rim = 1.0 - smoothstep(0.006, 0.034, abs(d - 0.37));
    float innerShadow = smoothstep(0.28, 0.37, d) * (1.0 - smoothstep(0.40, 0.52, d));
    float specular = pow(max(0.0, 1.0 - length(q - float2(-0.09, -0.13)) * 3.0), 4.0);
    float darkEdge = smoothstep(0.28, 0.41, d) * disc;

    float3 silver = mix(float3(0.50, 0.50, 0.50), float3(0.94, 0.94, 0.91), clamp(q.y + 0.62, 0.0, 1.0));
    silver += float3(0.38) * sin((q.x - q.y) * 8.0 + t) * 0.10;

    float3 color = base;
    color = mix(color, silver * 0.70, innerShadow * 0.30);
    color = mix(color, silver, disc * 0.20);
    color += float3(1.0, 0.98, 0.88) * rim * 0.44;
    color += float3(0.32, 0.20, 0.07) * rim * smoothstep(0.02, 0.32, q.x + q.y) * 0.75;
    color += float3(1.0) * specular * 0.34;
    color -= float3(0.16) * darkEdge;

    return half4(half3(color), 1.0);
}

// Adapted from @paper-design/shaders 0.0.84 (Lost Coast Labs, Inc., Apache-2.0).
// https://github.com/paper-design/shaders/tree/main/packages/shaders/src/shaders
// Metal ports use Solem's procedural noise, fixed palettes and slower motion.
// See PaperShaders.txt for the upstream notice and license.
static float2 paperPosition(float2 uv, float2 resolution) {
    return (uv - 0.5) * float2(resolution.x / resolution.y, 1.0);
}

static float2 paperRotate(float2 p, float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

fragment half4 meshGradientFragment(VertexOut in [[stage_in]],
                                    constant float &time [[buffer(0)]],
                                    constant float2 &resolution [[buffer(1)]]) {
    const float3 colors[] = {
        float3(1.0, 0.60, 0.62), float3(1.0, 0.87, 0.58),
        float3(0.89, 0.70, 0.97), float3(0.59, 0.78, 0.99)
    };
    float t = 20.75 + 0.17 * time;
    float2 uv = in.uv;
    float radius = smoothstep(0.0, 1.0, length(uv - 0.5));
    for (int i = 1; i <= 2; ++i) {
        float strength = 0.21 * (1.0 - radius) / float(i);
        float y = float(i) * smoothstep(0.0, 1.0, uv.y);
        uv.x += strength * sin(t + 0.4 * y) * cos(0.2 * t + 2.4 * y);
        uv.y += strength * cos(t + 2.0 * float(i) * smoothstep(0.0, 1.0, uv.x));
    }
    uv = paperRotate(uv - 0.5, -2.7 * radius) + 0.5;

    float3 color = 0.0;
    float total = 0.0;
    for (int i = 0; i < 4; ++i) {
        float phase = float(i) * 0.37;
        float x = sin(t * (0.6 + fract(float(i) / 3.0) * 0.9) + phase);
        float y = cos(t * (0.8 + fract(float(i + 1) / 4.0)) + phase * 1.5);
        float2 center = 0.5 + 0.5 * float2(x, y);
        float weight = 1.0 / (powr(distance(uv, center), 3.5) + 0.001);
        color += colors[i] * weight;
        total += weight;
    }
    float grain = hash21(floor(in.uv * resolution)) - 0.5;
    return half4(half3(color / total + grain * 0.045), 1.0);
}

fragment half4 dotOrbitFragment(VertexOut in [[stage_in]],
                               constant float &time [[buffer(0)]],
                               constant float2 &resolution [[buffer(1)]]) {
    float2 uv = paperPosition(in.uv, resolution) * 14.0;
    float t = 0.65 * time - 10.0;
    float nearest = 1.0;
    float2 seed = 0.0;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            float2 tile = float2(x, y);
            float2 random = hash22(floor(uv) + tile);
            float2 orbit = 0.25 * cos(t + 2.0 * M_PI_F * random);
            float2 center = tile + 0.5 + paperRotate(orbit, hash21(random) + 0.1 * t);
            float d = distance(center, fract(uv));
            if (d < nearest) {
                nearest = d;
                seed = random;
            }
        }
    }
    float radius = 0.24 - 0.18 * seed.y;
    float edge = max(fwidth(nearest), 0.001);
    float dotMask = 1.0 - smoothstep(radius - edge, radius + edge, nearest);
    float3 ink = mix(float3(0.53, 0.78, 0.74), float3(0.98, 0.59, 0.40), seed.x);
    return half4(half3(mix(float3(0.99, 0.95, 0.86), ink, dotMask)), 1.0);
}

fragment half4 godRaysFragment(VertexOut in [[stage_in]],
                              constant float &time [[buffer(0)]],
                              constant float2 &resolution [[buffer(1)]]) {
    // Keep the light above the viewport, so the angular seam never crosses the timer.
    float2 p = paperPosition(in.uv, resolution) + float2(0.12, 0.59);
    float angle = atan2(p.y, p.x);
    float radius = length(p);
    float t = 0.075 * time;
    float3 color = mix(float3(0.04, 0.20, 0.29), float3(0.015, 0.05, 0.14), in.uv.y);
    for (int i = 0; i < 3; ++i) {
        float frequency = 8.0 + 5.0 * float(i);
        float a = noise(float2(angle * frequency, radius * (1.0 + 0.4 * float(i)) - 3.0 * t));
        float b = noise(float2(angle * frequency * 0.8, 1.6 * radius - 2.0 * t));
        float ray = powr(a * b, 1.45) * exp(-radius * 1.8);
        color += ray * float3(0.35, 0.62, 0.65);
    }
    color += float3(0.75, 0.88, 0.94) * exp(-radius * 6.0);
    return half4(half3(color), 1.0);
}

fragment half4 warpFragment(VertexOut in [[stage_in]],
                            constant float &time [[buffer(0)]],
                            constant float2 &resolution [[buffer(1)]]) {
    float2 uv = paperPosition(in.uv, resolution) * 2.8;
    float t = 7.375 + 0.045 * time;
    float angle = noise(uv + t) * 2.0 * M_PI_F;
    uv += 0.38 * noise(2.0 * uv - t) * float2(cos(angle), sin(angle));
    for (int i = 1; i <= 5; ++i) {
        float swirl = 0.53 / float(i);
        uv.x += swirl * cos(t + float(i) * 1.5 * uv.y);
        uv.y += swirl * cos(t + float(i) * uv.x);
    }
    float band = fract(uv.y * 1.15);
    float shape = smoothstep(0.0, 0.55, band) * (1.0 - smoothstep(0.45, 1.0, band));
    float3 color = mix(float3(0.66, 0.61, 0.96), float3(0.85, 0.82, 1.0), smoothstep(0.0, 0.55, shape));
    color = mix(color, float3(0.93, 0.99, 0.81), smoothstep(0.55, 1.0, shape));
    return half4(half3(color), 1.0);
}

fragment half4 neuroNoiseFragment(VertexOut in [[stage_in]],
                                  constant float &time [[buffer(0)]],
                                  constant float2 &resolution [[buffer(1)]]) {
    float2 uv = paperPosition(in.uv, resolution) * 1.6;
    float2 waves = 0.0;
    float2 result = 0.0;
    float scale = 8.0;
    for (int i = 0; i < 12; ++i) {
        uv = paperRotate(uv, 1.0);
        waves = paperRotate(waves, 1.0);
        float2 layer = uv * scale + float(i) + waves - 0.21 * time;
        waves += sin(layer);
        result += (0.5 + 0.5 * cos(layer)) / scale;
        scale *= 1.2;
    }
    float energy = result.x + result.y;
    float intensity = saturate(powr(1.36 * energy * energy, 3.1));
    float3 color = mix(float3(0.02, 0.075, 0.10), float3(0.10, 0.44, 0.37), intensity);
    color += float3(0.22, 0.13, 0.02) * smoothstep(0.52, 1.0, intensity);
    return half4(half3(color), 1.0);
}

fragment half4 simplexNoiseFragment(VertexOut in [[stage_in]],
                                    constant float &time [[buffer(0)]],
                                    constant float2 &resolution [[buffer(1)]]) {
    float2 uv = paperPosition(in.uv, resolution) * 2.0;
    float t = 0.12 * time;
    float shape = 0.5 + 0.25 * (snoise(uv - float2(0.0, 0.30 * t))
                              + snoise(2.0 * uv + float2(0.0, 0.32 * t)));
    float steps = saturate(shape) * 6.0;
    float edge = 0.13 + fwidth(steps);
    float level = (floor(steps) + smoothstep(0.5 - edge, 0.5 + edge, fract(steps))) / 6.0;
    float3 color = mix(float3(0.48, 0.73, 0.89), float3(0.96, 0.98, 1.0), level);
    return half4(half3(color), 1.0);
}

fragment half4 swirlFragment(VertexOut in [[stage_in]],
                             constant float &time [[buffer(0)]],
                             constant float2 &resolution [[buffer(1)]]) {
    float2 p = paperPosition(in.uv, resolution) + float2(0.09, 0.23);
    float radius = max(length(p), 0.001);
    float angle = 3.0 * atan2(p.y, p.x) + 0.23 * time;
    float twist = powr(radius, -0.48);
    float shape = 1.0 - abs(2.0 * fract(twist + angle / (2.0 * M_PI_F)) - 1.0);
    shape *= smoothstep(0.2, 0.58, 1.0 / twist);
    float3 color = mix(float3(0.07, 0.04, 0.19), float3(0.32, 0.19, 0.55), smoothstep(0.0, 0.7, shape));
    color = mix(color, float3(0.63, 0.30, 0.50), smoothstep(0.7, 1.0, shape));
    return half4(half3(color), 1.0);
}

fragment half4 metaballsFragment(VertexOut in [[stage_in]],
                                 constant float &time [[buffer(0)]],
                                 constant float2 &resolution [[buffer(1)]]) {
    float2 p = paperPosition(in.uv, resolution);
    float t = 500.68 + 0.14 * time;
    float3 color = 0.0;
    float total = 0.0;
    for (int i = 0; i < 10; ++i) {
        float index = float(i) / 10.0;
        float phase = index * 2.0 * M_PI_F;
        float motion = t * (1.0 - 0.2 * index);
        float2 center = float2(noise(float2(10.0 * phase + float(i) + motion, 0.0)),
                               noise(float2(20.0 * phase + float(i) - motion, 0.0)));
        center = (center - 0.5) * float2(0.56, 1.05);
        float shape = powr(saturate(1.0 - 0.5 * distance(p, center)), 20.0);
        float weight = smoothstep(0.0, 1.0, shape);
        color += mix(float3(1.0, 0.58, 0.52), float3(0.98, 0.82, 0.35), index) * weight;
        total += weight;
    }
    float edge = max(0.005, fwidth(total));
    float mask = smoothstep(0.4, 0.4 + edge, total);
    return half4(half3(mix(float3(1.0, 0.90, 0.86), color / max(total, 0.0001), mask)), 1.0);
}
