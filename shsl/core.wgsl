struct Uniforms { time: f32, size: f32, pad: vec2f }
@group(0) @binding(0) var<uniform> u: Uniforms;
@group(0) @binding(1) var<storage, read> font: array<u32, 256>;

struct Str { ch: array<u32, 48>, len: u32 }

const SIZE = vec2i(384, 288);
const CENTER = vec2i(192, 144);

var<private> px: vec2i;
var<private> col: u32;
var<private> t: f32;

struct VsOut { @builtin(position) pos: vec4f, @location(0) screen: vec2f }

@vertex
fn vsMain(@builtin(vertex_index) i: u32) -> VsOut {
    let uv = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    let screen = vec2f(uv.x, 1.0 - uv.y) * vec2f(SIZE);
    return VsOut(vec4f(uv * 2.0 - 1.0, 0.0, 1.0), screen);
}

@fragment
fn fsMain(v: VsOut) -> @location(0) vec4f {
    px = vec2i(v.screen);
    t = u.time;
    col = 0u;
    draw();
    return vec4f(PAL[col & 15u], 1.0);
}
