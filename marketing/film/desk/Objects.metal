float prBox(float3 p, float3 b) {
  float3 q = abs(p) - b;
  return length(max(q, 0.0f)) + min(max(q.x, max(q.y, q.z)), 0.0f);
}

float prRounded(float3 p, float3 b, float radius) {
  return prBox(p, b - radius) - radius;
}

float prRound2(float2 q, float radius) {
  return length(max(q + radius, 0.0f)) + min(max(q.x, q.y) + radius, 0.0f) -
         radius;
}

float2 prNear(float2 a, float d, float material) {
  return d < a.x ? float2(d, material) : a;
}

float3 prTurn(float3 p, float cosine, float sine) {
  return float3(cosine * p.x - sine * p.z, p.y, sine * p.x + cosine * p.z);
}

float prStroke(float2 p, float2 a, float2 b) {
  float2 ab = b - a;
  return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0f, 1.0f));
}

float prCtrl(float2 p) {
  // Small inset legend at the lower left of the cap.
  float d = abs(length(p * float2(1.0f, 0.83f)) - 0.108f);
  d = max(d, min(p.x - 0.042f, 0.062f - abs(p.y)));
  p.x -= 0.199f;
  d = min(d, prStroke(p, float2(-0.02f, -0.085f), float2(-0.02f, 0.057f)));
  d = min(d, prStroke(p, float2(-0.072f, -0.025f), float2(0.043f, -0.025f)));
  d = min(d, prStroke(p, float2(-0.02f, 0.052f), float2(0.042f, 0.052f)));
  p.x -= 0.127f;
  d = min(d, prStroke(p, float2(-0.02f, -0.042f), float2(-0.02f, 0.057f)));
  d = min(d, prStroke(p, float2(-0.02f, -0.026f), float2(0.044f, -0.046f)));
  p.x -= 0.123f;
  d = min(d, prStroke(p, float2(-0.02f, -0.11f), float2(-0.02f, 0.057f)));
  return d - 0.014f;
}

float2 prKeyboard(float3 k) {
  float seam =
      prRounded(k - float3(0, 0.36f, 0), float3(15, 0.34f, 4.94f), 0.19f);
  float topDeck =
      prRounded(k - float3(0, 0.70f, 0), float3(14.92f, 0.18f, 4.89f), 0.13f);
  float2 out = prNear(float2(seam, 12), topDeck, 13);
  float row = clamp(round(k.z / 1.78f), -2.0f, 2.0f);
  float dz = k.z - row * 1.78f;
  float centerX;
  float halfWidth;
  float material = 13.0f;
  if (row == 2.0f) {
    // Let the modifiers and spacebar occupy the same row as the main grid.
    const float widths = 1.79f;
    if (k.x < -4.53f) {
      centerX =
          -13.52f + widths * clamp(round((k.x + 13.52f) / widths), 0.0f, 4.0f);
      halfWidth = 0.79f;
      material = 14;
    } else if (k.x <= 5.44f) {
      centerX = 0.455f;
      halfWidth = 4.86f;
    } else {
      centerX =
          6.34f + widths * clamp(round((k.x - 6.34f) / widths), 0.0f, 4.0f);
      halfWidth = 0.79f;
      material = 14;
    }
  } else {
    float offset = row * 0.21f;
    float left = -13.65f;
    float right = 13.65f;
    if (k.x <= -12.48f) {
      centerX = left;
      halfWidth = 1.05f;
      material = row == -2.0f ? 15.0f : 14.0f;
    } else if (k.x >= 12.48f) {
      centerX = right;
      halfWidth = 1.06f;
      material = 14;
    } else {
      float col = clamp(round((k.x - offset) / 1.78f), -6.0f, 6.0f);
      centerX = col * 1.78f + offset;
      halfWidth = 0.795f;
    }
  }

  float3 key = float3(k.x - centerX, k.y - 1.12f, dz);
  float keyHalfWidth = halfWidth - 0.065f * clamp(key.y + 0.38f, 0.0f, 1.0f);
  float cap = prRounded(
      key, float3(keyHalfWidth, 0.38f, 0.75f - 0.07f * (key.y + 0.38f)), 0.15f);
  if (key.y > 0.28f) {
    float dish =
        0.040f * (1.0f - clamp(pow(abs(key.z) / 0.71f, 2.0f), 0.0f, 1.0f));
    cap = max(cap, key.y - (0.38f - dish));
  }
  out = prNear(out, cap, material);
  if (row == 2.0f && centerX < -13.0f && key.y > 0.25f &&
      length(key.xz) < 0.78f) {
    float legend = prCtrl(float2(key.x + 0.44f, key.z - 0.29f));
    float top =
        0.34f + 0.040f * clamp(pow(abs(key.z) / 0.71f, 2.0f), 0.0f, 1.0f);
    float ink = max(legend, abs(key.y - top - 0.002f) - 0.004f);
    out = prNear(out, ink, 13);
  }
  return out;
}

