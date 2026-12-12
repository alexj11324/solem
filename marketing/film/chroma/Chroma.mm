// Build against the same shader index and image loader as the App Store
// gallery.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wreturn-type"
#define main galleryTool
#include "Tiles.mm"
#undef main
#pragma clang diagnostic pop
#include "Display.hpp"
#include <map>
#include <simd/simd.h>
#include <string>
using namespace std;
using namespace simd;
using Texture = id<MTLTexture>;
using Pipeline = id<MTLRenderPipelineState>;
using Encoder = id<MTLRenderCommandEncoder>;
using Buffer = id<MTLCommandBuffer>;
constexpr double kPi = M_PI;
constexpr float4 white = {1, 1, 1, 1}, black = {0, 0, 0, 1},
                 full = {0, 0, 1, 1};
double sat(double a) { return std::clamp(a, 0., 1.); }
double lin(double a, double b, double t) { return sat((t - a) / (b - a)); }
double ease(double a, double b, double t) {
  double u = lin(a, b, t);
  return u * u * (3 - 2 * u);
}
double out(double a, double b, double t) {
  return 1 - pow(1 - lin(a, b, t), 4);
}
double in(double a, double b, double t) { return pow(lin(a, b, t), 4); }
double lerp(double a, double b, double p) { return a + p * (b - a); }
double stepper(double a, double b, double t) {
  double x = lin(a, b, t);
  return x * x * x / (x * x * x + pow(1 - x, 3));
}
float4 vec(double x, double y, double z, double a) {
  return {(float)x, (float)y, (float)z, (float)a};
}
float3 xyz(double x, double y, double z = 0) {
  return {(float)x, (float)y, (float)z};
}
float3 rx(float3 v, double a) {
  return xyz(v.x, v.y * cos(a) - v.z * sin(a), v.y * sin(a) + v.z * cos(a));
}
float3 rz(float3 v, double a) {
  return xyz(v.x * cos(a) - v.y * sin(a), v.y * cos(a) + v.x * sin(a), v.z);
}
id<MTLDevice> gpu;
id<MTLCommandQueue> gpuQueue;
MTKTextureLoader *loader;
map<int, Texture> tiles, images;
map<int, Pipeline> pipes;
Texture noise, live, frame, accum, output, icon, card;
id<MTLComputePipelineState> add;
Pipeline surface;
Encoder enc;
NSURL *root;
Texture target(int w, int h, MTLPixelFormat fmt, MTLTextureUsage usage,
               bool shared = false) {
  auto d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:fmt
                                                              width:w
                                                             height:h
                                                          mipmapped:NO];
  d.usage = usage;
  d.storageMode = shared ? MTLStorageModeShared : MTLStorageModePrivate;
  auto r = [gpu newTextureWithDescriptor:d];
  if (!r)
    fail(@"texture");
  return r;
}
id<MTLLibrary> library(NSString *path) {
  NSError *err = nil;
  auto source = [NSString stringWithContentsOfFile:path
                                          encoding:NSUTF8StringEncoding
                                             error:&err];
  if (!source)
    fail(path, err);
  auto lib = [gpu newLibraryWithSource:source options:nil error:&err];
  if (!lib)
    fail(path, err);
  return lib;
}
Pipeline pipeline(id<MTLLibrary> lib, NSString *vs, NSString *fs, bool blend) {
  auto p = [MTLRenderPipelineDescriptor new];
  p.vertexFunction = [lib newFunctionWithName:vs];
  p.fragmentFunction = [lib newFunctionWithName:fs];
  auto a = p.colorAttachments[0];
  a.pixelFormat = MTLPixelFormatRGBA8Unorm;
  a.blendingEnabled = blend;
  a.sourceRGBBlendFactor = MTLBlendFactorOne;
  a.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
  NSError *err = nil;
  auto r = [gpu newRenderPipelineStateWithDescriptor:p error:&err];
  if (!r)
    fail(fs, err);
  return r;
}
Encoder pass(Buffer cb, Texture tex, Pipeline pipe) {
  auto p = [MTLRenderPassDescriptor renderPassDescriptor];
  auto a = p.colorAttachments[0];
  a.texture = tex;
  a.loadAction = MTLLoadActionClear;
  a.storeAction = MTLStoreActionStore;
  auto e = [cb renderCommandEncoderWithDescriptor:p];
  [e setRenderPipelineState:pipe];
  return e;
}
void theme(Buffer cb, int i, Texture dest, float time) {
  Encoder e = pass(cb, dest, pipes.at(i));
  float2 size = {(float)dest.width, (float)dest.height};
  [e setFragmentBytes:&time length:4 atIndex:0];
  [e setFragmentBytes:&size length:8 atIndex:1];
  [e setFragmentTexture:noise atIndex:0];
  [e setFragmentTexture:images[i] atIndex:1];
  [e drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
  [e endEncoding];
}
void execute(Buffer cb) {
  [cb commit];
  [cb waitUntilCompleted];
  if (cb.status != MTLCommandBufferStatusCompleted)
    fail(@"Metal render", cb.error);
}
void setup(int width) {
  gpu = MTLCreateSystemDefaultDevice();
  gpuQueue = [gpu newCommandQueue];
  if (!gpuQueue)
    fail(@"Metal required");
  loader = [[MTKTextureLoader alloc] initWithDevice:gpu];
  auto lib = library(@"Chroma.metal");
  NSError *err = nil;
  surface = pipeline(lib, @"plane", @"surface", true);
  add = [gpu
      newComputePipelineStateWithFunction:[lib newFunctionWithName:@"combine"]
                                    error:&err];
  if (!add)
    fail(@"combine", err);
  auto assets = [root URLByAppendingPathComponent:@"Solem"];
  auto app = library(
      [assets URLByAppendingPathComponent:@"Rendering/ThemeShaders.metal"]
          .path);
  auto img = [&](NSString *name) {
    return loadImage(loader, [assets URLByAppendingPathComponent:name]);
  };
  noise = img(@"PaperNoise.png");
  icon = img(@"Assets.xcassets/AppIcon.appiconset/AppIcon.png");
  card = loadImage(
      loader,
      [root URLByAppendingPathComponent:@"marketing/film/public/share.png"]);
  int h = width * 9 / 16;
  auto rt = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
  frame = target(width, h, MTLPixelFormatRGBA8Unorm, (MTLTextureUsage)rt);
  accum = target(width, h, MTLPixelFormatRGBA16Float,
                 (MTLTextureUsage)(MTLTextureUsageShaderRead |
                                   MTLTextureUsageShaderWrite));
  output = target(width, h, MTLPixelFormatRGBA8Unorm,
                  MTLTextureUsageShaderWrite, true);
  live = target(1440, 3120, MTLPixelFormatRGBA8Unorm, (MTLTextureUsage)rt);
  auto cb = [gpuQueue commandBuffer];
  for (int i = 0; i < 32; ++i) {
    auto spec = Themes[i];
    pipes[i] =
        pipeline(app, @"solemVertex",
                 [NSString stringWithFormat:@"%sFragment", spec.name], false);
    if (spec.texture)
      images[i] = img(spec.texture);
    tiles[i] = target(640, 480, MTLPixelFormatRGBA8Unorm, (MTLTextureUsage)rt);
    theme(cb, i, tiles[i], 1.15);
  }
  execute(cb);
}
struct Quad {
  float4 p, ax, ay, style, tint, extra;
};
void plane(float3 p, float3 ax, float3 ay, int mode, Texture tex, double radius,
           float4 tint, double opacity, float4 extra = full, double mask = 0) {
  if (opacity <= .0001 || length(ax) < .03 || length(ay) < .03)
    return;
  Quad q{make_float4(p, (float)opacity),
         make_float4(ax, length(ax)),
         make_float4(ay, length(ay)),
         vec(mode, radius, mask, 0),
         tint,
         extra};
  [enc setVertexBytes:&q length:sizeof(q) atIndex:0];
  [enc setFragmentBytes:&q length:sizeof(q) atIndex:0];
  [enc setFragmentTexture:tex ?: icon atIndex:0];
  [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip
          vertexStart:0
          vertexCount:4];
}
void box(double x, double y, double w, double h, int mode = 0,
         Texture tex = nil, double r = 0, float4 tint = white,
         double opacity = 1, float4 extra = full, double a = 0,
         double mask = 0) {
  plane(xyz(x, y), rz(xyz(w, 0), a), rz(xyz(0, h), a), mode, tex, r, tint,
        opacity, extra, mask);
}
void orb(double x, double y, double radius, double angle, double time, int hue,
         double opacity = 1) {
  if (radius <= 0)
    return;
  box(x, y, radius * 2.08, radius * 2.08, 2, nil, 0, white, opacity,
      vec(angle, time, hue, 0));
}
struct Type {
  Texture map;
  double ratio;
};
map<string, Type> fonts;
Type letters(string text, double weight = 0.32, bool mono = false) {
  string k = text + ":" + to_string(weight) + to_string(mono);
  if (fonts.count(k))
    return fonts.at(k);
  double sz = mono ? 660 : std::min(460., 3900. / text.size());
  auto sf = solem_display::font(sz, weight, mono);
  NSString *msg = [NSString stringWithUTF8String:text.c_str()];
  NSDictionary *attrs = @{
    (__bridge NSString *)kCTFontAttributeName : (__bridge id)sf,
    (__bridge NSString *)kCTKernAttributeName : @(mono ? 0. : -.023 * sz)
  };
  auto s = [[NSAttributedString alloc] initWithString:msg attributes:attrs];
  auto line =
      CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)s);
  auto b = CTLineGetBoundsWithOptions(line, kCTLineBoundsUseGlyphPathBounds);
  int w = ceil(b.size.width) + 8, h = ceil(b.size.height) + 8;
  auto space = CGColorSpaceCreateDeviceRGB();
  auto g = CGBitmapContextCreate(nullptr, w, h, 8, w * 4, space,
                                 kCGImageAlphaPremultipliedLast);
  CGContextSetTextPosition(g, 4 - b.origin.x, 4 - b.origin.y);
  CTLineDraw(line, g);
  auto data = (unsigned char *)CGBitmapContextGetData(g);
  for (int i = 0; i < w * h * 4; i += 4)
    data[i] = data[i + 1] = data[i + 2] = data[i + 3];
  auto descriptor = [MTLTextureDescriptor
      texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm
                                   width:w
                                  height:h
                               mipmapped:YES];
  Texture t = [gpu newTextureWithDescriptor:descriptor];
  [t replaceRegion:MTLRegionMake2D(0, 0, w, h)
       mipmapLevel:0
         withBytes:data
       bytesPerRow:w * 4];
  auto cb = [gpuQueue commandBuffer];
  auto blit = [cb blitCommandEncoder];
  [blit generateMipmapsForTexture:t];
  [blit endEncoding];
  execute(cb);
  CFRelease(sf);
  CFRelease(line);
  CGContextRelease(g);
  CGColorSpaceRelease(space);
  return fonts[k] = {t, double(w) / h};
}
void word(string str, double x, double y, double w, double weight = .32,
          float4 color = white, double opacity = 1, double angle = 0) {
  if (opacity <= 0 || w <= 0)
    return;
  auto l = letters(str, weight);
  box(x, y, w, w / l.ratio, 1, l.map, 0, color, opacity, full, angle);
}
#include "Sequence.hpp"
int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc != 7)
      fail(@"Usage: chroma ROOT WIDTH FPS START_FRAME END_FRAME_EXCLUSIVE "
           @"SAMPLES");
    root = [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[1]]];
    int w = atoi(argv[2]), fps = atoi(argv[3]), start = atoi(argv[4]),
        end = atoi(argv[5]), samples = atoi(argv[6]);
    if (w < 16 || w > 4096 || w % 32 || fps < 1 || samples < 1 ||
        end <= start || start < 0)
      fail(@"Invalid render settings");
    setup(w);
    fprintf(stderr, "%s • %d frames\n", gpu.name.UTF8String, end - start);
    const int height = w * 9 / 16;
    vector<uint8_t> pixels(size_t(w) * height * 4);
    for (int f = start; f < end; f++)
      @autoreleasepool {
        double time = f / double(fps);
        auto cb = [gpuQueue commandBuffer];
        if (time >= 7 && time < 14.5)
          theme(cb, look(time), live,
                (look(time) == 23 ? 3.65 : 1.15) + time - 7);
        for (int j = 0; j < samples; j++) {
          double t = time + (.56 / fps) * ((j + .5) / samples - .5);
          enc = pass(cb, frame, surface);
          sequence(time, t);
          [enc endEncoding];
          enc = nil;
          auto e = [cb computeCommandEncoder];
          [e setComputePipelineState:add];
          [e setTexture:frame atIndex:0];
          [e setTexture:accum atIndex:1];
          [e setTexture:output atIndex:2];
          int2 ix = {j, samples};
          [e setBytes:&ix length:8 atIndex:0];
          [e dispatchThreads:MTLSizeMake(w, height, 1)
              threadsPerThreadgroup:MTLSizeMake(16, 16, 1)];
          [e endEncoding];
        }
        execute(cb);
        [output getBytes:pixels.data()
             bytesPerRow:w * 4
              fromRegion:MTLRegionMake2D(0, 0, w, height)
             mipmapLevel:0];
        if (fwrite(pixels.data(), 1, pixels.size(), stdout) != pixels.size())
          return 2;
        if (f % fps == 0)
          fprintf(stderr, "%.2f\n", time);
      }
  }
}
