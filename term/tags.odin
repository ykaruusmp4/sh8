package term

import "core:strings"

@(private)
CharAt :: proc(t: ^Terminal, x: int) -> byte {
	return byte(t.cells[t.cursorY * GridCols + x] & 0x7F)
}

@(private)
TagColor :: proc(name: string, fallback: Color) -> (Color, bool) {
	if name == "none" do return fallback, true
	return ParseColor(name)
}

// consumes a "(fg/bg):" tag ending at the cursor
@(private)
ApplyTag :: proc(t: ^Terminal) -> bool {
	if t.cursorX < 4 || CharAt(t, t.cursorX - 2) != ')' do return false

	closeX := t.cursorX - 2
	openX := -1
	for x := closeX - 1; x >= 0; x -= 1 {
		c := CharAt(t, x)
		if c == '(' {
			openX = x
			break
		}
		if c == ' ' || c == ')' || c == ':' do break
	}
	if openX == -1 do return false

	buf: [24]byte
	tagLen := closeX - openX - 1
	if tagLen <= 0 || tagLen > len(buf) do return false
	for k in 0 ..< tagLen do buf[k] = CharAt(t, openX + 1 + k)
	tag := string(buf[:tagLen])

	fg, bg := t.fg, t.bg
	ok: bool
	if slash := strings.index_byte(tag, '/'); slash != -1 {
		okBg: bool
		fg, ok = TagColor(tag[:slash], .White)
		bg, okBg = TagColor(tag[slash + 1:], .Black)
		ok = ok && okBg
	} else {
		fg, ok = TagColor(tag, .White)
	}
	if !ok do return false

	for x in openX ..< t.cursorX do t.cells[t.cursorY * GridCols + x] = PackCell(' ', t.fg, t.bg)
	t.cursorX = openX
	t.lineLen[t.cursorY] = openX
	t.fg, t.bg = fg, bg
	t.dirty = true
	return true
}
