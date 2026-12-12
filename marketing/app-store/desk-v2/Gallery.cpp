#include "Display.hpp"
#include <ImageIO/ImageIO.h>
#include <array>
#include <filesystem>
#include <string>
using namespace solem_display;
using namespace std;
constexpr int W = 1320, H = 2868;
CGContextRef g;
CGColorSpaceRef cs;
string repo;
bool cn;
Ink black{0.095, 0.082, 0.075, 1}, white{1, 1, 1, 1};
void save() { CGContextSaveGState(g); }
void restore() { CGContextRestoreGState(g); }
void pose(double x, double y, double a = 0) {
  CGContextTranslateCTM(g, x, y);
  CGContextRotateCTM(g, a * M_PI / 180);
}
void shade(double radius, double alpha = .19) {
  CGFloat rgba[] = {.10, .055, .025, alpha};
  auto c = CGColorCreate(cs, rgba);
  CGContextSetShadowWithColor(g, CGSizeMake(0, -radius * .42), radius, c);
  CGColorRelease(c);
}
void clip(CGRect r, double radius) {
  roundedRect(g, r, radius);
  CGContextClip(g);
}
CFURLRef url(string path) {
  return CFURLCreateFromFileSystemRepresentation(
      nullptr, (const UInt8 *)path.data(), path.size(), false);
}
CGImageRef load(string name) {
  auto u = url(name);
  auto source = CGImageSourceCreateWithURL(u, nullptr);
  CFRelease(u);
  if (!source) {
    fprintf(stderr, "Missing %s\n", name.c_str());
    exit(2);
  }
  auto im = CGImageSourceCreateImageAtIndex(source, 0, nullptr);
  CFRelease(source);
  return im;
}
void paint(string name, double x, double y, double w, double radius = 0,
           CGRect crop = CGRectZero) {
  auto im = load(name);
  if (crop.size.width) {
    auto part = CGImageCreateWithImageInRect(im, crop);
    CGImageRelease(im);
    im = part;
  }
  double h = w * CGImageGetHeight(im) / CGImageGetWidth(im);
  save();
  pose(x, y + h);
  CGContextScaleCTM(g, 1, -1);
  CGRect rect = CGRectMake(0, 0, w, h);
  if (radius)
    clip(rect, radius);
  CGContextDrawImage(g, rect, im);
  restore();
  CGImageRelease(im);
}
string film(string name) {
  return repo + "/marketing/film/public/" + name + ".png";
}
string store(string name) {
  return repo + "/marketing/app-store/iPhone-6.9/" + name + ".png";
}
void orb(string name, double x, double y, double w) {
  paint(repo + "/SolemWidgets/Assets.xcassets/" + name + "Orb.imageset/" +
            name + "Orb.png",
        x - w / 2, y - w / 2, w);
}
void gradientFill(Ink a, Ink b, Ink c) {
  gradient(g, cs, CGPointMake(330, 0), CGPointMake(930, H), a, b, c);
}
void card(string file, double x, double y, double w, double h, double r,
          double angle = 0, CGRect source = CGRectZero) {
  save();
  pose(x + w / 2, y + h / 2, angle);
  save();
  shade(58, .25);
  capsule(g, CGRectMake(-w / 2, -h / 2, w, h), r, white);
  restore();
  paint(file, -w / 2, -h / 2, w, r, source);
  restore();
}
// The archive contains marketing exports. Keep the complete visible app
// viewport; let the lower edge of the device run off the canvas like the
// source.
void phone(string file, double x, double y, double width, double angle = 0) {
  save();
  pose(x, y, angle);
  double r = width * .177, h = width * 2.02;
  auto frame = CGRectMake(-width / 2 - 34, -34, width + 68, h + 90);
  save();
  shade(76, .32);
  capsule(g, frame, r + 34, black);
  restore();
  save();
  clip(frame, r + 34);
  gradient(g, cs, CGPointMake(-width / 2, -28), CGPointMake(width / 2, 180),
           {.42, .42, .43, 1}, white, {.48, .48, .49, 1});
  restore();
  capsule(g, CGRectInset(frame, 4, 4), r + 30, {.76, .76, .77, 1});
  capsule(g, CGRectInset(frame, 9, 9), r + 25, {.048, .045, .046, 1});
  paint(store(file), -width / 2, 0, width, r, CGRectMake(114, 662, 1092, 2206));
  restore();
}
void print(const char *str, double x, double y, double size, Ink col,
           double weight = .46) {
  label(g, cs, str, x, y, size, weight, cn ? -size * .023 : -size * .039, col);
}
void head(const char *a, const char *b, const char *zh1, const char *zh2,
          Ink accent, double size = 159, double top = 246) {
  print(cn ? zh1 : a, 660, top, size, black);
  print(cn ? zh2 : b, 660, top + size * 1.08, size, accent);
}
void hero() {
  paint("cover.png", 0, 0, W);
  save();
  CGContextClipToRect(g, CGRectMake(0, 0, W, 860));
  gradient(g, cs, {0, 0}, {0, 860}, {1, .97, .9, .81}, {1, .96, .875, .64},
           {1, .94, .86, 0});
  restore();
  head("A focus timer you’ll", "want on your desk.", "把手机变成", "桌面专注钟",
       {.605, .215, .014, 1}, cn ? 163 : 130, 274);
}
void themes() {
  gradientFill({1, .965, .905, 1}, {1, .892, .814, 1}, {1, .757, .682, 1});
  const int ix[] = {4,  0,  20, 14, 31, 21, 12, 5,  9,  19, 25,
                    13, 3,  30, 17, 1,  24, 15, 8,  23, 28, 7,
                    11, 22, 27, 16, 6,  10, 2,  29, 26, 18};
  save();
  pose(660, 1800, -12);
  for (int i = 0; i < 32; i++) {
    int row = i / 4, col = i % 4;
    char key[32];
    snprintf(key, sizeof(key), "tiles/%02d.png", ix[i]);
    double x = (col - 2) * 390 + 14, y = (row - 4) * 307 + 24;
    paint(key, x, y, 364, 52);
  }
  restore();
  save();
  CGContextClipToRect(g, CGRectMake(0, 0, W, 765));
  gradient(g, cs, {0, 0}, {0, 765}, {1, .968, .93, 1}, {1, .968, .93, 1},
           {1, .968, .93, 0});
  restore();
  head("32 themes for", "every mood.", "32 款主题", "随心切换",
       {.70, .11, .154, 1}, cn ? 153 : 146, 201);
  phone("04-running", 752, 1150, 914, 5.5);
}
void pace() {
  gradientFill({.93, .96, 1, 1}, {.806, .872, .988, 1}, {.624, .713, .98, 1});
  head("Set a time limit.", "Or don’t.", "定时专注", "或不限时",
       {.194, .218, .64, 1}, cn ? 158 : 145, 225);
  for (int i = -16; i <= 16; i++) {
    double len = (i % 5 == 0 ? 102 : 42);
    capsule(g, CGRectMake(656 + i * 51, 730 - len / 2, 8, len), 4,
            {.24, .3, .65, .25});
  }
  card(repo + "/marketing/app-store/desk-v2/unlimited.png", 403, 634, 514, 199, 98);
  phone("03-ruler", 660, 956, 1045);
}
void live() {
  gradientFill({.034, .05, .141, 1}, {.109, .126, .315, 1}, {.35, .42, .73, 1});
  for (int i = 0; i < 115; i++) {
    double t = i / 114.;
    CGContextBeginPath(g);
    CGContextMoveToPoint(g, -110, 1060 + t * 1750);
    CGContextAddCurveToPoint(g, 510, 1850 + t * 1100, 780, 550 + t * 900, 1470,
                             890 + t * 1360);
    stroke(g, {.91, .74 + .2 * t, .97, .23}, 2.1);
    CGContextStrokePath(g);
  }
  print(cn ? "不用解锁" : "Your timer", 660, 272, cn ? 173 : 154, white);
  print(cn ? "一眼看进度" : "at a glance.", 660, cn ? 465 : 442, cn ? 167 : 154,
        {.73, .81, 1, 1});
  print(cn ? "灵动岛" : "Dynamic Island", 660, 937, 64, white, .24);
  card(film("island"), 118, 1045, 1084, 327, 151);
  print(cn ? "锁定屏幕" : "Lock Screen", 660, 1790, 64, white, .24);
  card(film("lock"), 95, 1905, 1130, 348, 88);
}
void progress() {
  gradientFill({1, .958, .918, 1}, {1, .802, .673, 1}, {1, .637, .445, 1});
  head("See your focus", "time add up.", "这一周，", "专注了多久？",
       {.71, .223, .066, 1}, cn ? 153 : 149, 216);
  phone("05-achievements", 660, 823, 1012);
  save();
  shade(58, .22);
  capsule(g, CGRectMake(60, 1938, 1200, 1060), 76, {.984, .984, .984, 1});
  restore();
  paint(film("week"), 217, 1978, 886, 23);
}
void share() {
  gradientFill({.978, .955, 1, 1}, {.872, .836, 1, 1}, {.724, .671, .94, 1});
  head("Share your wins", "in full color.", "分享你的", "专注成果",
       {.382, .211, .651, 1}, cn ? 163 : 146, 219);
  const char *names[] = {"AmberSun",  "Water",       "SimplexNoise",
                         "Dithering", "Swirl",       "MeshGradient",
                         "DotOrbit",  "PaperTexture"};
  for (int i = 0; i < 8; i++)
    orb(names[i], 96 + i * 161, 728 + 76 * cos(i * .84), 178);
  phone("06-share", 660, 992, 978);
}
int main(int argc, char **argv) {
  if (argc != 2)
    return 2;
  repo = argv[1];
  cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  const array<void (*)(), 6> draw = {hero, themes, pace, live, progress, share};
  const char *files[] = {"01-desk", "02-themes", "03-pace",
                         "04-live", "05-week",   "06-milestones"};
  for (int locale = 0; locale < 2; locale++) {
    cn = locale;
    string dir = cn ? "zh-Hans" : "en-US";
    filesystem::create_directories(dir);
    for (int i = 0; i < 6; i++) {
      g = CGBitmapContextCreate(nullptr, W, H, 8, W * 4, cs,
                                kCGImageAlphaNoneSkipLast |
                                    kCGBitmapByteOrder32Big);
      CGContextTranslateCTM(g, 0, H);
      CGContextScaleCTM(g, 1, -1);
      CGContextSetInterpolationQuality(g, kCGInterpolationHigh);
      draw[i]();
      auto frame = CGBitmapContextCreateImage(g);
      auto u = url(dir + "/" + files[i] + ".png");
      auto dest =
          CGImageDestinationCreateWithURL(u, CFSTR("public.png"), 1, nullptr);
      CGImageDestinationAddImage(dest, frame, nullptr);
      if (!CGImageDestinationFinalize(dest))
        return 1;
      CFRelease(dest);
      CFRelease(u);
      CGImageRelease(frame);
      CGContextRelease(g);
    }
  }
  CGColorSpaceRelease(cs);
}
