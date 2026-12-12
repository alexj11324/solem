#pragma once

#include <CoreGraphics/CoreGraphics.h>
#include <CoreText/CoreText.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>

namespace solem_display {

struct Ink {
  CGFloat red, green, blue, alpha;
};

inline void fill(CGContextRef ctx, Ink ink) {
  CGContextSetRGBFillColor(ctx, ink.red, ink.green, ink.blue, ink.alpha);
}

inline void stroke(CGContextRef ctx, Ink ink, CGFloat width) {
  CGContextSetRGBStrokeColor(ctx, ink.red, ink.green, ink.blue, ink.alpha);
  CGContextSetLineWidth(ctx, width);
}

inline void roundedRect(CGContextRef ctx, CGRect box, CGFloat radius) {
  CGPathRef path = CGPathCreateWithRoundedRect(box, radius, radius, nullptr);
  CGContextAddPath(ctx, path);
  CGPathRelease(path);
}

inline void capsule(CGContextRef ctx, CGRect box, CGFloat radius, Ink ink) {
  fill(ctx, ink);
  roundedRect(ctx, box, radius);
  CGContextFillPath(ctx);
}

inline void gradient(CGContextRef ctx, CGColorSpaceRef space, CGPoint from,
                     CGPoint to, Ink first, Ink middle, Ink last) {
  const CGFloat stops[] = {0.0, 0.49, 1.0};
  const CGFloat colors[] = {
      first.red,  first.green,  first.blue,  first.alpha,
      middle.red, middle.green, middle.blue, middle.alpha,
      last.red,   last.green,   last.blue,   last.alpha,
  };
  CGGradientRef band =
      CGGradientCreateWithColorComponents(space, colors, stops, 3);
  CGContextDrawLinearGradient(ctx, band, from, to,
                              kCGGradientDrawsBeforeStartLocation |
                                  kCGGradientDrawsAfterEndLocation);
  CGGradientRelease(band);
}

inline void glass(CGContextRef ctx, CGColorSpaceRef space, CGRect box,
                  CGFloat radius, bool dark, bool pressed = false) {
  const CGFloat left = CGRectGetMinX(box), right = CGRectGetMaxX(box);
  const CGFloat top = CGRectGetMinY(box), bottom = CGRectGetMaxY(box);
  const CGFloat width = CGRectGetWidth(box);
  const CGFloat tint = pressed ? 0.20 : 0.0;
  capsule(ctx, CGRectOffset(CGRectInset(box, -1.4, -1.3), 0, 2.2), radius + 1,
          dark ? Ink{0.015, 0.01, 0.04, 0.24} : Ink{0.20, 0.10, 0.12, 0.09});

  CGContextSaveGState(ctx);
  roundedRect(ctx, box, radius);
  CGContextClip(ctx);
  gradient(ctx, space, CGPointMake(left + width * 0.17, top),
           CGPointMake(right, bottom),
           dark ? Ink{0.18, 0.13, 0.27, 0.64 + tint}
                : Ink{1, 0.985, 0.97, 0.75 + tint},
           dark ? Ink{0.075, 0.055, 0.13, 0.50 + tint}
                : Ink{1, 0.985, 0.98, 0.44 + tint},
           dark ? Ink{0.16, 0.10, 0.245, 0.58 + tint}
                : Ink{1, 0.995, 1, 0.60 + tint});

  CGContextRestoreGState(ctx);

  CGContextSaveGState(ctx);
  roundedRect(ctx, CGRectInset(box, 0.8, 0.8), radius - 0.8);
  CGContextSetLineWidth(ctx, 1.6);
  CGContextReplacePathWithStrokedPath(ctx);
  CGContextClip(ctx);
  gradient(ctx, space, CGPointMake(left, top), CGPointMake(right, bottom),
           dark ? Ink{0.96, 0.91, 1, 0.52} : Ink{1, 1, 1, 0.98},
           Ink{1, 1, 1, 0.12},
           dark ? Ink{0.89, 0.78, 1, 0.34} : Ink{1, 1, 1, 0.84});
  CGContextRestoreGState(ctx);

  // A curved reflection at the grazing edge fades before reaching the numerals.
  const CGFloat gleam = std::min<CGFloat>(7.0, width * 0.08);
  CGContextSaveGState(ctx);
  roundedRect(ctx, CGRectInset(box, 2.4, 2.4), radius - 2.4);
  CGContextSetLineWidth(ctx, gleam);
  CGContextReplacePathWithStrokedPath(ctx);
  CGContextClip(ctx);
  gradient(ctx, space, CGPointMake(left, top - 1),
           CGPointMake(right, bottom + 1), Ink{1, 1, 1, dark ? 0.16 : 0.42},
           Ink{1, 1, 1, 0.0}, Ink{1, 1, 1, dark ? 0.10 : 0.24});
  CGContextRestoreGState(ctx);
}

inline CTFontRef font(CGFloat size, CGFloat weight, bool evenDigits) {
  CTFontRef system =
      CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, size, nullptr);
  CTFontDescriptorRef base = CTFontCopyFontDescriptor(system);
  CFNumberRef weightValue =
      CFNumberCreate(nullptr, kCFNumberCGFloatType, &weight);
  const void *traitKeys[] = {kCTFontWeightTrait};
  const void *traitValues[] = {weightValue};
  CFDictionaryRef traits = CFDictionaryCreate(nullptr, traitKeys, traitValues,
                                              1, &kCFTypeDictionaryKeyCallBacks,
                                              &kCFTypeDictionaryValueCallBacks);

