struct Uniforms { time: f32, size: f32, pad: vec2f }
@group(0) @binding(0) var<uniform> u: Uniforms;
@group(0) @binding(1) var<storage, read> font: array<u32, 256>;

struct Str { ch: array<u32, 48>, len: u32 }

const SIZE = vec2i(384, 288);
const CENTER = vec2i(192, 144);

var<private> px: vec2i;
var<private> col: u32;
var<private> t: f32;

const PAL = array<vec3f, 16>(
    vec3f(0.071,0.071,0.082), vec3f(0.118,0.133,0.188), vec3f(0.247,0.165,0.278), vec3f(0.145,0.251,0.204),
    vec3f(0.451,0.278,0.196), vec3f(0.322,0.333,0.380), vec3f(0.651,0.675,0.745), vec3f(0.922,0.910,0.878),
    vec3f(0.953,0.365,0.424), vec3f(0.961,0.584,0.314), vec3f(0.965,0.808,0.416), vec3f(0.557,0.835,0.525),
    vec3f(0.455,0.725,0.969), vec3f(0.737,0.576,0.953), vec3f(0.961,0.569,0.769), vec3f(0.969,0.745,0.616));
const BAYER = array<f32, 16>(0.,8.,2.,10., 12.,4.,14.,6., 3.,11.,1.,9., 15.,7.,13.,5.);

// cosine measured in turns: 1.0 is a full circle
fn wave(x: f32) -> f32 { return cos(x * 6.28318); }
fn cls(c: u32) { col = c; }
fn pset(x: i32, y: i32, c: u32) {
    if (px.x == x && px.y == y) { col = c; }
}
fn rectfill(x: i32, y: i32, w: i32, h: i32, c: u32) {
    if (all(px >= vec2i(x, y)) && all(px < vec2i(x + w, y + h))) { col = c; }
}
fn circfill(x: i32, y: i32, r: i32, c: u32) {
    let d = px - vec2i(x, y);
    if (d.x * d.x + d.y * d.y <= r * r) { col = c; }
}
// l = pixel inside the 6x8 glyph
fn glyph(code: u32, l: vec2i) -> bool {
    if (l.x > 5 || l.y > 7) { return false; }
    let row = font[(code & 127u) * 2u + u32(l.y) / 4u] >> (u32(l.y) % 4u * 8u);
    return ((row >> u32(7 - l.x)) & 1u) == 1u;
}
fn bigchr(code: u32, x: i32, y: i32, s: i32, c: u32) {
    let d = px - vec2i(x, y);
    if (d.x >= 0 && d.y >= 0 && glyph(code, d / s)) { col = c; }
}
fn chr(code: u32, x: i32, y: i32, c: u32) { bigchr(code, x, y, 1, c); }
fn heart(x: i32, y: i32, c: u32) {
    var rows = array<u32, 6>(0x36u, 0x7Fu, 0x7Fu, 0x3Eu, 0x1Cu, 0x08u);
    let l = px - vec2i(x, y);
    if (l.x < 0 || l.y < 0 || l.x > 6 || l.y > 5) { return; }
    if (((rows[l.y] >> u32(l.x)) & 1u) == 1u) { col = c; }
}
fn text(s: Str, x: i32, y: i32, c: u32) {
    if (px.y < y || px.y > y + 7) { return; }
    var v = s;
    for (var i = 0u; i < v.len; i++) { chr(v.ch[i], x + i32(i) * 6, y, c); }
}

// x that centers a string on the screen
fn centerx(s: Str) -> i32 { return CENTER.x - i32(s.len) * 3; }
fn ctext(s: Str, y: i32, c: u32) { text(s, centerx(s), y, c); }
// left edge of column i, with the screen split in n columns
fn column(i: i32, n: i32) -> i32 { return SIZE.x * i / n; }
// string centered inside column i of n
fn coltext(s: Str, i: i32, n: i32, y: i32, c: u32) {
    text(s, column(i, n) + (SIZE.x / n - i32(s.len) * 6) / 2, y, c);
}

fn rgb(color: vec3f) -> u32 {
    let q = vec2u(px) % vec2u(4u);
    let c = color + vec3f((BAYER[q.y * 4u + q.x] / 16.0 - 0.5) * 0.25);
    var best = 0u;
    for (var i = 1u; i < 16u; i++) {
        if (distance(c, PAL[i]) < distance(c, PAL[best])) { best = i; }
    }
    return best;
}

struct VsOut { @builtin(position) pos: vec4f, @location(0) screen: vec2f }

@vertex
fn vsMain(@builtin(vertex_index) i: u32) -> VsOut {
    let uv = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    let screen = vec2f(uv.x, 1.0 - uv.y) * vec2f(384.0, 288.0);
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
