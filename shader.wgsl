@group(0) @binding(0) var<storage, read> font: array<u32, 128>;
@group(0) @binding(1) var<storage, read> cells: array<u32, 1536>;

const PALETTE = array<vec3f, 16>(
    vec3f(0.000, 0.000, 0.000), // 0: black
    vec3f(0.114, 0.169, 0.325), // 1: dark_blue
    vec3f(0.494, 0.145, 0.325), // 2: dark_purple
    vec3f(0.000, 0.529, 0.318), // 3: dark_green
    vec3f(0.671, 0.322, 0.212), // 4: brown
    vec3f(0.373, 0.341, 0.310), // 5: dark_gray
    vec3f(0.761, 0.765, 0.780), // 6: light_gray
    vec3f(1.000, 0.945, 0.910), // 7: white
    vec3f(1.000, 0.000, 0.302), // 8: red
    vec3f(1.000, 0.639, 0.000), // 9: orange
    vec3f(1.000, 0.925, 0.153), // 10: yellow
    vec3f(0.000, 0.894, 0.212), // 11: green
    vec3f(0.161, 0.678, 1.000), // 12: blue
    vec3f(0.514, 0.463, 0.612), // 13: indigo
    vec3f(1.000, 0.467, 0.659), // 14: pink
    vec3f(1.000, 0.800, 0.667), // 15: peach
);

@vertex
fn vsMain(@builtin(vertex_index) vertexIndex: u32) -> @builtin(position) vec4f {
    let uv = vec2f(f32((vertexIndex << 1u) & 2u), f32(vertexIndex & 2u));
    return vec4f(uv * 2.0 - 1.0, 0.0, 1.0);
}

@fragment
fn fsMain(@builtin(position) position: vec4f) -> @location(0) vec4f {
    let pixel = vec2u(position.xy) / 2u; // PixelScale
    let glyphSize = vec2u(4u, 6u);
    let cell = pixel / glyphSize;
    let local = pixel % glyphSize;
    let raw = cells[cell.y * 48u + cell.x];
    let code = raw & 0x7Fu;
    let fg = (raw >> 8u) & 0xFu;
    let bg = (raw >> 12u) & 0xFu;
    let isOn = (font[code] >> (local.y * 4u + local.x)) & 1u;
    let color = select(PALETTE[bg], PALETTE[fg], isOn == 1u);
    return vec4f(color, 1.0);
}
