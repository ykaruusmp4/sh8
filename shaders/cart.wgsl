struct Uniforms { time: f32, size: f32, pad: vec2f }
@group(0) @binding(0) var<uniform> u: Uniforms;

@vertex
fn vsMain(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f {
    let uv = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    return vec4f(uv * 2.0 - 1.0, 0.0, 1.0);
}

const PAL = array<vec3f, 16>(
    vec3f(0.071,0.071,0.082), vec3f(0.118,0.133,0.188), vec3f(0.247,0.165,0.278), vec3f(0.145,0.251,0.204),
    vec3f(0.451,0.278,0.196), vec3f(0.322,0.333,0.380), vec3f(0.651,0.675,0.745), vec3f(0.922,0.910,0.878),
    vec3f(0.953,0.365,0.424), vec3f(0.961,0.584,0.314), vec3f(0.965,0.808,0.416), vec3f(0.557,0.835,0.525),
    vec3f(0.455,0.725,0.969), vec3f(0.737,0.576,0.953), vec3f(0.961,0.569,0.769), vec3f(0.969,0.745,0.616));

const BAYER = array<f32, 16>(0.,8.,2.,10., 12.,4.,14.,6., 3.,11.,1.,9., 15.,7.,13.,5.);

@fragment
fn fsMain(@builtin(position) pos: vec4f) -> @location(0) vec4f {
    let p = floor(pos.xy / 2.0);
    let q = vec2u(p) % vec2u(4u);
    let d = (BAYER[q.y * 4u + q.x] / 16.0 - 0.5) * 0.25;
    let c = draw(p, u.time) + vec3f(d);
    var best = 0u;
    for (var i = 1u; i < 16u; i++) {
        if (distance(c, PAL[i]) < distance(c, PAL[best])) { best = i; }
    }
    return vec4f(PAL[best], 1.0);
}
