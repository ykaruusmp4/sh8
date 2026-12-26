package term

import "core:mem"

GridCols :: 64
GridRows :: 36
GridSize :: GridCols * GridRows

Terminal :: struct {
	cells:    [GridSize]u32,
	lineLen:  [GridRows]int,
	cursorX:  int,
	cursorY:  int,
	fg:       Color,
	bg:       Color,
	dirty:    bool,
	scrolled: int,
}

InitTerminal :: proc(t: ^Terminal) {
	t.fg = .White
	t.bg = .Black
	for &c in t.cells do c = PackCell(' ')
	t.lineLen = {}
	t.cursorX = 0
	t.cursorY = 0
	t.dirty = true
}

ScrollUp :: proc(t: ^Terminal) {
	mem.copy(&t.cells[0], &t.cells[GridCols], (GridRows - 1) * GridCols * size_of(u32))
	mem.copy(&t.lineLen[0], &t.lineLen[1], (GridRows - 1) * size_of(int))
	for x in 0 ..< GridCols do t.cells[(GridRows - 1) * GridCols + x] = PackCell(' ')
	t.lineLen[GridRows - 1] = 0
	t.cursorY = GridRows - 1
	t.dirty = true
	t.scrolled += 1
}

NewLine :: proc(t: ^Terminal) {
	t.cursorX = 0
	t.cursorY += 1
	if t.cursorY >= GridRows do ScrollUp(t)
	t.dirty = true
}

PutChar :: proc(t: ^Terminal, ch: byte) {
	if ch == '\n' {
		NewLine(t)
		return
	}
	if ch < 32 || ch > 126 do return

	t.cells[t.cursorY * GridCols + t.cursorX] = PackCell(ch, t.fg, t.bg)
	t.cursorX += 1
	t.lineLen[t.cursorY] = max(t.lineLen[t.cursorY], t.cursorX)

	if ch == ':' && ApplyTag(t) do return
	if t.cursorX >= GridCols do NewLine(t)
	t.dirty = true
}

PutString :: proc(t: ^Terminal, s: string) {
	for i in 0 ..< len(s) do PutChar(t, s[i])
}

Backspace :: proc(t: ^Terminal) {
	if t.cursorX > 0 {
		t.cursorX -= 1
		t.cells[t.cursorY * GridCols + t.cursorX] = PackCell(' ')
		t.lineLen[t.cursorY] = t.cursorX
	} else if t.cursorY > 0 {
		t.cursorY -= 1
		t.cursorX = t.lineLen[t.cursorY]
		if t.cursorX == GridCols {
			t.cursorX -= 1
			t.cells[t.cursorY * GridCols + t.cursorX] = PackCell(' ')
			t.lineLen[t.cursorY] = t.cursorX
		}
	} else {
		return
	}
	t.dirty = true
}
