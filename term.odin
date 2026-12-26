package main

import "core:mem"
import "core:strings"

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

ParseColor :: proc(name: string) -> (Color, bool) {
	switch name {
	case "black":
		return .Black, true
	case "dark_blue":
		return .DarkBlue, true
	case "dark_purple":
		return .DarkPurple, true
	case "dark_green":
		return .DarkGreen, true
	case "brown":
		return .Brown, true
	case "dark_gray":
		return .DarkGray, true
	case "light_gray":
		return .LightGray, true
	case "white":
		return .White, true
	case "red":
		return .Red, true
	case "orange":
		return .Orange, true
	case "yellow":
		return .Yellow, true
	case "green":
		return .Green, true
	case "blue":
		return .Blue, true
	case "indigo":
		return .Indigo, true
	case "pink":
		return .Pink, true
	case "peach":
		return .Peach, true
	}
	return .White, false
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

	if ch == ':' && t.cursorX >= 4 && t.cells[t.cursorY * GridCols + t.cursorX - 2] & 0x7F == ')' {
		closeX := t.cursorX - 2
		openX := -1
		for x := closeX - 1; x >= 0; x -= 1 {
			c := byte(t.cells[t.cursorY * GridCols + x] & 0x7F)
			if c == '(' {
				openX = x
				break
			}
			if c == ' ' || c == ')' || c == ':' do break
		}
		if openX != -1 {
			buf: [16]byte
			tagLen := closeX - (openX + 1)
			if tagLen > 0 && tagLen <= len(buf) {
				for k in 0 ..< tagLen {
					buf[k] = byte(t.cells[t.cursorY * GridCols + openX + 1 + k] & 0x7F)
				}
				tagStr := string(buf[:tagLen])
				fg, bg := t.fg, t.bg
				valid := false
				parseFg := proc(s: string) -> (Color, bool) {
					if s == "none" do return .White, true
					return ParseColor(s)
				}
				parseBg := proc(s: string) -> (Color, bool) {
					if s == "none" do return .Black, true
					return ParseColor(s)
				}

				if slash := strings.index_byte(tagStr, '/'); slash != -1 {
					if f, okF := parseFg(tagStr[:slash]); okF {
						if b, okB := parseBg(tagStr[slash + 1:]); okB {
							fg, bg, valid = f, b, true
						}
					}
				} else if f, okF := parseFg(tagStr); okF {
					fg, valid = f, true
				}

				if valid {
					for x := openX; x < t.cursorX; x += 1 {
						t.cells[t.cursorY * GridCols + x] = PackCell(' ', t.fg, t.bg)
					}
					t.cursorX = openX
					t.lineLen[t.cursorY] = openX
					t.fg = fg
					t.bg = bg
					t.dirty = true
					return
				}
			}
		}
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

GridCols :: 48
GridRows :: 32
GridSize :: GridCols * GridRows
