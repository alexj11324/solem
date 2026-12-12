#include <metal_stdlib>
using namespace metal;
struct Quad {
  float4 p, ax, ay, style, tint, extra;
};
struct V {
  float4 pos [[position]];
  float2 uv;
};
vertex V plane(uint i [[vertex_id]], constant Quad &q [[buffer(0)]]) {
  float2 u = float2(i & 1, i >> 1);
  float3 P = q.p.xyz + (u.x - .5) * q.ax.xyz + (u.y - .5) * q.ay.xyz;
  float d = 1. - P.z / 2200.;
  return {float4(P.x / 960., -P.y / 540., 0, d), u};
}
constexpr sampler sm(coord::normalized, address::clamp_to_edge, filter::linear,
                     mip_filter::linear);
float sd(float2 p, float2 b, float r) {
  float2 l = abs(p) - b + r;
  return length(max(l, 0.)) + min(max(l.x, l.y), 0.) - r;
}
float msk(float d) { return saturate(.5 - d / max(fwidth(d), .00001)); }
float bell(float x, float s) { return exp(-x * x * s); }
// A twisted set of parallel flutes, cut in a spherical shell. Use its
// surface normal for reflections and the optical path for the amber core.
float4 jewel(float2 uv, float4 e) {
  float2 p = (uv - .5) * 2.08;
  float r = length(p);
  float aa = max(fwidth(r), .0001);
  float a = saturate(.5 + (1. - r) / aa);
  float z = sqrt(saturate(1. - r * r));
  float co = cos(e.x), si = sin(e.x);
  float2 v = float2(co * p.x + si * p.y, -si * p.x + co * p.y);
  float u = v.x + .41 * tanh(v.y * 3.1) + .18 * (1. - z) + e.y;
  float f = u * 4.76;
  float h = fract(f);
  float slope = (h - .52) * 1.55;
  float3 n = normalize(float3(v, z + .001) +
                       slope * float3(1., 1.28 * bell(v.y, 6.), .09));
  float3 N = float3(co * n.x - si * n.y, si * n.x + co * n.y, n.z);
  float3 w = reflect(float3(0, 0, -1), N);
  float phase = dot(N, normalize(float3(-.49, -.81, .28)));
  float3 lo = float3(.30, .056, .001), mid = float3(1., .47, .002),
         hi = float3(1., .93, .45);
  if (e.z == 1.) {
    lo = float3(.001, .045, .23);
    mid = float3(.0, .45, 1.);
    hi = float3(.35, .99, 1.);
  }
  if (e.z == 2.) {
    lo = float3(.13, .015, .38);
    mid = float3(.54, .15, .94);
    hi = float3(1., .72, .96);
  }
  if (e.z == 3.) {
    lo = float3(.32, .012, .079);
    mid = float3(.99, .19, .32);
    hi = float3(1., .82, .49);
  }
  if (e.z == 4.) {
    lo = float3(.0, .12, .16);
    mid = float3(.0, .72, .55);
    hi = float3(.84, 1., .44);
  }
  if (e.z == 5.) {
    lo = float3(.085, .08, .09);
    mid = float3(.52, .54, .60);
    hi = float3(1., .99, .95);
  }
  float rib = pow(h, 3.8);
  float k = .33 + .34 * phase + .18 * z + .31 * (h - .25) +
            .16 * sin(5. * v.x + 3. * v.y + e.y * 4.);
  float3 col = mix(lo, mid, smoothstep(.0, .64, k));
  col = mix(col, hi, saturate(smoothstep(.52, 1.15, k) * .94 + .30 * rib));
  // Strip softboxes, glancing rim and fine internal caustics
  float sheen = bell(w.y + .67, 88.) * smoothstep(-.4, .8, w.z);
  float edge = bell(w.x - .84, 145.) * smoothstep(-.2, .98, w.z);
  float fold = bell(h - .964, 250.) + .45 * bell(h - .895, 60.);
  col += hi * (.23 * rib + .25 * fold + .13 * bell(w.z - .15, 4.));
  col += float3(1., .97, .92) *
         (.52 * sheen + .46 * edge + .33 * fold * max(.06, z) +
          .6 * bell(r - .984, 8400.));
  col += hi * .32 * pow(1. - z, 2.);
  col *= .97 - .22 * bell(h - .043, 410.);
  col = mix(col, mid, smoothstep(.085, .55, aa * 4.76) * .75);
  return float4(col * a, a);
}
float4 glass(float2 uv, float2 dim, float rad, float4 e, texture2d<float> tex) {
  float2 p = (uv - .5) * dim;
  float d = sd(p, dim * .5, rad);
  float2 grad = normalize(float2(sd(p + float2(.2, 0), dim * .5, rad) - d,
                                 sd(p + float2(0, .2), dim * .5, rad) - d) +
                          .00001);
  float rim = exp(-abs(d) / (.063 * dim.y));
  float2 refr = (p - grad * (.168 * dim.y * rim) + p * .048);
  float3 bg = tex.sample(sm, e.xy + refr * e.zw).rgb;
  float L = dot(grad, float2(-.625, -.781));
  float b = bell(d + dim.y * .007, 1. / pow(.005 * dim.y, 2.));
  float3 c = mix(bg, float3(1.), .18 + .12 * rim);
  c += b * (.44 + .5 * abs(L)) + .17 * pow(abs(L), 5.) * rim;
  float alpha = msk(d);
  return float4(c * alpha, alpha);
}
fragment float4 surface(V v [[stage_in]], constant Quad &q [[buffer(0)]],
                        texture2d<float> tex [[texture(0)]]) {
  float2 u = v.uv;
  float2 dim = float2(q.ax.w, q.ay.w);
  int mode = int(q.style.x);
  float4 c = float4(1.);
  float2 p = (u - .5) * dim;
  if (mode == 2)
    c = jewel(u, q.extra);
  else if (mode == 3)
    c = glass(u, dim, q.style.y, q.extra, tex);
  else {
    float d = sd(p, dim * .5, q.style.y);
    if (mode == 1 || mode == 4 || mode == 8 || mode == 9) {
      c = tex.sample(sm, q.extra.xy + q.extra.zw * u);
      if (mode == 4) {
        float shine = .075 * bell(u.x + .41 * u.y - .35, 8.);
        c.rgb = c.rgb * (.77 + .23 * smoothstep(.0, .56, u.x)) + shine +
                .45 * exp(-abs(d) * .3);
      }
      if (mode == 8 && u.y > .64) {
        float a = smoothstep(-.08, .08, q.style.z * 1.24 - .12 - u.x);
        c = mix(float4(.961, .956, .938, 1.), c, a);
      }
    }
    if (mode == 6) {
      float2 r = p / dim;
      float t = max(-r.x - .29, abs(r.y) * .85 + .52 * r.x - .155);
      c *= msk(t);
    }
    if (mode == 9) {
      float t = q.style.z - 21.;
      float f = u.x + .105 * sin(4. * u.y - 5. * t) - t * .78;
      float3 spectrum = .565 + .435 * cos(float3(1.7, 3.65, 5.85) + f * 6.28);
      float k = 1. - smoothstep(.1, .32, f - 2. * t);
      c.rgb *= mix(float3(1.), spectrum, k);
    }
    c *= msk(d);
  }
  return c * q.tint * q.p.w;
}
kernel void combine(texture2d<float, access::read> frame [[texture(0)]],
                    texture2d<float, access::read_write> accum [[texture(1)]],
                    texture2d<float, access::write> output [[texture(2)]],
                    constant int2 &ix [[buffer(0)]],
                    uint2 p [[thread_position_in_grid]]) {
  float4 c = frame.read(p);
  c.rgb = pow(saturate(c.rgb), float3(1.65));
  if (ix.x > 0)
    c += accum.read(p);
  if (ix.x + 1 == ix.y) {
    float3 color = pow(c.rgb / float(ix.y), float3(1. / 1.65));
    output.write(float4(color, 1), p);
  } else
    accum.write(c, p);
}
