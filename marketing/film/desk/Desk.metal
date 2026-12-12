
struct View {
  float t, x, y, z, tx, ty, tz, span, roll, aperture, theme, quality;
};
float hash21(float2 p) {
  float3 q = fract(p.xyx * float3(.1031, .1030, .0973));
  q += dot(q, q.yzx + 33.33);
  return fract((q.x + q.y) * q.z);
}
float noise2(float2 p) {
  float2 i = floor(p), u = fract(p);
  u = u * u * (3. - 2. * u);
  return mix(mix(hash21(i), hash21(i + float2(1, 0)), u.x),
             mix(hash21(i + float2(0, 1)), hash21(i + 1.), u.x), u.y);
}
float rect(float2 p, float2 b, float r) {
  float2 q = abs(p) - b + r;
  return min(max(q.x, q.y), 0.f) + length(max(q, 0.f)) - r;
}
float slab(float d, float z, float r) {
  float2 v = float2(d, z) + r;
  return min(max(v.x, v.y), 0.f) + length(max(v, 0.f)) - r;
}
float2 nearer(float2 a, float2 b) { return a.x < b.x ? a : b; }
float2 scene(float3 p) {
  float2 h = float2(p.y, 1);
  float3 q = p - float3(0, 9.4, 0);
  float edge = rect(q.xy, float2(3.71, 7.75), 1.24);
  h = nearer(h, float2(slab(edge, abs(q.z + .40) - .40, .105), 2));
  h = nearer(h, float2(slab(edge + .115, abs(q.z + .018) - .065, .05), 3));
  // Titanium side keys, magnetic dock and softly bevelled foot.
  float k = min(abs(q.y - 2.25) - .67, abs(q.y - .63) - .67);
  h = nearer(h,
             float2(slab(rect(float2(q.z + .39, q.y), float2(.155, 1.05), .14),
                         abs(q.x - 3.695) - .085, .045),
                    2));
  h = nearer(
      h,
      float2(slab(max(k, abs(q.z + .39) - .15), abs(q.x + 3.7) - .08, .06), 2));
  h = nearer(h,
             float2(slab(rect(p.xz + float2(0, 1.45), float2(4.48, 3.45), 1.24),
                         abs(p.y - .28) - .26, .105),
                    2));
  h = nearer(h,
             float2(slab(rect(p.xz + float2(0, 1.33), float2(1.47, .42), .22),
                         abs(p.y - 4.65) - 4.42, .11),
                    2));
  h = nearer(h,
             float2(slab(length(q.xy) - 2.85, abs(q.z + 1.13) - .35, .13), 2));
  h = nearer(h, props(p));
  return h;
}
float3 normalAt(float3 p) {
  float2 e = float2(.004, -.004);
  return normalize(e.xyy * scene(p + e.xyy).x + e.yyx * scene(p + e.yyx).x +
                   e.yxy * scene(p + e.yxy).x + e.xxx * scene(p + e.xxx).x);
}
float3 lightColor(float theme) {
  return theme < .5    ? float3(1, .84, .61)
         : theme < 1.5 ? float3(.8, .92, 1)
         : theme < 2.5 ? float3(1, .49, .27)
                       : float3(.62, .36, 1);
}
float3 wall(float3 p, float theme, float t) {
  float3 base = theme < .5    ? float3(.92, .835, .695)
                : theme < 1.5 ? float3(.60, .78, .92)
                : theme < 2.5 ? float3(.62, .36, .38)
                              : float3(.074, .056, .151);
  float strip = p.y - .57 * p.x - .8 * sin(t * .35);
  float sun = smoothstep(-.45, .45, sin(strip * .68)) * .34 + .66;
  float window = smoothstep(-3., 1., -p.x - 8.);
  float3 c =
      base * (.48 + .52 * sun) + window * lightColor(theme) * (.11 + .13 * sun);
  if (theme > 2.5)
    c += float3(.76, .18, .14) * exp(-length(p.xy - float2(-13, 9)) * .105) +
         float3(.05, .14, .96) * exp(-length(p.xy - float2(13, 13)) * .1);
  return c;
}
float3 trace(float3 o, float3 d, constant View &c, texture2d<float> bg,
             texture2d<float> hud) {
  constexpr sampler s(coord::normalized, address::clamp_to_edge,
                      filter::linear);
  float theme = c.theme;
  float3 p = o;
  float id = -1;
  float dist = 0;
  for (int i = 0; i < 100; i++) {
    float2 h = scene(p);
    if (h.x < .0025) {
      id = h.y;
      break;
    }
    dist += h.x;
    p = o + d * dist;
    if (p.z < -26 || dist > 100)
      break;
  }
  if (id < 0)
    return wall(o + d * ((-26 - o.z) / d.z), theme, c.t);
  float3 n = id == 1 ? float3(0, 1, 0) : normalAt(p);
  float3 r = reflect(d, n);
  float3 sun = normalize(float3(-.86, .85, .51));
  float3 warm = lightColor(theme);
  float3 albedo = float3(.93, .89, .79);
  float3 cool = theme < 1.5   ? float3(.81, .87, 1.)
                : theme < 2.5 ? float3(.53, .56, .79)
                              : float3(.26, .33, .65);
  float diffuse = max(0.f, dot(n, sun));
  float line = p.z * .73 + p.x * .44 + p.y * .37 + c.t * .15;
  float blinds = .62 + .38 * smoothstep(-.55, .64, sin(line * .86));
  float3 light =
      cool * (.41 + .26 * n.y) + warm * (.15 + diffuse * .98 * blinds);
  if (id == 3) {
    float2 q = p.xy - float2(0, 9.4);
    float2 uv = float2(q.x / 6.98 + .5, .5 - q.y / 15.12);
    float a = 1. - smoothstep(-.011, .011, rect(q, float2(3.49, 7.56), 1.055));
    float4 face = hud.sample(s, uv);
    float3 pix = face.rgb + (1. - face.a) * bg.sample(s, uv).rgb;
    float shine = .013 + .16 * pow(1. - max(0.f, dot(-d, n)), 3.f) +
                  .029 * smoothstep(.55, .57, uv.x * .52 + uv.y);
    return mix(float3(.021), pix, a) + shine * warm;
  }
  if (id == 2) {
    float band = sin(r.x * 6. + r.z * 3.1);
    float3 silver = mix(float3(.27, .27, .30), float3(.96, .97, 1),
                        smoothstep(-.65, .45, band));
    silver += .25 * pow(abs(r.y), 12.f) + .5 * pow(max(0.f, dot(r, sun)), 35.f);
    albedo = mix(silver, float3(.81, .82, .84), .22);
    light = .5 * light + .49 * (cool + warm) * .5;
  }
  if (id == 1) {
    float2 wood = p.xz * float2(.24, 4.2);
    wood.y += noise2(p.xz * .33) * 2. + sin(p.x * .75);
    float grain = .05 * noise2(wood) + .025 * noise2(wood * 4.8);
    albedo = (theme < .5    ? float3(.82, .674, .49)
              : theme < 1.5 ? float3(.73, .79, .81)
              : theme < 2.5 ? float3(.63, .433, .336)
                            : float3(.22, .20, .32)) +
             grain;
  }
  if (id == 11)
    albedo = float3(.15, .065, .027);
  if (id == 12)
    albedo = float3(.75, .77, .77);
  if (id == 13)
    albedo = float3(.97, .96, .92);
  if (id == 14)
    albedo = float3(.42, .48, .54);
  if (id == 15 || id == 19)
    albedo = float3(.99, .394, .098);
  if (id == 16)
    albedo = float3(.95, .91, .8) * (.95 + .05 * sin(p.y * 74.));
  if (id == 17)
    albedo = float3(.32, .43, .78);
  if (id == 18)
    albedo = float3(.93, .785, .6);
  float occ = 1.;
  for (int i = 1; i <= 4; i++) {
    float rad = .09 * float(i * i);
    occ -= max(0.f, rad - scene(p + n * rad).x) * .18 / rad;
  }
  float penumbra = 1.;
  float step = .06;
  for (int j = 0; j < 18; j++) {
    float gap = scene(p + n * .012 + sun * step).x;
    penumbra = min(penumbra, 6. * gap / step);
    step += max(.04f, gap);
    if (gap < .004 || step > 24.)
      break;
  }
  float spec = pow(max(dot(sun, r), 0.f), id == 10 || id == 11 ? 64.f : 24.f);
  if (id == 2 && n.y > .96)
    albedo = float3(.78, .78, .79);
  float3 color = (albedo * light + spec * warm * .27) *
                 (.64 + .36 * saturate(penumbra)) * saturate(occ);
  if (id == 1)
    color *=
        1. - .25 * exp(-length((p.xz + float2(0, 1.3)) * float2(.17, .23)));
  if (theme > 2.5)
    color += float3(.035, .09, .23) * max(0.f, n.x) +
             float3(.25, .05, .038) * max(0.f, -n.x);
  return color;
}
kernel void
desk(constant View &c [[buffer(0)]], device uchar4 *out [[buffer(1)]],
     texture2d<float> bg [[texture(0)]], texture2d<float> hud [[texture(1)]],
     uint2 xy [[thread_position_in_grid]], uint2 size [[threads_per_grid]]) {
  float3 eye = float3(c.x, c.y, c.z), target = float3(c.tx, c.ty, c.tz);
  float3 look = normalize(target - eye),
         right = normalize(cross(look, float3(sin(c.roll), cos(c.roll), 0))),
         up = cross(right, look);
  float3 color = 0;
  float2 seed = float2(xy);
  for (int i = 0; i < int(c.quality); i++) {
    float2 j = float2(hash21(seed + i * 12.3), hash21(seed.yx + i * 55.8));
    float2 p = (seed + j - .5 * float2(size)) / float(size.x);
    float ang = 6.28318 * (float(i) + hash21(seed + 3.)) / c.quality;
    float3 origin = eye + c.aperture * .65 * sqrt(hash21(seed + i + 17.)) *
                              (cos(ang) * right + sin(ang) * up);
    color += trace(
        origin, normalize(target + c.span * (right * p.x - up * p.y) - origin),
        c, bg, hud);
  }
  color = color / c.quality + (hash21(seed + 13.) - .5) * .011;
  out[xy.y * size.x + xy.x] = uchar4(uchar3(255. * saturate(color)), 255);
}
