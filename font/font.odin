package font

GlyphWidth :: 4
GlyphHeight :: 6
GlyphCount :: 128

FontData := #load("../assets/yk_4x6.bin")

PackFont :: proc() -> (glyphs: [GlyphCount]u32) {
	assert(len(FontData) == GlyphCount * GlyphHeight, "yk_4x6.bin should be 768 bytes")
	for code in 0 ..< GlyphCount {
		for y in 0 ..< GlyphHeight {
			row := FontData[code * GlyphHeight + y]
			for x in 0 ..< GlyphWidth {
				if (row >> uint(7 - x)) & 1 == 1 {
					glyphs[code] |= 1 << uint(y * GlyphWidth + x)
				}
			}
		}
	}
	return
}
