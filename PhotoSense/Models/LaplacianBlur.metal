#include <metal_stdlib>
using namespace metal;

static inline float luminanceAt(texture2d<float, access::read> inTexture, int2 coord, uint width, uint height) {
    coord.x = clamp(coord.x, 0, int(width  - 1));
    coord.y = clamp(coord.y, 0, int(height - 1));
    float4 c = inTexture.read(uint2(coord));
    return dot(c.rgb, float3(0.299, 0.587, 0.114));
}

// Compute Laplacian of luminance
kernel void laplacianGrayscale(
    texture2d<float, access::read>  inTexture  [[texture(0)]],
    texture2d<float, access::write> outTexture [[texture(1)]],
    uint2 gid [[thread_position_in_grid]]
) {
    uint width  = inTexture.get_width();
    uint height = inTexture.get_height();

    if (gid.x >= width || gid.y >= height) return;

    int2 coord = int2(gid);

    float center = luminanceAt(inTexture, coord, width, height);
    float up     = luminanceAt(inTexture, coord + int2( 0, -1), width, height);
    float down   = luminanceAt(inTexture, coord + int2( 0,  1), width, height);
    float left   = luminanceAt(inTexture, coord + int2(-1,  0), width, height);
    float right  = luminanceAt(inTexture, coord + int2( 1,  0), width, height);

    // 4-neighbour Laplacian
    float lap = 4.0 * center - (up + down + left + right);

    outTexture.write(lap, gid); // outTexture is r32Float
}
