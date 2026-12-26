package main

import "core:mem"

Terminal :: struct {
	cells:   [GridSize]u32,
	cursorX: int,
	cursorY: int,
	dirty:   bool,
}

InitTerminal :: proc(t: ^Terminal) {
	for &c in t.cells do c = ' '
	t.cursorX = 0
	t.cursorY = 0
	t.dirty = true
}

ScrollUp :: proc(t: ^Terminal) {
	mem.copy(&t.cells[0], &t.cells[GridCols], (GridRows - 1) * GridCols * size_of(u32))
	lastRowStart := (GridRows - 1) * GridCols
	for x in 0 ..< GridCols {
		t.cells[lastRowStart + x] = ' '
	}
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

	t.cells[t.cursorY * GridCols + t.cursorX] = u32(ch)
	t.cursorX += 1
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
	} else if t.cursorY > 0 {
		t.cursorY -= 1
		t.cursorX = GridCols - 1
	} else {
		return
	}
	t.cells[t.cursorY * GridCols + t.cursorX] = ' '
	t.dirty = true
}
