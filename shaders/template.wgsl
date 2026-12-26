__logic__
fn background() -> u32 {
  let uv = vec2f(px) / vec2f(SIZE);
  return rgb(vec3f(uv.x * 0.4, uv.y * 0.3, 0.4 + 0.2 * wave(t * 0.2)));
}

__shader__
draw {
  col = background();
  ctext("NEW CART", CENTER.y - 4, 7u);
}
