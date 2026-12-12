#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#include <array>
#include <cstdio>
#include <cstdlib>
#include <simd/simd.h>
#include <vector>

namespace {
constexpr size_t Width = 400;
constexpr size_t Height = 300;
constexpr size_t Stride = Width * 4;

struct Theme {
  const char *name;
  NSString *texture = nil;
};

const std::array<Theme, 32> Themes{{{"simplexNoise"},
                                    {"amberSun"},
                                    {"paperTexture", @"PaperFlowers.webp"},
                                    {"flutedGlass", @"PaperFlowers.webp"},
                                    {"water", @"PaperFlowers.webp"},
                                    {"imageDithering", @"PaperFlowers.webp"},
                                    {"halftoneDots", @"PaperFlowers.webp"},
                                    {"halftoneCmyk", @"PaperFlowers.webp"},
                                    {"lensDistortion", @"PaperFlowers.webp"},
                                    {"heatmap", @"PaperHeatmap.png"},
                                    {"liquidMetal", @"PaperLiquidMetal.png"},
                                    {"gemSmoke", @"PaperGemSmoke.png"},
                                    {"meshGradient"},
                                    {"staticMeshGradient"},
                                    {"staticRadialGradient"},
                                    {"dithering"},
                                    {"grainGradient"},
                                    {"dotOrbit"},
                                    {"dotGrid"},
                                    {"warp"},
                                    {"spiral"},
                                    {"swirl"},
                                    {"waves"},
                                    {"neuroNoise"},
                                    {"perlinNoise"},
                                    {"voronoi"},
                                    {"pulsingBorder"},
                                    {"metaballs"},
                                    {"colorPanels"},
                                    {"smokeRing"},
                                    {"godRays"},
                                    {"dusk"}}};

[[noreturn]] void fail(NSString *operation, NSError *error = nil) {
  fprintf(stderr, "%s%s%s\n", operation.UTF8String, error ? ": " : "",
          error ? error.localizedDescription.UTF8String : "");
  std::exit(EXIT_FAILURE);
}

id<MTLTexture> loadImage(MTKTextureLoader *loader, NSURL *url) {
  CGImageSourceRef source =
      CGImageSourceCreateWithURL((__bridge CFURLRef)url, nullptr);
  if (!source)
    fail([@"Unable to open " stringByAppendingString:url.path]);
  CGImageRef image = CGImageSourceCreateImageAtIndex(source, 0, nullptr);
  CFRelease(source);
  if (!image)
    fail([@"Unable to decode " stringByAppendingString:url.path]);
  NSError *error = nil;
  id<MTLTexture> texture =
      [loader newTextureWithCGImage:image
                            options:@{
                              MTKTextureLoaderOptionSRGB : @NO,
                              MTKTextureLoaderOptionGenerateMipmaps : @YES
                            }
                              error:&error];
  CGImageRelease(image);
  if (!texture)
    fail([@"Unable to load " stringByAppendingString:url.path], error);
  return texture;
}

void writePNG(const std::vector<uint8_t> &pixels, NSURL *url) {
  auto provider = CGDataProviderCreateWithData(nullptr, pixels.data(),
                                               pixels.size(), nullptr);
  auto colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  auto flags =
      CGBitmapInfo(kCGBitmapByteOrder32Little | kCGImageAlphaNoneSkipFirst);
  auto image =
      CGImageCreate(Width, Height, 8, 32, Stride, colorSpace, flags, provider,
                    nullptr, false, kCGRenderingIntentDefault);
  auto destination = CGImageDestinationCreateWithURL(
      (__bridge CFURLRef)url, CFSTR("public.png"), 1, nullptr);
  if (!image || !destination)
    fail([@"Unable to create " stringByAppendingString:url.path]);
  CGImageDestinationAddImage(destination, image, nullptr);
  if (!CGImageDestinationFinalize(destination))
    fail([@"Unable to write " stringByAppendingString:url.path]);
  CFRelease(destination);
  CGImageRelease(image);
  CGColorSpaceRelease(colorSpace);
  CGDataProviderRelease(provider);
}
} // namespace

