// Renders Solem's 14 curated pure-Metal focus themes directly from
// Solem/Rendering/ThemeShaders.metal for the Remotion launch film.
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <Metal/Metal.h>
#include <cstdio>
#include <cstdlib>
#include <simd/simd.h>
#include <string>
#include <vector>

namespace {
[[noreturn]] void fail(NSString *msg, NSError *err = nil) {
  fprintf(stderr, "error: %s%s%s\n", msg.UTF8String, err ? ": " : "",
          err ? err.localizedDescription.UTF8String : "");
  std::exit(EXIT_FAILURE);
}

void writePNG(const std::vector<uint8_t> &pixels, size_t w, size_t h,
              NSURL *url) {
  auto provider = CGDataProviderCreateWithData(nullptr, pixels.data(),
                                               pixels.size(), nullptr);
  auto cs = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  auto flags =
      CGBitmapInfo(kCGBitmapByteOrder32Little | kCGImageAlphaNoneSkipFirst);
  auto img = CGImageCreate(w, h, 8, 32, w * 4, cs, flags, provider, nullptr,
                           false, kCGRenderingIntentDefault);
  auto dest = CGImageDestinationCreateWithURL((__bridge CFURLRef)url,
                                              CFSTR("public.png"), 1, nullptr);
  if (!img || !dest)
    fail([@"Unable to create " stringByAppendingString:url.path]);
  CGImageDestinationAddImage(dest, img, nullptr);
  if (!CGImageDestinationFinalize(dest))
    fail([@"Unable to write " stringByAppendingString:url.path]);
  CFRelease(dest);
  CGImageRelease(img);
  CGColorSpaceRelease(cs);
  CGDataProviderRelease(provider);
}
} // namespace

// Modes:
//   png   SHADER_PATH FN_NAME WIDTH HEIGHT TIME OUT_PNG
//   video SHADER_PATH FN_NAME WIDTH HEIGHT FPS FRAMES START_TIME  (writes raw BGRA to stdout)
int main(int argc, const char **argv) {
  @autoreleasepool {
    if (argc < 8)
      fail(@"Usage: render_themes (png|video) SHADER FN W H ...");
    std::string mode = argv[1];
    NSString *shaderPath = [NSString stringWithUTF8String:argv[2]];
    NSString *fnName = [NSString stringWithUTF8String:argv[3]];
    size_t w = strtoul(argv[4], nullptr, 10);
    size_t h = strtoul(argv[5], nullptr, 10);
    if (w < 16 || h < 16 || w > 4096 || h > 4096)
      fail(@"Invalid dimensions");

    NSError *err = nil;
    NSString *source = [NSString stringWithContentsOfFile:shaderPath
                                                 encoding:NSUTF8StringEncoding
                                                    error:&err];
    if (!source)
      fail(@"Read ThemeShaders.metal", err);
    NSRange swiftUIRange = [source rangeOfString:@"#include <SwiftUI/SwiftUI_Metal.h>"];
    if (swiftUIRange.location != NSNotFound) {
      source = [source substringToIndex:swiftUIRange.location];
    }

    id<MTLDevice> gpu = MTLCreateSystemDefaultDevice();
    id<MTLCommandQueue> queue = [gpu newCommandQueue];
    if (!queue)
      fail(@"Metal unavailable");

    id<MTLLibrary> lib = [gpu newLibraryWithSource:source options:nil error:&err];
    if (!lib)
      fail(@"Compile ThemeShaders.metal", err);

    id<MTLFunction> vs = [lib newFunctionWithName:@"solemVertex"];
    id<MTLFunction> fs = [lib newFunctionWithName:fnName];
    if (!vs || !fs)
      fail([@"Missing shader function " stringByAppendingString:fnName]);

    auto pDesc = [[MTLRenderPipelineDescriptor alloc] init];
    pDesc.vertexFunction = vs;
    pDesc.fragmentFunction = fs;
    pDesc.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    id<MTLRenderPipelineState> pipe =
        [gpu newRenderPipelineStateWithDescriptor:pDesc error:&err];
    if (!pipe)
      fail(@"Create render pipeline", err);

    auto tDesc = [MTLTextureDescriptor
        texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
                                     width:w
                                    height:h
                                 mipmapped:NO];
    tDesc.usage = MTLTextureUsageRenderTarget;
    tDesc.storageMode = MTLStorageModeShared;
    id<MTLTexture> target = [gpu newTextureWithDescriptor:tDesc];
    if (!target)
      fail(@"Allocate render target");

    const size_t stride = w * 4;
    std::vector<uint8_t> pixels(stride * h);
    const simd_float2 res = {float(w), float(h)};

    auto renderFrame = [&](float time) {
      @autoreleasepool {
        auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
        pass.colorAttachments[0].texture = target;
        pass.colorAttachments[0].loadAction = MTLLoadActionDontCare;
        pass.colorAttachments[0].storeAction = MTLStoreActionStore;
        auto cb = [queue commandBuffer];
        auto enc = [cb renderCommandEncoderWithDescriptor:pass];
        [enc setRenderPipelineState:pipe];
        [enc setFragmentBytes:&time length:sizeof(time) atIndex:0];
        [enc setFragmentBytes:&res length:sizeof(res) atIndex:1];
        [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
        [enc endEncoding];
        [cb commit];
        [cb waitUntilCompleted];
        if (cb.status != MTLCommandBufferStatusCompleted)
          fail(@"GPU render failed", cb.error);
        [target getBytes:pixels.data()
             bytesPerRow:stride
              fromRegion:MTLRegionMake2D(0, 0, w, h)
             mipmapLevel:0];
      }
    };

    if (mode == "png") {
      float t = strtof(argv[6], nullptr);
      NSURL *outURL =
          [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[7]]];
      renderFrame(t);
      writePNG(pixels, w, h, outURL);
    } else if (mode == "video") {
      if (argc < 9)
        fail(@"video mode requires FPS FRAMES START_TIME");
      float fps = strtof(argv[6], nullptr);
      long frames = strtol(argv[7], nullptr, 10);
      float startT = strtof(argv[8], nullptr);
      for (long i = 0; i < frames; ++i) {
        renderFrame(startT + float(i) / fps);
        if (fwrite(pixels.data(), 1, pixels.size(), stdout) != pixels.size())
          fail(@"stdout write failed");
      }
    } else {
      fail(@"Unknown mode");
    }
  }
  return 0;
}
