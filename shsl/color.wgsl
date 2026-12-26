const PAL = array<vec3f, 16>(
    vec3f(0.071,0.071,0.082), vec3f(0.118,0.133,0.188), vec3f(0.247,0.165,0.278), vec3f(0.145,0.251,0.204),
    vec3f(0.451,0.278,0.196), vec3f(0.322,0.333,0.380), vec3f(0.651,0.675,0.745), vec3f(0.922,0.910,0.878),
    vec3f(0.953,0.365,0.424), vec3f(0.961,0.584,0.314), vec3f(0.965,0.808,0.416), vec3f(0.557,0.835,0.525),
    vec3f(0.455,0.725,0.969), vec3f(0.737,0.576,0.953), vec3f(0.961,0.569,0.769), vec3f(0.969,0.745,0.616));
const BAYER = array<f32, 16>(0.,8.,2.,10., 12.,4.,14.,6., 3.,11.,1.,9., 15.,7.,13.,5.);

const black = 0u;       const dark_blue = 1u;
const dark_purple = 2u; const dark_green = 3u;
const brown = 4u;       const dark_gray = 5u;
const light_gray = 6u;  const white = 7u;
const red = 8u;         const orange = 9u;
const yellow = 10u;     const green = 11u;
const blue = 12u;       const indigo = 13u;
const pink = 14u;       const peach = 15u;

// dither threshold of the current pixel, 0..1
fn bayer() -> f32 {
    let q = vec2u(px) % vec2u(4u);
    return (BAYER[q.y * 4u + q.x] + 0.5) / 16.0;
}
// dithered blend between two palette colors, k in 0..1
fn blend(a: u32, b: u32, k: f32) -> u32 { return select(a, b, k > bayer()); }

// any rgb color -> dithered palette index
fn rgb(color: vec3f) -> u32 {
    let c = color + vec3f((bayer() - 0.5) * 0.25);
    var best = 0u;
    for (var i = 1u; i < 16u; i++) {
        if (distance(c, PAL[i]) < distance(c, PAL[best])) { best = i; }
    }
    return best;
}
// hue in turns, saturation and value in 0..1
fn hsv(h: f32, s: f32, v: f32) -> u32 {
    let k = clamp(abs(fract(vec3f(h) + vec3f(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, vec3f(0.0), vec3f(1.0));
    return rgb(v * mix(vec3f(1.0), k, s));
}
fn rainbow(i: i32) -> u32 { return 8u + u32(((i % 8) + 8) % 8); }
