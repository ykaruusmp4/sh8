// x that centers a string on the screen
fn centerx(s: Str) -> i32 { return CENTER.x - i32(s.len) * 3; }
fn ctext(s: Str, y: i32, c: u32) { text(s, centerx(s), y, c); }
// left edge of column i, with the screen split in n columns
fn column(i: i32, n: i32) -> i32 { return SIZE.x * i / n; }
// string centered inside column i of n
fn coltext(s: Str, i: i32, n: i32, y: i32, c: u32) {
    text(s, column(i, n) + (SIZE.x / n - i32(s.len) * 6) / 2, y, c);
}