  const int numberSpacing = 6;
  const int tabular = 0;
  CFNumberRef type = CFNumberCreate(nullptr, kCFNumberIntType, &numberSpacing);
  CFNumberRef selector = CFNumberCreate(nullptr, kCFNumberIntType, &tabular);
  const void *featureKeys[] = {kCTFontFeatureTypeIdentifierKey,
                               kCTFontFeatureSelectorIdentifierKey};
  const void *featureValues[] = {type, selector};
  CFDictionaryRef feature = CFDictionaryCreate(
      nullptr, featureKeys, featureValues, 2, &kCFTypeDictionaryKeyCallBacks,
      &kCFTypeDictionaryValueCallBacks);
  const void *features[] = {feature};
  CFArrayRef featureSettings =
      CFArrayCreate(nullptr, features, 1, &kCFTypeArrayCallBacks);
  const void *fontKeys[] = {kCTFontTraitsAttribute,
                            kCTFontFeatureSettingsAttribute};
  const void *fontValues[] = {traits, featureSettings};
  CFDictionaryRef attributes = CFDictionaryCreate(
      nullptr, fontKeys, fontValues, evenDigits ? 2 : 1,
      &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  CTFontDescriptorRef descriptor =
      CTFontDescriptorCreateCopyWithAttributes(base, attributes);
  CTFontRef result = CTFontCreateWithFontDescriptor(descriptor, size, nullptr);

  CFRelease(descriptor);
  CFRelease(attributes);
  CFRelease(featureSettings);
  CFRelease(feature);
  CFRelease(selector);
  CFRelease(type);
  CFRelease(traits);
  CFRelease(weightValue);
  CFRelease(base);
  CFRelease(system);
  return result;
}

inline void label(CGContextRef ctx, CGColorSpaceRef space, const char *content,
                  CGFloat x, CGFloat y, CGFloat size, CGFloat weight,
                  CGFloat tracking, Ink ink, bool centered = true,
                  bool evenDigits = false) {
  CFStringRef string =
      CFStringCreateWithCString(nullptr, content, kCFStringEncodingUTF8);
  CTFontRef sf = font(size, weight, evenDigits);
  const CGFloat components[] = {ink.red, ink.green, ink.blue, ink.alpha};
  CGColorRef color = CGColorCreate(space, components);
  CFNumberRef kern = CFNumberCreate(nullptr, kCFNumberCGFloatType, &tracking);
  const void *keys[] = {kCTFontAttributeName, kCTForegroundColorAttributeName,
                        kCTKernAttributeName};
  const void *values[] = {sf, color, kern};
  CFDictionaryRef attributes = CFDictionaryCreate(
      nullptr, keys, values, 3, &kCFTypeDictionaryKeyCallBacks,
      &kCFTypeDictionaryValueCallBacks);
  CFAttributedStringRef attributed =
      CFAttributedStringCreate(nullptr, string, attributes);
  CTLineRef line = CTLineCreateWithAttributedString(attributed);
  const CGRect bounds =
      CTLineGetBoundsWithOptions(line, kCTLineBoundsUseGlyphPathBounds);
  const CGFloat lineWidth =
      CTLineGetTypographicBounds(line, nullptr, nullptr, nullptr);

  CGContextSaveGState(ctx);
  CGContextTranslateCTM(ctx, centered ? x - lineWidth * 0.5 : x,
                        y + CGRectGetMidY(bounds));
  CGContextScaleCTM(ctx, 1, -1);
  CGContextSetTextMatrix(ctx, CGAffineTransformIdentity);
  CGContextSetTextPosition(ctx, 0, 0);
  CTLineDraw(line, ctx);
  CGContextRestoreGState(ctx);

  CFRelease(line);
  CFRelease(attributed);
  CFRelease(attributes);
  CFRelease(kern);
  CGColorRelease(color);
  CFRelease(sf);
  CFRelease(string);
}

inline void status(CGContextRef ctx, CGColorSpaceRef space, int minute,
                   Ink ink) {
  char clock[8];
  std::snprintf(clock, sizeof(clock), "9:%02d", minute);
  label(ctx, space, clock, 79, 47, 24, 0.31, -0.2, ink, false, true);

  capsule(ctx, CGRectMake(222.5, 18, 189, 55), 27.5, {0.012, 0.011, 0.016, 1});
  CGContextSaveGState(ctx);
  CGContextAddEllipseInRect(ctx, CGRectMake(381, 32, 27, 27));
  CGContextClip(ctx);
  gradient(ctx, space, CGPointMake(389, 34), CGPointMake(402, 59),
           {0.085, 0.09, 0.13, 0.9}, {0.019, 0.019, 0.035, 0.9},
           {0.06, 0.055, 0.105, 0.8});
  CGContextRestoreGState(ctx);
  fill(ctx, {0.024, 0.024, 0.043, 1});
  CGContextFillEllipseInRect(ctx, CGRectMake(389, 40, 11, 11));
  fill(ctx, {0.10, 0.13, 0.24, 0.7});
  CGContextFillEllipseInRect(ctx, CGRectMake(392, 42, 4, 3));

  for (int i = 0; i < 4; ++i) {
    const CGFloat height = 6 + i * 4;
    capsule(ctx, CGRectMake(469 + i * 7, 57 - height, 5, height), 1.8, ink);
  }

  stroke(ctx, ink, 3.35);
  CGContextSetLineCap(ctx, kCGLineCapRound);
  CGContextMoveToPoint(ctx, 502, 45);
  CGContextAddQuadCurveToPoint(ctx, 515, 33, 528, 45);
  CGContextMoveToPoint(ctx, 506.5, 49.5);
  CGContextAddQuadCurveToPoint(ctx, 515, 42, 523.5, 49.5);
  CGContextMoveToPoint(ctx, 511, 54);
  CGContextAddQuadCurveToPoint(ctx, 515, 50.5, 519, 54);
  CGContextStrokePath(ctx);
  fill(ctx, ink);
  CGContextFillEllipseInRect(ctx, CGRectMake(513.4, 55, 3.2, 3.2));

  stroke(ctx, {ink.red, ink.green, ink.blue, ink.alpha * 0.65}, 1.8);
  roundedRect(ctx, CGRectMake(539, 40, 31, 16), 4.3);
  CGContextStrokePath(ctx);
  capsule(ctx, CGRectMake(542, 43, 25, 10), 2.4, ink);
  capsule(ctx, CGRectMake(572, 45, 2.5, 6), 1.25,
          {ink.red, ink.green, ink.blue, ink.alpha * 0.66});
}

inline void settings(CGContextRef ctx, CGColorSpaceRef space, Ink ink,
                     bool dark) {
  glass(ctx, space, CGRectMake(521, 111, 80, 80), 40, dark);
  const CGFloat knobs[] = {567, 554, 571};
  stroke(ctx, ink, 2.4);
  CGContextSetLineCap(ctx, kCGLineCapRound);
  for (int i = 0; i < 3; ++i) {
    const CGFloat y = 141 + i * 10;
    CGContextMoveToPoint(ctx, 546, y);
    CGContextAddLineToPoint(ctx, knobs[i] - 5, y);
    CGContextMoveToPoint(ctx, knobs[i] + 5, y);
    CGContextAddLineToPoint(ctx, 576, y);
    CGContextStrokePath(ctx);
    CGContextStrokeEllipseInRect(ctx,
                                 CGRectMake(knobs[i] - 3.3, y - 3.3, 6.6, 6.6));
  }
}

inline void play(CGContextRef ctx, CGFloat cx, CGFloat cy, Ink ink) {
  fill(ctx, ink);
  CGContextMoveToPoint(ctx, cx - 8, cy - 12);
  CGContextAddQuadCurveToPoint(ctx, cx - 8, cy - 15, cx - 4.5, cy - 13.5);
  CGContextAddLineToPoint(ctx, cx + 14, cy - 2.3);
  CGContextAddQuadCurveToPoint(ctx, cx + 18, cy, cx + 14, cy + 2.3);
  CGContextAddLineToPoint(ctx, cx - 4.5, cy + 13.5);
  CGContextAddQuadCurveToPoint(ctx, cx - 8, cy + 15, cx - 8, cy + 12);
  CGContextClosePath(ctx);
  CGContextFillPath(ctx);
}

} // namespace solem_display

