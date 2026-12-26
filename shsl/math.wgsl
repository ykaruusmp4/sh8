const PI = 3.14159265;
const TAU = 6.28318531;

// angles are measured in turns: 1.0 is a full circle
fn wave(x: f32) -> f32 { return cos(x * TAU); }
fn wave01(x: f32) -> f32 { return wave(x) * 0.5 + 0.5; }
fn remap(v: f32, a: f32, b: f32, c: f32, d: f32) -> f32 { return c + (v - a) / (b - a) * (d - c); }
fn rot(p: vec2f, turns: f32) -> vec2f {
    let c = cos(turns * TAU);
    let s = sin(turns * TAU);
    return vec2f(p.x * c - p.y * s, p.x * s + p.y * c);
}

// current pixel: 0..1 across the screen / centered, y from -1 to 1
fn screenuv() -> vec2f { return vec2f(px) / vec2f(SIZE); }
fn centered() -> vec2f { return vec2f(px - CENTER) / f32(CENTER.y); }

fn hash(p: vec2f) -> f32 {
    let h = dot(p, vec2f(127.1, 311.7));
    return fract(sin(h) * 43758.5453);
}
fn noise(p: vec2f) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let k = f * f * (3.0 - 2.0 * f);
    let top = mix(hash(i), hash(i + vec2f(1.0, 0.0)), k.x);
    let bottom = mix(hash(i + vec2f(0.0, 1.0)), hash(i + vec2f(1.0, 1.0)), k.x);
    return mix(top, bottom, k.y);
}

// signed distances: negative means inside
fn sdcircle(p: vec2f, r: f32) -> f32 { return length(p) - r; }
fn sdbox(p: vec2f, half: vec2f) -> f32 {
    let d = abs(p) - half;
    return length(max(d, vec2f(0.0))) + min(max(d.x, d.y), 0.0);
}
