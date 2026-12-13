#include <metal_stdlib>
using namespace metal;

struct MedalVertex {
    float4 positionAndFace;
    float4 normal;
};

struct MedalUniforms {
    float4 rotation;
    float4 viewport;
    float4 tint;
};

struct MedalVaryings {
    float4 position [[position]];
    float3 viewPosition;
    float3 normal;
    float2 uv;
    float face [[flat]];
};

constant float medalCameraDistance = 8.0;
constant uint medalGridWidth = 193;
constexpr sampler medalArtworkSampler(coord::normalized, address::clamp_to_edge,
                                        filter::linear, mip_filter::linear);

static float medalRidge(texture2d<half> relief, float2 uv) {
    return smoothstep(0.05, 0.98, float(relief.sample(medalArtworkSampler, uv, level(2.0)).a));
}

static float3 rotateMedal(float3 point, float4 rotation) {
    float3 yawed = float3(
        rotation.y * point.x + rotation.x * point.z,
        point.y,
        rotation.y * point.z - rotation.x * point.x
    );
    return float3(
        yawed.x,
        rotation.w * yawed.y - rotation.z * yawed.z,
        rotation.z * yawed.y + rotation.w * yawed.z
    );
}

vertex MedalVaryings solemMedalVertex(
    uint index [[vertex_id]],
    const device MedalVertex *mesh [[buffer(0)]],
    constant MedalUniforms &uniforms [[buffer(1)]],
    texture2d<half> front [[texture(0)]],
    texture2d<half> back [[texture(1)]],
    texture2d<half> relief [[texture(2)]]
) {
    float face = uniforms.viewport.w;
    float3 point;
    float3 normal;
    float2 uv = 0.0;
    if (face == 0.0) {
        MedalVertex sampleVertex = mesh[index];
        point = sampleVertex.positionAndFace.xyz;
        normal = sampleVertex.normal.xyz;
    } else {
        uv = float2(index % medalGridWidth, index / medalGridWidth) / float(medalGridWidth - 1);
        float2 facePoint = float2(2.0 * uv.x - 1.0, 1.0 - 2.0 * uv.y);
        float crown = face > 0.0 ? 0.052 : 0.135;
        float curve = saturate(1.0 - dot(facePoint, facePoint));
        float rise = crown * curve * curve;
        if (face > 0.0 && uniforms.tint.a > 0.0) {
            rise += 0.016 * medalRidge(relief, uv);
        }
        // Bring the relief down to the wall where the original silhouette ends.
        float2 outerUV = (uv - 0.5) * 1.026 + 0.5;
        float edge = face > 0.0 ? front.sample(medalArtworkSampler, outerUV, level(3.0)).a
                               : back.sample(medalArtworkSampler, outerUV, level(3.0)).a;
        rise *= smoothstep(0.1, 0.95, edge);
        point = float3(facePoint.x * face, facePoint.y, face * (uniforms.viewport.z + rise));
        float2 slope = -4.0 * crown * curve * facePoint;
        normal = normalize(float3(-slope.x * face, -slope.y, face));
    }
    float3 rotated = rotateMedal(point, uniforms.rotation);
    float perspective = (medalCameraDistance - rotated.z) / (medalCameraDistance - uniforms.viewport.z);

    MedalVaryings output;
    output.position = float4(rotated.xy * uniforms.viewport.xy, 0.5 * perspective - 0.25 * rotated.z, perspective);
    output.viewPosition = rotated;
    output.normal = rotateMedal(normal, uniforms.rotation);
    output.face = face;
    output.uv = uv;
    return output;
}