float2 prBook(float3 p, float width, float depth, float thick, float cover) {
  float edge =
      prRounded(p - float3(-0.06f, 0, -0.06f),
                float3(width - 0.14f, thick - 0.10f, depth - 0.14f), 0.065f);
  float theCovers = prRounded(float3(p.x, abs(p.y) - (thick - 0.052f), p.z),
                              float3(width, 0.052f, depth), 0.043f);
  float spine = prRounded(p + float3(width - 0.086f, 0, 0),
                          float3(0.086f, thick, depth), 0.068f);
  return prNear(float2(edge, 16), min(theCovers, spine), cover);
}

float2 props(float3 p) {
  float3 cup = p - float3(-10.0f, 0, -2.0f);
  float3 bookStack = p - float3(13.0f, 0, -5.0f);
  float3 keyboard = prTurn(p - float3(1.0f, 0, 13.0f), 0.992809f, -0.119712f);
  float cupBound =
      prBox(cup - float3(0.25f, 2.75f, 0), float3(5.70f, 2.75f, 5.10f));
  float bookBound =
      prBox(bookStack - float3(0, 3.60f, 0), float3(5.65f, 3.60f, 4.75f));
  float keyboardBound =
      prBox(keyboard - float3(0, 0.76f, 0), float3(15.0f, 0.76f, 4.95f));

  float2 out = float2(1000, 10);
  if (cupBound < 0.34f) {
    float r = length(cup.xz);
    float saucerY = 0.27f + 0.017f * r * r;
    float saucer =
        0.96f *
        prRound2(float2(r - 4.95f, abs(cup.y - saucerY) - 0.16f), 0.14f);
    float saucerFoot =
        prRound2(float2(r - 2.85f, abs(cup.y - 0.16f) - 0.15f), 0.10f);
    float cupRadius = 2.93f + 0.71f * smoothstep(0.47f, 4.7f, cup.y);
    float outside =
        prRound2(float2(r - cupRadius, abs(cup.y - 2.94f) - 2.47f), 0.22f);
    float cavity =
        prRound2(float2(r - (cupRadius - 0.21f), 0.83f - cup.y), 0.15f);
    float body = max(outside, -cavity) * 0.961f;
    float rim = length(float2(r - 3.528f, cup.y - 5.32f)) - 0.119f;
    float3 h = cup - float3(3.60f, 3.03f, 0.24f);
    float handle =
        (length(float2((length(h.xy * float2(0.98f, 0.80f)) - 1.27f) / 0.98f,
                       h.z)) -
         0.255f) *
        0.98f;
    handle = max(handle, -h.x + 0.18f);
    // The arc overlaps the cup at both ends to make the handle one ceramic
    // piece.
    float topJoint = length(h - float3(0.28f, 1.56f, 0)) - 0.32f;
    float3 lowAttachment = h - float3(-0.20f, -1.55f, 0);
    lowAttachment.x -= clamp(lowAttachment.x, -0.14f, 0.38f);
    float lowJoint = length(lowAttachment) - 0.34f;
    float ceramic =
        min(min(saucer, saucerFoot),
            min(min(body, rim), min(handle, min(topJoint, lowJoint))));
    out = prNear(out, ceramic, 10);
    float coffeeSurface = 4.96f + 0.05f * smoothstep(2.91f, 3.42f, r);
    float coffee = prRound2(
        float2(r - 3.472f, max(cup.y - coffeeSurface, 4.20f - cup.y)), 0.035f);
    out = prNear(out, coffee * 0.985f, 11);
  } else {
    out = prNear(out, cupBound, 10);
  }

  if (bookBound < min(out.x, 0.34f)) {
    float3 lower =
        prTurn(bookStack - float3(0, 0.58f, 0), 0.988771f, -0.149438f);
    float3 upper =
        prTurn(bookStack - float3(-0.15f, 1.46f, 0.07f), 0.998201f, 0.059964f);
    float2 bottomBook = prBook(lower, 5.02f, 3.96f, 0.58f, 17);
    float2 topBook = prBook(upper, 4.79f, 3.75f, 0.34f, 18);
    out = prNear(out, bottomBook.x, bottomBook.y);
    out = prNear(out, topBook.x, topBook.y);
    float3 orb =
        prTurn(bookStack - float3(-0.38f, 4.19f, 0.26f), 0.953847f, 0.300293f);
    orb.xy = float2(0.978031f * orb.x - 0.208460f * orb.y,
                    0.208460f * orb.x + 0.978031f * orb.y);
    float radius = length(orb);
    float orbDistance = radius - 2.43f;
    if (orbDistance < 0.42f) {
      float dim = length(orb.xz);
      float rib = 0.5f + 0.5f * cos(27.0f * atan2(orb.z, orb.x));
      orbDistance += 0.078f * rib * rib * smoothstep(0.12f, 1.80f, dim);
    }
    out = prNear(out, 0.67f * orbDistance, 19);
  } else {
    out = prNear(out, bookBound, 17);
  }

  if (keyboardBound < min(out.x, 0.34f)) {
    float2 keys = prKeyboard(keyboard);
    out = prNear(out, keys.x, keys.y);
  } else {
    out = prNear(out, keyboardBound, 12);
  }
  return out;
}
