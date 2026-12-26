package main

import "core:mem"

Color :: enum u8 {
	Black      = 0,
	DarkBlue   = 1,
	DarkPurple = 2,
	DarkGreen  = 3,
	Brown      = 4,
	DarkGray   = 5,
	LightGray  = 6,
	White      = 7,
	Red        = 8,
	Orange     = 9,
	Yellow     = 10,
	Green      = 11,
	Blue       = 12,
	Indigo     = 13,
	Pink       = 14,
	Peach      = 15,
}

PackCell :: proc(ch: byte, fg: Color = .White, bg: Color = .Black) -> u32 {
	return u32(ch & 0x7F) | (u32(fg) << 8) | (u32(bg) << 12)
}

Terminal :: struct {
	cells:   [GridSize]u32,
	lineLen: [GridRows]int,
	cursorX: int,
	cursorY: int,
	fg:      Color,
	bg:      Color,
	dirty:   bool,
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
	lastRowStart := (GridRows - 1) * GridCols
	for x in 0 ..< GridCols {
		t.cells[lastRowStart + x] = PackCell(' ')
	}
	t.lineLen[GridRows - 1] = 0
	t.cursorY = GridRows - 1
	t.dirty = true
}

NewLine :: proc(t: ^Terminal) {
	t.cursorX = 0
	t.cursorY += 1
	if t.cursorY >= GridRows {
		ScrollUp(t)
	}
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
	if t.cursorX > t.lineLen[t.cursorY] {
		t.lineLen[t.cursorY] = t.cursorX
	}
	if t.cursorX >= GridCols {
		NewLine(t)
	}
	t.dirty = true
}

PutString :: proc(t: ^Terminal, s: string) {
	for i in 0 ..< len(s) {
		PutChar(t, s[i])
	}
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
