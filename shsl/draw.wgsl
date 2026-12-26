fn cls(c: u32) { col = c; }
fn pset(x: i32, y: i32, c: u32) {
    if (px.x == x && px.y == y) { col = c; }
}
fn rectfill(x: i32, y: i32, w: i32, h: i32, c: u32) {
    if (all(px >= vec2i(x, y)) && all(px < vec2i(x + w, y + h))) { col = c; }
}
fn rect(x: i32, y: i32, w: i32, h: i32, c: u32) {
    let inside = all(px >= vec2i(x, y)) && all(px < vec2i(x + w, y + h));
    let core = all(px > vec2i(x, y)) && all(px < vec2i(x + w - 1, y + h - 1));
    if (inside && !core) { col = c; }
}
fn circfill(x: i32, y: i32, r: i32, c: u32) {
    let d = px - vec2i(x, y);
    if (d.x * d.x + d.y * d.y <= r * r) { col = c; }
}
fn circ(x: i32, y: i32, r: i32, c: u32) {
    if (abs(length(vec2f(px - vec2i(x, y))) - f32(r)) < 0.5) { col = c; }
}
fn line(x0: i32, y0: i32, x1: i32, y1: i32, c: u32) {
    let a = vec2f(vec2i(x0, y0));
    let ab = vec2f(vec2i(x1, y1)) - a;
    let p = vec2f(px) - a;
    let h = clamp(dot(p, ab) / max(dot(ab, ab), 1.0), 0.0, 1.0);
    if (length(p - ab * h) < 0.6) { col = c; }
}
fn heart(x: i32, y: i32, c: u32) { chr(3u, x, y, c); }
