package main

import "core:mem"

Terminal :: struct {
	cells:   [GridSize]u32,
	lineLen: [GridRows]int,
	cursorX: int,
	cursorY: int,
	dirty:   bool,
}

InitTerminal :: proc(t: ^Terminal) {
	for &c in t.cells do c = ' '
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
		t.cells[lastRowStart + x] = ' '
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

	t.cells[t.cursorY * GridCols + t.cursorX] = u32(ch)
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
		t.cells[t.cursorY * GridCols + t.cursorX] = ' '
		t.lineLen[t.cursorY] = t.cursorX
	} else if t.cursorY > 0 {
		t.cursorY -= 1
		t.cursorX = t.lineLen[t.cursorY]
		// Se a linha anterior estava cheia (48 chars), apaga o último caractere pra voltar nela
		if t.cursorX == GridCols {
			t.cursorX -= 1
			t.cells[t.cursorY * GridCols + t.cursorX] = ' '
			t.lineLen[t.cursorY] = t.cursorX
		}
	} else {
		return
	}
	t.dirty = true
}
