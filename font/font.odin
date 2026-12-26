package font

GlyphWidth :: 6
GlyphHeight :: 8
GlyphCount :: 128

FontData := #load("../assets/codeyk.bin")

// 2 words per glyph, 4 rows each, one byte per row (msb = leftmost pixel)
PackFont :: proc() -> (glyphs: [GlyphCount * 2]u32) {
	assert(len(FontData) == GlyphCount * GlyphHeight, "codeyk.bin should be 1024 bytes")
	for row, i in FontData do glyphs[i / 4] |= u32(row) << uint((i % 4) * 8)
	return
}
