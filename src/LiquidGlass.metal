#include <metal_stdlib>
using namespace metal;

struct VOut {
    float4 position [[position]];
};

vertex VOut glass_vertex(uint vid [[vertex_id]]) {
    float2 corners[3] = { float2(-1.0, -1.0), float2(3.0, -1.0), float2(-1.0, 3.0) };
    VOut out;
    out.position = float4(corners[vid], 0.0, 1.0);
    return out;
}

static inline float roundedBoxSDF(float2 p, float2 halfSize, float radius) {
    float2 q = abs(p) - halfSize + radius;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

fragment float4 glass_fragment(VOut in [[stage_in]],
                               texture2d<float> background [[texture(0)]],
                               constant float2 &viewSize [[buffer(0)]],
                               constant float2 &windowSize [[buffer(1)]],
                               constant float2 &origin [[buffer(2)]],
                               constant float &cornerRadius [[buffer(3)]],
                               constant float &refractionStrength [[buffer(4)]],
                               constant float &blurRadius [[buffer(5)]]) {
    const sampler texSampler = sampler(coord::normalized, address::clamp_to_edge, filter::linear, mip_filter::linear);

    float2 frag = in.position.xy;
    float2 baseUV = (origin + frag) / windowSize;

    float2 center = viewSize * 0.5;
    float2 p = frag - center;
    float2 halfSize = center;
    float sdf = roundedBoxSDF(p, halfSize, cornerRadius);

    float2 normal = normalize(float2(
        roundedBoxSDF(p + float2(1.0, 0.0), halfSize, cornerRadius) - roundedBoxSDF(p - float2(1.0, 0.0), halfSize, cornerRadius),
        roundedBoxSDF(p + float2(0.0, 1.0), halfSize, cornerRadius) - roundedBoxSDF(p - float2(0.0, 1.0), halfSize, cornerRadius)
    ) + float2(1e-6, 1e-6));

    float edge = clamp(-sdf / max(cornerRadius, 1.0), 0.0, 1.0);
    float thickness = pow(edge, 2.2);
    float2 offset = -normal * refractionStrength * thickness / windowSize;

    float4 color = background.sample(texSampler, baseUV + offset);
    float radius = blurRadius * (0.3 + 0.7 * thickness);
    float total = 1.0;
    for (int i = 0; i < 8; i++) {
        float angle = float(i) * 0.785398163;
        float2 dir = float2(cos(angle), sin(angle));
        color += background.sample(texSampler, baseUV + offset + dir * radius / windowSize);
        total += 1.0;
    }
    color /= total;

    color.rgb = color.rgb * 0.93 + 0.09;
    color.rgb += float3(0.05, 0.07, 0.11) * thickness;

    float rim = smoothstep(1.6, 0.0, abs(sdf + cornerRadius * 0.5)) * 0.30;
    color.rgb += float3(rim, rim, rim * 1.05);

    float aa = clamp(-sdf / 1.5 + 0.5, 0.0, 1.0);
    return float4(color.rgb, aa * 0.98);
}
