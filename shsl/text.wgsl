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

fn bigtext(s: Str, x: i32, y: i32, scale: i32, c: u32) {
    if (px.y < y || px.y >= y + 8 * scale) { return; }
    var v = s;
    for (var i = 0u; i < v.len; i++) { bigchr(v.ch[i], x + i32(i) * 6 * scale, y, scale, c); }
}
fn text(s: Str, x: i32, y: i32, c: u32) { bigtext(s, x, y, 1, c); }
// text with a 1px drop shadow
fn stext(s: Str, x: i32, y: i32, c: u32) {
    text(s, x + 1, y + 1, 5u);
    text(s, x, y, c);
}
// each letter goes up and down, amp in pixels
fn wavytext(s: Str, x: i32, y: i32, amp: f32, c: u32) {
    var v = s;
    for (var i = 0u; i < v.len; i++) {
        let dy = i32(floor(wave(t + f32(i) * 0.1) * amp));
        chr(v.ch[i], x + i32(i) * 6, y + dy, c);
    }
}
// draws an integer
fn num(value: i32, x: i32, y: i32, c: u32) {
    var n = abs(value);
    var digits = 1;
    for (var m = n; m >= 10; m /= 10) { digits++; }
    var left = x;
    if (value < 0) { chr(45u, x, y, c); left += 6; }
    for (var i = digits - 1; i >= 0; i--) {
        chr(48u + u32(n % 10), left + i * 6, y, c);
        n /= 10;
    }
}