inline void drawDisplay(unsigned char *rgba, int w, int h, double time,
                        int theme, bool realTime = false) {
  using namespace solem_display;
  if (!rgba || w <= 0 || h <= 0)
    return;
  const size_t stride = size_t(w) * 4;
  std::memset(rgba, 0, stride * size_t(h));
  const CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef ctx = CGBitmapContextCreate(rgba, w, h, 8, stride, space,
                                           kCGImageAlphaPremultipliedLast |
                                               kCGBitmapByteOrder32Big);
  if (!ctx) {
    CGColorSpaceRelease(space);
    return;
  }
  CGContextTranslateCTM(ctx, 0, h);
  CGContextScaleCTM(ctx, CGFloat(w) / 634.0, -CGFloat(h) / 1376.0);
  CGContextSetShouldAntialias(ctx, true);

  const bool dark = theme == 2 || theme == 3;
  const Ink ink = dark ? Ink{0.99, 0.972, 1, 1} : Ink{0.077, 0.059, 0.083, 1};
  const bool idle = time < 3.25;
  const double focusDuration = realTime ? 1500.0 : 21.75;
  const double focusEnd = 3.25 + focusDuration;
  const bool rest = time > focusEnd;
  const double progress = std::clamp((time - 3.25) / focusDuration, 0.0, 1.0);
  const double focusRemaining = 1500.0 * (1.0 - progress);
  const int remaining =
      rest ? std::max(0, 300 - int(std::floor(time - focusEnd)))
           : int(realTime ? std::ceil(focusRemaining)
                          : std::round(focusRemaining));

  status(ctx, space, 16 + int(std::floor(progress * 25.0)), ink);
  settings(ctx, space, ink, dark);

  if (!idle) {
    label(ctx, space, rest ? "Focus complete · Break started" : "Focus", 317,
          551, 28, 0.28, -0.35, ink);
  }

  glass(ctx, space, CGRectMake(75, 591, 484, 194), 82, dark);
  char digits[8];
  std::snprintf(digits, sizeof(digits), "%02d:%02d", remaining / 60,
                remaining % 60);
  label(ctx, space, digits, 317, 681, 148, -0.42, -5.4, ink, true, true);

  if (!idle || time > 3.10) {
    const CGFloat alpha =
        idle ? std::clamp((time - 3.10) / 0.15, 0.0, 1.0) : 1.0;
    const double fraction = rest ? remaining / 300.0 : 1.0 - progress;
    const int active = int(std::ceil(40 * fraction));
    for (int i = 0; i < 40; ++i) {
      const CGFloat opacity =
          (i < active ? 0.80 : (dark ? 0.22 : 0.18)) * alpha;
      capsule(ctx, CGRectMake(138.5 + i * 9.05, 756, 4.1, 11.3), 2.05,
              {ink.red, ink.green, ink.blue, opacity});
    }
  }

  if (rest) {
    glass(ctx, space, CGRectMake(221.5, 842, 85, 85), 42.5, dark);
    glass(ctx, space, CGRectMake(327.5, 842, 85, 85), 42.5, dark);
    capsule(ctx, CGRectMake(256, 872, 5, 25), 2.5, ink);
    capsule(ctx, CGRectMake(267, 872, 5, 25), 2.5, ink);
    stroke(ctx, ink, 3.7);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);
    CGContextMoveToPoint(ctx, 359, 885);
    CGContextAddLineToPoint(ctx, 366.5, 893);
    CGContextAddLineToPoint(ctx, 382, 876.5);
    CGContextStrokePath(ctx);
  } else if (idle) {
    const double press = std::clamp((time - 3.04) / 0.21, 0.0, 1.0);
    const CGFloat diameter = 85.0 - 10.0 * press * press;
    glass(ctx, space,
          CGRectMake(317 - diameter * 0.5, 884.5 - diameter * 0.5, diameter,
                     diameter),
          diameter * 0.5, dark, press > 0.6);
    play(ctx, 315, 884.5, ink);
  } else {
    glass(ctx, space, CGRectMake(229.5, 842, 175, 85), 42.5, dark);
    label(ctx, space, "Give Up", 317, 884.5, 25, 0.23, -0.25, ink);
    if (time < 3.53) {
      const double tap = (time - 3.25) / 0.28;
      const CGFloat radius = 27.0 + 39.0 * tap;
      stroke(ctx, {1, 0.99, 0.96, 0.67 * (1.0 - tap)}, 2.5);
      CGContextStrokeEllipseInRect(ctx, CGRectMake(317 - radius, 884.5 - radius,
                                                   radius * 2, radius * 2));
    }
  }

  capsule(ctx, CGRectMake(210, 1358, 214, 8), 4,
          {ink.red, ink.green, ink.blue, 0.69});
  CGContextRelease(ctx);
  CGColorSpaceRelease(space);
}
