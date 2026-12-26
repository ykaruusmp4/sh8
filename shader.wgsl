@group(0) @binding(0) var<storage, read> font: array<u32, 128>;
@group(0) @binding(1) var<storage, read> cells: array<u32, 1536>;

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
    let code = cells[cell.y * 48u + cell.x] & 0x7Fu;
    let isOn = (font[code] >> (local.y * 4u + local.x)) & 1u;
    return vec4f(vec3f(f32(isOn)), 1.0);
}
