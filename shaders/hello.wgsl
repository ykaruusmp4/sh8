fn draw() {
  cls(0u);
  var s = "HELLO WORLD";
  for (var c = 14u; c >= 7u; c--) {
    for (var i = 0u; i < s.len; i++) {
      let t1 = t * 30.0 + f32(i + 1u) * 4.0 - f32(c) * 2.0;
      let x = 80 + i32(i) * 8 + i32(floor(cos(t1 / 90.0 * 6.28318) * 3.0));
      let y = 63 + i32(c) + i32(floor(cos(t1 / 50.0 * 6.28318) * 5.0));
      bigchr(s.ch[i], x, y, 2, c);
    }
  }
  text("THIS IS SHCON", 102, 102, 14u);
  text("Powered by YkaruusMp4", 86, 112, 12u);
  heart(125, 122, 8u);
}
