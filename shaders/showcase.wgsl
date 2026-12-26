__logic__
fn sky() -> u32 {
  let n = noise(screenuv() * 6.0 + vec2f(t * 0.3, 0.0));
  return blend(black, dark_blue, n);
}

__shader__
draw {
  col = sky();
  wavytext("SHSL", CENTER.x - 12, 40, 4.0, pink);
  ctext("shader standard language", 60, light_gray);
  for i in 0..8 {
    let p = rot(vec2f(60.0, 0.0), t * 0.2 + f32(i) / 8.0);
    let q = CENTER + vec2i(p);
    line(CENTER.x, CENTER.y, q.x, q.y, dark_gray);
    circfill(q.x, q.y, 6, rainbow(i));
  }
  heart(CENTER.x - 3, CENTER.y - 4, red);
  coltext("TIME", 0, 3, 240, yellow);
  num(i32(t), 82, 240, white);
  coltext("HSV", 2, 3, 240, hsv(t * 0.1, 0.6, 1.0));
}