int main(int argc, const char **argv) {
  @autoreleasepool {
    if (argc != 4 && argc != 5 && argc != 7)
      fail(@"Usage: renderer THEME_METAL_FILE APP_ASSETS OUTPUT_DIRECTORY "
           @"[TIME] or TIME THEME_INDEX FRAME_COUNT for portrait BGRA on stdout");
    NSString *shaderPath = [NSString stringWithUTF8String:argv[1]];
    NSURL *assets =
        [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[2]]
                   isDirectory:YES];
    NSURL *output =
        [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[3]]
                   isDirectory:YES];
    const bool stream = argc == 7;
    char *indexEnd = nullptr;
    char *countEnd = nullptr;
    const long selected = stream ? strtol(argv[5], &indexEnd, 10) : 0;
    const long count = stream ? strtol(argv[6], &countEnd, 10) : 1;
    if (stream && (indexEnd == argv[5] || *indexEnd || countEnd == argv[6] ||
                   *countEnd || selected < 0 || size_t(selected) >= Themes.size() ||
                   count < 1))
      fail(@"Invalid theme index or frame count");
    const size_t width = stream ? 1080 : Width;
    const size_t height = stream ? 1920 : Height;
    const size_t stride = width * 4;
    const float start = argc >= 5 ? strtof(argv[4], nullptr) : 1.15f;
    const simd_float2 resolution = {float(width), float(height)};
    NSError *error = nil;
    NSString *source = [NSString stringWithContentsOfFile:shaderPath
                                                 encoding:NSUTF8StringEncoding
                                                    error:&error];
    if (!source)
      fail(@"Unable to read the native Metal source", error);

    id<MTLDevice> gpu = MTLCreateSystemDefaultDevice();
    id<MTLCommandQueue> queue = [gpu newCommandQueue];
    if (!queue)
      fail(@"Unable to create the Metal device or queue");
    id<MTLLibrary> library = [gpu newLibraryWithSource:source
                                               options:nil
                                                 error:&error];
    if (!library)
      fail(@"Unable to compile the native Metal library", error);
    id<MTLFunction> vertex = [library newFunctionWithName:@"solemVertex"];
    if (!vertex)
      fail(@"Unable to load the native vertex shader");

    MTKTextureLoader *loader = [[MTKTextureLoader alloc] initWithDevice:gpu];
    id<MTLTexture> noise =
        [loader newTextureWithContentsOfURL:
                    [assets URLByAppendingPathComponent:@"PaperNoise.png"]
                                    options:@{
                                      MTKTextureLoaderOptionSRGB : @NO
                                    }
                                      error:&error];
    if (!noise)
      fail(@"Unable to load PaperNoise.png", error);
    NSMutableDictionary<NSString *, id<MTLTexture>> *images =
        [NSMutableDictionary dictionary];

    auto descriptor = [MTLTextureDescriptor
        texture2DDescriptorWithPixelFormat:MTLPixelFormatBGRA8Unorm
                                     width:width
                                    height:height
                                 mipmapped:NO];
    descriptor.usage = MTLTextureUsageRenderTarget;
    descriptor.storageMode = MTLStorageModeShared;
    id<MTLTexture> target = [gpu newTextureWithDescriptor:descriptor];
    if (!target)
      fail(@"Unable to allocate the offscreen color target");
    std::vector<uint8_t> pixels(stride * height);

    for (size_t index = 0; index < Themes.size(); ++index) {
      if (stream && index != size_t(selected))
        continue;
      @autoreleasepool {
        const auto &theme = Themes[index];
        NSString *functionName =
            [NSString stringWithFormat:@"%sFragment", theme.name];
        id<MTLFunction> fragment = [library newFunctionWithName:functionName];
        if (!fragment)
          fail(
              [@"Unable to load shader " stringByAppendingString:functionName]);
        id<MTLTexture> image = nil;
        if (theme.texture) {
          image = images[theme.texture];
          if (!image) {
            image = loadImage(
                loader, [assets URLByAppendingPathComponent:theme.texture]);
            images[theme.texture] = image;
          }
        }
        auto pipelineDescriptor = [[MTLRenderPipelineDescriptor alloc] init];
        pipelineDescriptor.vertexFunction = vertex;
        pipelineDescriptor.fragmentFunction = fragment;
        pipelineDescriptor.colorAttachments[0].pixelFormat =
            MTLPixelFormatBGRA8Unorm;
        auto pipeline =
            [gpu newRenderPipelineStateWithDescriptor:pipelineDescriptor
                                                error:&error];
        if (!pipeline)
          fail([@"Unable to compile shader pipeline "
                   stringByAppendingString:functionName],
               error);

        for (long frame = 0; frame < count; ++frame) {
          @autoreleasepool {
            const float time = start + frame / 30.f;
            auto pass = [MTLRenderPassDescriptor renderPassDescriptor];
            pass.colorAttachments[0].texture = target;
            pass.colorAttachments[0].loadAction = MTLLoadActionDontCare;
            pass.colorAttachments[0].storeAction = MTLStoreActionStore;
            auto commands = [queue commandBuffer];
            auto encoder = [commands renderCommandEncoderWithDescriptor:pass];
            if (!encoder)
              fail(@"Unable to open the render pass");
            [encoder setRenderPipelineState:pipeline];
            [encoder setFragmentBytes:&time length:sizeof(time) atIndex:0];
            [encoder setFragmentBytes:&resolution
                               length:sizeof(resolution)
                              atIndex:1];
            [encoder setFragmentTexture:noise atIndex:0];
            [encoder setFragmentTexture:image atIndex:1];
            [encoder drawPrimitives:MTLPrimitiveTypeTriangle
                        vertexStart:0
                        vertexCount:3];
            [encoder endEncoding];
            [commands commit];
            [commands waitUntilCompleted];
            if (commands.status != MTLCommandBufferStatusCompleted) {
              fail([@"GPU render failed for " stringByAppendingString:functionName],
                   commands.error);
            }
            [target getBytes:pixels.data()
                 bytesPerRow:stride
                  fromRegion:MTLRegionMake2D(0, 0, width, height)
                 mipmapLevel:0];
            if (stream) {
              if (fwrite(pixels.data(), 1, pixels.size(), stdout) != pixels.size())
                fail(@"Unable to write frame");
              continue;
            }
            NSString *filename = [NSString stringWithFormat:@"%02zu.png", index];
            writePNG(pixels, [output URLByAppendingPathComponent:filename]);
            printf("%s %s\n", filename.UTF8String, theme.name);
            fflush(stdout);
          }
        }
      }
    }
  }
}