fragment half4 solemMedalFragment(
    MedalVaryings input [[stage_in]],
    constant MedalUniforms &uniforms [[buffer(0)]],
    texture2d<half> front [[texture(0)]],
    texture2d<half> back [[texture(1)]],
    texture2d<half> relief [[texture(2)]]
) {
    float3 normal = normalize(input.normal);
    float3 view = normalize(float3(0.0, 0.0, medalCameraDistance) - input.viewPosition);
    if (input.face != 0.0) {
        if (dot(normal, view) <= 0.0) {
            discard_fragment();
        }
        half4 artwork = input.face > 0.0 ? front.sample(medalArtworkSampler, input.uv)
                                        : back.sample(medalArtworkSampler, input.uv);
        if (artwork.a == 0.0h) {
            discard_fragment();
        }

        float incidence = saturate(dot(normal, view));
        float3 softbox = normalize(float3(-0.44, 0.50, 0.75));
        float3 halfway = normalize(softbox + view);
        if (input.face < 0.0) {
            // Light the inscription evenly at rest. Sweep one broad reflection across the shell on rotation.
            float3 axis = rotateMedal(float3(0, 0, -1), uniforms.rotation);
            float sweep = dot(axis.xy, (input.uv - 0.5) * float2(-2.0, 2.0));
            float panel = smoothstep(-0.36, 0.42, sweep + 0.82 * axis.z - 0.32);
            float sheen = 0.09 * pow(saturate(dot(normal, halfway)), 12.0);
            float shade = 0.24 * smoothstep(0.46, 1.0, input.uv.y) * saturate(axis.z);
            float exposure = 0.22 + 0.74 * panel + sheen - shade;
            return half4(min(artwork.rgb * half(exposure), half3(artwork.a)), artwork.a);
        }

        float metal = 0.0;
        float contactShadow = 0.0;
        float3 litNormal = normal;
        if (input.face > 0.0 && uniforms.tint.a > 0.0) {
            const float step = 0.004;
            const float2 dx(step, 0.0);
            const float2 dy(0.0, step);
            float left = medalRidge(relief, input.uv - dx);
            float right = medalRidge(relief, input.uv + dx);
            float top = medalRidge(relief, input.uv - dy);
            float bottom = medalRidge(relief, input.uv + dy);
            metal = medalRidge(relief, input.uv);
            float underRidge = medalRidge(relief, input.uv - float2(0.008, 0.010));
            contactShadow = saturate(max(max(max(left, right), max(top, bottom)), underRidge * 0.75) - metal);
            float3 bevel = rotateMedal(float3(left - right, bottom - top, 0.0), uniforms.rotation);
            litNormal = normalize(normal + 1.05 * bevel);
        }

        float3 strip = normalize(float3(0.68, 0.15, 0.72));
        float diffuse = 0.89 + 0.13 * saturate(dot(normal, softbox));
        diffuse += 0.30 * metal * (dot(litNormal, softbox) - dot(normal, softbox));
        diffuse -= 0.30 * contactShadow;
        float gloss = 0.18 * pow(saturate(dot(normal, halfway)), 9.0);
        gloss += metal * (0.52 * pow(saturate(dot(litNormal, halfway)), 24.0)
                        + 0.19 * pow(saturate(dot(litNormal, normalize(strip + view))), 34.0));
        gloss += 0.12 * pow(1.0 - incidence, 3.0);
        float3 rgb = saturate(float3(artwork.rgb) * diffuse / float(artwork.a));
        rgb = mix(rgb, float3(1.0, 0.98, 0.95), saturate(gloss) * (1.0 - contactShadow));
        return half4(half3(rgb * float(artwork.a)), artwork.a);
    }

    float3 key = normalize(float3(-0.64, 0.58, 0.51));
    float3 fill = normalize(float3(0.71, -0.42, 0.34));
    float diffuse = 0.49 + 0.25 * saturate(dot(normal, key)) + 0.17 * saturate(dot(normal, fill));
    float highlight = 0.30 * pow(saturate(dot(normal, normalize(key + view))), 18.0)
                    + 0.12 * pow(saturate(dot(normal, normalize(fill + view))), 9.0);
    float3 base = mix(float3(0.67, 0.64, 0.60), uniforms.tint.rgb, 0.73);
    return half4(half3(saturate(base * diffuse + highlight)), 1.0h);
}
