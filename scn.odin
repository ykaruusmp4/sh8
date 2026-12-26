package main

import "core:fmt"
import "core:strings"
import sdl "vendor:sdl3"

ScnMode :: enum {
	Normal,
	Insert,
	Visual,
	Command,
}

Scn :: struct {
	active:   bool,
	term:     ^Terminal,
	fs:       ^VirtualFS,
	fileName: [MaxFileName]byte,
	nameLen:  int,
	buf:      [MaxFileSize]byte,
	bufLen:   int,
	cursor:   int,
	scrollY:  int,
	mode:     ScnMode,
	cmdBuf:   [32]byte,
	cmdLen:   int,
}

OpenScn :: proc(ed: ^Scn, term: ^Terminal, fs: ^VirtualFS, name: string) {
	ed.active = true
	ed.term = term
	ed.fs = fs
	ed.nameLen = min(len(name), MaxFileName)
	copy(ed.fileName[:], name[:ed.nameLen])
	ed.cursor = 0
	ed.scrollY = 0
	ed.mode = .Normal
	ed.cmdLen = 0

	if f := FindFile(fs, string(ed.fileName[:ed.nameLen])); f != nil {
		ed.bufLen = f.size
		copy(ed.buf[:], f.data[:f.size])
	} else {
		ed.bufLen = 0
	}
	RenderScn(ed)
}

ScnCursorCoords :: proc(ed: ^Scn) -> (col, row: int) {
	for i := 0; i < ed.cursor && i < ed.bufLen; i += 1 {
		if ed.buf[i] == '\n' {
			row += 1
			col = 0
		} else {
			col += 1
		}
	}
	return
}

ScnKeyDown :: proc(ed: ^Scn, key: sdl.Keycode) {
	if ed.mode == .Command {
		switch key {
		case sdl.K_ESCAPE:
			ed.mode = .Normal
			ed.cmdLen = 0
		case sdl.K_BACKSPACE:
			if ed.cmdLen > 0 {
				ed.cmdLen -= 1
			} else {
				ed.mode = .Normal
			}
		case sdl.K_RETURN, sdl.K_KP_ENTER:
			cmd := strings.trim_space(string(ed.cmdBuf[:ed.cmdLen]))
			ed.cmdLen = 0
			ed.mode = .Normal
			if cmd == "q" {
				ed.active = false
				InitTerminal(ed.term)
				PutString(ed.term, "(green):> (white):")
				return
			}
		}
		RenderScn(ed)
	}
}

ScnPutText :: proc(ed: ^Scn, text: string) {
	if ed.mode == .Normal {
		if len(text) > 0 && text[0] == ':' {
			ed.mode = .Command
			ed.cmdLen = 0
			RenderScn(ed)
		}
		return
	}
	if ed.mode == .Command {
		for i in 0 ..< len(text) {
			ch := text[i]
			if ch >= 32 && ch <= 126 && ed.cmdLen < len(ed.cmdBuf) {
				ed.cmdBuf[ed.cmdLen] = ch
				ed.cmdLen += 1
			}
		}
		RenderScn(ed)
	}
}

RenderScn :: proc(ed: ^Scn) {
	viewRows := GridRows - 1
	col, row := ScnCursorCoords(ed)
	if row < ed.scrollY do ed.scrollY = row
	if row >= ed.scrollY + viewRows do ed.scrollY = row - viewRows + 1

	for &c in ed.term.cells do c = PackCell(' ')
	ed.term.lineLen = {}

	curRow, curCol := 0, 0
	for i := 0; i < ed.bufLen; i += 1 {
		ch := ed.buf[i]
		if ch == '\n' {
			curRow += 1
			curCol = 0
			continue
		}
		screenY := curRow - ed.scrollY
		if screenY >= 0 && screenY < viewRows && curCol < GridCols {
			ed.term.cells[screenY * GridCols + curCol] = PackCell(ch, .White, .Black)
		}
		curCol += 1
	}

	statusY := GridRows - 1
	for x in 0 ..< GridCols {
		ed.term.cells[statusY * GridCols + x] = PackCell(' ', .White, .DarkBlue)
	}

	ed.term.cursorX = 0
	ed.term.cursorY = statusY
	ed.term.fg = .White
	ed.term.bg = .DarkBlue

	if ed.mode == .Command {
		PutChar(ed.term, ':')
		PutString(ed.term, string(ed.cmdBuf[:ed.cmdLen]))
	} else {
		PutString(ed.term, "(black/yellow): NORMAL (white/dark_blue): ")
		PutString(ed.term, string(ed.fileName[:ed.nameLen]))
		PutString(ed.term, fmt.tprintf(" %d:%d", row + 1, col + 1))
		ed.term.cursorX = min(col, GridCols - 1)
		ed.term.cursorY = clamp(row - ed.scrollY, 0, viewRows - 1)
		ed.term.fg = .Yellow
		ed.term.bg = .Black
	}
	ed.term.dirty = true
}
