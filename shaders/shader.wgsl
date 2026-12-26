@group(0) @binding(0) var<storage, read> font: array<u32, 256>;
@group(0) @binding(1) var<storage, read> cells: array<u32, 2304>;

const PALETTE = array<vec3f, 16>(
    vec3f(0.071, 0.071, 0.082), // 0: black       (#121215 - fundo carvão suave)
    vec3f(0.118, 0.133, 0.188), // 1: dark_blue   (#1e2230 - ótimo pra barra de status/bg)
    vec3f(0.247, 0.165, 0.278), // 2: dark_purple (#3f2a47)
    vec3f(0.145, 0.251, 0.204), // 3: dark_green  (#254034)
    vec3f(0.451, 0.278, 0.196), // 4: brown       (#734732)
    vec3f(0.322, 0.333, 0.380), // 5: dark_gray   (#525561 - comentários/hints)
    vec3f(0.651, 0.675, 0.745), // 6: light_gray  (#a6acbe - texto secundário)
    vec3f(0.922, 0.910, 0.878), // 7: white       (#ebe8e0 - texto principal sem cansar vista)
    vec3f(0.953, 0.365, 0.424), // 8: red         (#f35d6c)
    vec3f(0.961, 0.584, 0.314), // 9: orange      (#f59550)
    vec3f(0.965, 0.808, 0.416), // 10: yellow     (#f6ce6a)
    vec3f(0.557, 0.835, 0.525), // 11: green      (#8ed586)
    vec3f(0.455, 0.725, 0.969), // 12: blue       (#74b9f7)
    vec3f(0.737, 0.576, 0.953), // 13: indigo     (#bc93f3)
    vec3f(0.961, 0.569, 0.769), // 14: pink       (#f591c4)
    vec3f(0.969, 0.745, 0.616), // 15: peach      (#f7be9d)
);

struct VsOut { @builtin(position) pos: vec4f, @location(0) screen: vec2f }

@vertex
fn vsMain(@builtin(vertex_index) i: u32) -> VsOut {
    let uv = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    let screen = vec2f(uv.x, 1.0 - uv.y) * vec2f(384.0, 288.0);
    return VsOut(vec4f(uv * 2.0 - 1.0, 0.0, 1.0), screen);
}

@fragment
fn fsMain(v: VsOut) -> @location(0) vec4f {
    let pixel = vec2u(v.screen);
    let glyphSize = vec2u(6u, 8u);
    let cell = pixel / glyphSize;
    let local = pixel % glyphSize;
    let raw = cells[cell.y * 64u + cell.x];
    let code = raw & 0x7Fu;
    let fg = (raw >> 8u) & 0xFu;
    let bg = (raw >> 12u) & 0xFu;
    let row = font[code * 2u + local.y / 4u] >> (local.y % 4u * 8u);
    let isOn = (row >> (7u - local.x)) & 1u;
    let color = select(PALETTE[bg], PALETTE[fg], isOn == 1u);
    return vec4f(color, 1.0);
}
