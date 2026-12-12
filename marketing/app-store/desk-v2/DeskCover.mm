#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>
#include <cstdio>
#include <vector>
// Use the product film's desk geometry, with the store viewport as the display.
int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc != 3)
      return 2;
    NSString *dir = [NSString stringWithUTF8String:argv[1]];
    auto read = [&](NSString *name) {
      return [NSString
          stringWithContentsOfFile:[dir stringByAppendingPathComponent:name]
                          encoding:NSUTF8StringEncoding
                             error:nil];
    };
    auto d = MTLCreateSystemDefaultDevice();
    if (!d)
      return 1;
    NSString *scene = [NSString
        stringWithFormat:
            @"#include <metal_stdlib>\nusing namespace metal;\n%@\n%@",
            read(@"Objects.metal"), read(@"Desk.metal")];
    NSError *err = nil;
    auto lib = [d newLibraryWithSource:scene options:nil error:&err];
    if (!lib) {
      NSLog(@"%@", err);
      return 1;
    }
    auto pipe =
        [d newComputePipelineStateWithFunction:[lib newFunctionWithName:@"desk"]
                                         error:&err];
    if (!pipe)
      return 1;
    auto loader = [[MTKTextureLoader alloc] initWithDevice:d];
    auto screen = [loader
        newTextureWithContentsOfURL:
            [NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[2]]]
                            options:@{
                              MTKTextureLoaderOptionSRGB : @NO
                            }
                              error:&err];
    if (!screen) {
      NSLog(@"%@", err);
      return 1;
    }
    int w = 1320, h = 2868;
    auto buffer = [d newBufferWithLength:w * h * 4
                                 options:MTLResourceStorageModeShared];
    auto queue = [d newCommandQueue];
    auto command = [queue commandBuffer];
    auto e = [command computeCommandEncoder];
    float lens[] = {0, 0, 11.7, 44, 0, 11.7, 0, 12.65, 0, .21, 0, 24};
    [e setComputePipelineState:pipe];
    [e setBytes:lens length:sizeof(lens) atIndex:0];
    [e setBuffer:buffer offset:0 atIndex:1];
    [e setTexture:screen atIndex:0];
    [e setTexture:screen atIndex:1];
    [e dispatchThreads:MTLSizeMake(w, h, 1)
        threadsPerThreadgroup:MTLSizeMake(16, 8, 1)];
    [e endEncoding];
    [command commit];
    [command waitUntilCompleted];
    if (command.error)
      return 1;
    return fwrite(buffer.contents, 4, w * h, stdout) == w * h ? 0 : 1;
  }
}
