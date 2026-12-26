draw {
  cls(0u);
  var s = "HELLO WORLD";
  for layer in 0..8 {
    let c = u32(14 - layer);
    for i in 0..s.len {
      let lag = t * 30.0 + f32(i + 1) * 4.0 - f32(c) * 2.0;
      let x = 126 + i * 12 + i32(wave(lag / 90.0) * 3.0);
      let y = 95 + i32(c) + i32(wave(lag / 50.0) * 5.0);
      bigchr(s.ch[i], x, y, 2, c);
    }
  }
  text("THIS IS SHCON", 153, 154, 14u);
  text("Powered by YkaruusMp4", 129, 166, 12u);
  heart(188, 182, 8u);
}
