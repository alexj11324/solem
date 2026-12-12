// Seconds, in the 1920 × 1080 camera plane. Cut points stay on frame
// boundaries, while moving elements sample a partial shutter.
constexpr int order[] = {23, 15, 20, 30, 19, 24, 16, 12, 13, 28, 31,
                         21, 0,  25, 17, 22, 1,  2,  3,  7,  4,  8,
                         5,  27, 14, 26, 10, 11, 6,  18, 29, 9};
int look(double t) {
  return t < 9       ? 23
         : t < 10    ? 0
         : t < 10.5  ? 19
         : t < 11    ? 31
         : t < 11.25 ? 12
         : t < 11.5  ? 23
                     : 1;
}
void digits(int seconds, double x, double y, double height, float4 ink,
            double opacity = 1, bool colon = true, double arrival = 1) {
  int val[] = {seconds / 600, seconds / 60 % 10, seconds / 10 % 6,
               seconds % 10};
  double pos[] = {-1.329, -.54, .54, 1.329};
  for (int i = 0; i < 4; i++) {
    auto l = letters(to_string(val[i]), -.39, true);
    double d = 1 - out((i == 1 || i == 2) ? .02 : .11, .46, arrival);
    double h = height * (1. - d * .82);
    if (d < .999)
      box(x + pos[i] * height, y + (i < 2 ? 1 : -1) * d * height * .83,
          h * l.ratio, h, 1, l.map, 0, ink, opacity * (1. - d), full,
          (i < 2 ? 1 : -1) * d * .44);
  }
  if (colon)
    for (int i : {-1, 1})
      box(x, y + i * .264 * height, .113 * height, .113 * height, 0, nil,
          .056 * height, ink, opacity);
}
void overture(double t) {
  double settle = stepper(1.19, 1.94, t);
  double phase = -.24 + 1.8 * ease(-.38, .59, t) + 3.12 * ease(.33, 1.33, t) +
                 (.5 * kPi + kPi - 4.68) * ease(1.33, 1.8, t);
  double dist = lerp(365 + 280 * (1 - out(0, .65, t)) +
                         135 * sin(kPi * ease(.42, 1.33, t)),
                     .264 * 398, settle);
  double r =
      lerp(294 + 325 * (1 - out(-.03, .68, t)) - 134 * ease(.45, 1.22, t), 26,
           settle);
  double reframe = stepper(2.58, 3.65, t);
  double h = lerp(398, 136, reframe);
  double dim = 1 - ease(3.61, 3.98, t);
  digits(1500, 0, 0, h, white, dim, false, t - 1.74);
  for (int j = 0; j < 2; j++) {
    int s = j ? 1 : -1;
    double a = lerp(phase, 1.5 * kPi, settle) + (j ? kPi : 0);
    double z = sin(phase * 2 + .35) * .32 * (1 - settle) * s;
    orb(cos(a) * dist, sin(a) * lerp(dist, .264 * h, reframe),
        lerp(r * (1 + z), .06 * h, reframe),
        .85 * phase * (1 - settle) + .48 * s * sin(3 * t), s * t * .26, j, dim);
  }
}
void dial(double t) {
  double tilt = stepper(3.86, 5.04, t) - stepper(5.16, 6.18, t);
  double zoom = stepper(4.05, 4.98, t) - stepper(5.03, 6.12, t);
  double release = stepper(6.98, 7.96, t);
  double rot =
      -2.2 * (1 - out(2.68, 4.29, t)) +
      kPi * 2 * (ease(3.76, 6.16, t) * .71 + stepper(3.65, 6.28, t) * .29) +
      .50 * (t - 6.2) + 1.4 * release;
  double R = (380 + 326 * zoom) * (1 + 2.6 * release);
  struct Frame {
    float3 p, ax, ay;
    int i;
    double alpha;
  };
  vector<Frame> gallery;
  for (int i = 0; i < 32; i++) {
    double a = rot + i * kPi / 16;
    double at = 2.81 + i * .017;
    double show = out(at, at + .66, t);
    if (!show)
      continue;
    double open = ease(3.35 + .008 * i, 3.87 + .008 * i, t);
    double blade = lerp(.0, 1.19, open) - tilt * .65;
    double w = lerp(58, 225, open) * (1 + zoom * 1.56) * show;
    double h = lerp(12, 147, open) * (1 + zoom * .92) * show;
    auto lens = [&](float3 p) { return rz(rx(p, tilt * .94), -.27 * tilt); };
    float3 center =
        lens(rz(xyz(R + (1 - show) * 270, 0, 18 * sin(3 * a + t * 3) * tilt),
                a)) +
        xyz(0, -zoom * 496);
    float3 ax = lens(rz(xyz(w, 0), a)), ay = lens(rz(rx(xyz(0, h), blade), a));
    double pick = i == 0 ? ease(7.08, 7.64, t) : 0;
    if (pick > 0) {
      center = center * (float)(1 - pick) + xyz(0, 0, 840 * pick);
      ax = ax * (float)(1 - pick) + xyz(282 * pick, 0);
      ay = ay * (float)(1 - pick) + xyz(0, 611 * pick);
    }
    gallery.push_back({center, ax, ay, i, show});
  }
  sort(gallery.begin(), gallery.end(),
       [](Frame a, Frame b) { return a.p.z < b.p.z; });
  for (auto q : gallery) {
    if (!q.i && t >= 7.12) {
      double k = ease(7.05, 7.51, t);
      plane(q.p, q.ax, q.ay, 1, live, lerp(12, 40, k), white, q.alpha);
    } else {
      double v = ease(3.35 + q.i * .008, 3.8 + q.i * .008, t);
      double rad = std::min(10., length(q.ay) * .42);
      if (v < 1)
        plane(q.p, q.ax, q.ay, 0, nil, rad, white, q.alpha);
      if (v > 0)
        plane(q.p, q.ax, q.ay, 4, tiles.at(order[q.i]), rad, white,
              q.alpha * v);
    }
  }
  double size = out(5.62, 6.17, t) * (1 - in(6.91, 7.245, t));
  if (size > 0) {
    word("32", 0, -44 * size, 250 * size, .35);
    word("themes", 0, 102 * size, 252 * size, .24, white,
         ease(5.84, 6.09, t) * (1 - ease(7, 7.15, t)));
  }
}
void instrument(double time, double t) {
  int i = look(time);
  bool dark = i == 23 || i == 15 || i == 19 || i == 31;
  float4 ink = dark ? white : black;
  double enter = out(7.67, 7.99, t);
  double reveal = stepper(8.21, 9.04, t);
  double home = stepper(11.34, 11.83, t);
  double push = stepper(12.36, 13.22, t);
  double plunge = stepper(13.27, 13.99, t);
  double key = home * (1 - ease(12.0, 12.33, t));
  double W = lerp(456, 2310, reveal) - 1520 * home + 1250 * push +
             580 * plunge + 710 * key;
  double H = W * 3120. / 1440;
  double X = 0, Y = -.074 * W * home + .117 * W * push - .081 * W * plunge -
                    .035 * W * key;
  if (time >= 8)
    box(X, Y, W, H, 1, live, .126 * W);
  auto lens = [&](double x, double y, double w, double h, double r,
                  double alpha) {
    box(x, y, w, h, 3, live, r, white, alpha,
        vec(.5 + (x - X) / W, .5 + (y - Y) / H, 1 / W, 1 / H));
  };
  double width = .76 * W, hm = .40 * width;
  double press = ease(11.87, 12., t) * (1 - ease(12., 12.16, t));
  double run = out(12., 12.22, t);
  lens(X, Y, width, hm, .165 * width, enter);
  bool active = time >= 12.;
  int secs = time < 13 ? 1500 : 1499;
  if (dark)
    digits(secs, X, Y + width * .002, .228 * width, black, .46 * enter);
  digits(secs, X, Y, .228 * width, ink, enter);
  double y = Y + .311 * W;
  if (y < 770) {
    // The play lens compresses on the click, then widens into the running
    // control.
    double d = .144 * W * enter * (1 - press * .24);
    double morph = ease(12., 12.19, t);
    lens(X, y, lerp(d, .295 * W, morph), d, d * .499, enter);
    double tri = 1 - ease(11.99, 12.07, t);
    if (tri > 0)
      box(X + d * .03, y, d * .46 * tri, d * .46 * tri, 6, nil, 0, ink,
          enter * tri);
    if (morph > 0)
      word("Give Up", 0, y, .151 * W * morph, .30, ink, morph);
  }
  if (active) {
    word("Focus", 0, Y - .225 * W, .105 * W, .27, ink,
         run * (1 - ease(13.30, 13.59, t)));
    for (int n = 0; n < 40; n++) {
      double m = out(12 + n * .005, 12.25 + n * .005, t);
      double hh = width * .023 * m;
      if (hh > .1)
        box((n - 19.5) * width * .0187, Y + width * .15, width * .008, hh, 0,
            nil, width * .004, ink, .78 * m);
    }
  }
  double sx = X + .366 * W, sy = Y - .922 * W;
  if (sy > -680) {
    lens(sx, sy, .14 * W, .14 * W, .070 * W, enter);
    for (int v = -1; v <= 1; v++) {
      double a = sy + v * .015 * W;
      box(sx, a, .05 * W, .004 * W, 0, nil, .002 * W, ink, enter);
      box(sx + (v ? -.009 : .009) * W, a, .011 * W, .011 * W, 0, nil, .0055 * W,
          ink, enter);
    }
  }
}
void escapement(double time, double t) {
  // Blow up the 40 remaining-time marks. The last one becomes a bead.
  double elapsed = ease(13.75, 15.52, t);
  double land = out(13.75, 14.3, t);
  double fold = stepper(15.54, 15.96, t);
  double h = lerp(444, 221, land) + 75 * elapsed;
  double y = lerp(-88, -85, land);
  int secs = int(round(1499 * (1 - ease(13.75, 15.52, time))));
  if (fold < 1)
    digits(secs, 0, y - 770 * fold, h, white, 1 - fold);
  for (int i = 0; i < 40; i++) {
    double u = (39 - i) / 40.;
    double x = (i - 19.5) * lerp(35.5, 36.5, land);
    double wave = exp(-pow((u - elapsed) * 14., 2.));
    double gone = ease(u, u + .09, elapsed);
    double length = lerp(45, 105, land) * (1. - .80 * gone) + wave * 126 * land;
    double width = lerp(15.5, 21, land);
    double py = lerp(217, 271, land) - wave * 18;
    double end = ease(15.4 + .002 * i, 15.75 + .002 * i, t);
    double alpha = 1. - .83 * gone;
    if (!i) {
      x = lerp(x, 0, fold);
      py = lerp(py, 0, fold);
      width = lerp(width, 58, fold);
      length = lerp(length, 58, fold);
      alpha = 1 - ease(15.91, 16, t);
    } else
      alpha *= 1 - end;
    box(x, py, width, length, 0, nil, .5 * std::min(width, length),
        vec(1, 1 - .43 * wave, 1 - .96 * wave, 1), alpha);
  }
}
void collection(double t) {
  double hit = out(15.91, 16.41, t);
  double train = stepper(16.28, 17.62, t);
  double show = stepper(17.68, 18.32, t);
  double hide = stepper(19.45, 20.02, t);
  double h = 888 * (1 - .76 * hide);
  double cy = -.28 * h * (1 - show) - 900 * hide;
  // Match the two rows of five to the exact positions on the share card.
  // A wipe exposes each printed token only after its moving counterpart lands.
  if (show > .01) {
    double reveal = lin(17.98, 18.43, t);
    box(0, cy, .8 * h, h, 8, card, .039 * h, white, show,
        vec(47. / 828, 457. / 1792, 734. / 828, 917. / 1792), 0, reveal);
  }
  const int hues[] = {0, 3, 4, 1, 1, 2, 0, 5, 0, 0};
  for (int i = 0; i < 10; i++) {
    double v = lin(16.32, 17.52, t);
    double spawn = i == 0 ? hit : out(16.33 + .115 * i, 16.65 + .115 * i, t);
    if (spawn <= 0)
      continue;
    double j = i % 5;
    double snap = stepper(17.53, 18.19, t);
    double close = ease(18.10 + .055 * j, 18.20 + .055 * j, t);
    double step = lerp(698, 342, train);
    double x = (j - 2 * train) * step;
    double y = (i < 5 ? -1 : 1) * train * 202;
    if (i >= 5)
      y += 500 * (1 - spawn);
    double a = sin(kPi * v) * -.32;
    double xx = x * cos(a) - y * sin(a), yy = y * cos(a) + x * sin(a);
    double r = lerp(317, 140, train) * spawn;
    xx = lerp(xx, (j - 2) * .137 * h, snap);
    yy = lerp(yy, cy + (i / 5 ? .35 : .216) * h, snap);
    r = lerp(r, h * .056, snap);
    orb(xx, yy, r, (1 - snap) * (.25 * sin(t * 4 + i) - 1.3 * (1 - train)),
        (1 - snap) * (.19 * t + .37 * i), hues[i], 1 - close);
  }
}
void typeEnd(double t) {
  double a = out(19.74, 20.10, t), b = out(20.33, 20.68, t),
         c = out(20.76, 21.10, t);
  double outtro = stepper(21.56, 22.12, t);
  double scale = (1. - .14 * b - .16 * c);
  double start = (-313. - 110 * b - 493 * c) * scale;
  auto kinetic = [&](string text, double position, double w, double enter,
                     double delay, double shift) {
    double leave = stepper(21.54 + delay, 21.91 + delay, t);
    double x = (start + position * scale) * (1. - .04 * leave);
    double y = shift * scale + 210 * (1 - enter) - 72 * sin(leave * kPi);
    double width = w * scale * (1 - leave);
    if (width <= 0 || enter == 0)
      return;
    auto type = letters(text, .31);
    double height = width / type.ratio;
    plane(xyz(x, y), xyz(width, 0),
          rx(xyz(0, height), 1.42 * (1 - enter) - leave * 1.4),
          text == "color" ? 9 : 1, type.map, 0, white, enter * (1 - leave),
          full, t);
  };
  kinetic("Focus", 313, 626, a, .15, 0);
  kinetic("in", 760, 158, b, .10, 0);
  kinetic("full", 1058, 302, c, .05, 0);
  kinetic("color", 1519, 498, out(20.87, 21.18, t), 0., 0);
  double x = lerp(start + 1815 * scale, 0, outtro);
  double y = lerp(66 * scale, 0, outtro) - 115 * sin(kPi * outtro);
  double pop = out(21.10, 21.38, t);
  double size = lerp(15 * pop, 109, outtro);
  double mark = stepper(21.94, 22.24, t);
  double q = out(22.16, 22.57, t);
  double ix = x - 329 * q;
  if (size > 0)
    orb(ix, y, size, .23 * (1 - mark), t * .28, 0, 1 - ease(.64, .97, mark));
  box(ix, y, 218 + 62 * mark, 218 + 62 * mark, 1, icon, 109 - 46 * mark, white,
      mark);
  word("Solem", ix + 245 + 221 * q, 0, 545 * q, .36, white, q);
}
void sequence(double time, double t) {
  if (time < 4)
    overture(t);
  if (time >= 2.7 && time < 8)
    dial(t);
  if (time >= 7.6 && time < 13.75)
    instrument(time, t);
  if (time >= 13.75 && time < 16.12)
    escapement(time, t);
  if (time >= 15.9 && time < 20.08)
    collection(t);
  if (time >= 19.75)
    typeEnd(t);
}
