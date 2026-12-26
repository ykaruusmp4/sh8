package main

import "term"
import "vfs"
import "core:fmt"
import "core:strconv"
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
	terminal:     ^term.Terminal,
	fs:       ^vfs.VirtualFS,
	fileName: [vfs.MaxFileName]byte,
	nameLen:  int,
	buf:      [vfs.MaxFileSize]byte,
	bufLen:   int,
	cursor:   int,
	scrollY:  int,
	mode:     ScnMode,
	cmdBuf:   [32]byte,
	cmdLen:   int,
	pendingG: bool,
}

OpenScn :: proc(ed: ^Scn, terminal: ^term.Terminal, fs: ^vfs.VirtualFS, name: string) {
	ed.active = true
	ed.terminal = terminal
	ed.fs = fs
	ed.nameLen = min(len(name), vfs.MaxFileName)
	copy(ed.fileName[:], name[:ed.nameLen])
	ed.cursor = 0
	ed.scrollY = 0
	ed.mode = .Normal
	ed.cmdLen = 0
	ed.pendingG = false

	if f := vfs.FindFile(fs, string(ed.fileName[:ed.nameLen])); f != nil {
		eLen := min(f.size, vfs.MaxFileSize)
		ed.bufLen = eLen
		copy(ed.buf[:], f.data[:eLen])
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

InsertByte :: proc(ed: ^Scn, ch: byte) {
	if ed.bufLen >= vfs.MaxFileSize do return
	for i := ed.bufLen; i > ed.cursor; i -= 1 {
		ed.buf[i] = ed.buf[i - 1]
	}
	ed.buf[ed.cursor] = ch
	ed.bufLen += 1
	ed.cursor += 1
}

MoveCursorVert :: proc(ed: ^Scn, delta: int) {
	col, row := ScnCursorCoords(ed)
	targetRow := max(0, row + delta)
	if targetRow == row do return

	curRow := 0
	lineStart := 0
	found := targetRow == 0

	if !found {
		for i := 0; i < ed.bufLen; i += 1 {
			if ed.buf[i] == '\n' {
				curRow += 1
				if curRow == targetRow {
					lineStart = i + 1
					found = true
					break
				}
			}
		}
	}

	if !found do return

	lineEnd := lineStart
	for lineEnd < ed.bufLen && ed.buf[lineEnd] != '\n' {
		lineEnd += 1
	}
	ed.cursor = min(lineStart + col, lineEnd)
}

JumpToLine :: proc(ed: ^Scn, target1Based: int) {
	targetRow := max(0, target1Based - 1)
	curRow := 0
	for i := 0; i <= ed.bufLen; i += 1 {
		if curRow == targetRow {
			ed.cursor = i
			return
		}
		if i < ed.bufLen && ed.buf[i] == '\n' do curRow += 1
	}
	ed.cursor = ed.bufLen
}

IsWordChar :: proc(ch: byte) -> bool {
	return(
		(ch >= 'a' && ch <= 'z') ||
		(ch >= 'A' && ch <= 'Z') ||
		(ch >= '0' && ch <= '9') ||
		ch == '_' \
	)
}

MoveWordForward :: proc(ed: ^Scn) {
	i := ed.cursor
	if i >= ed.bufLen do return
	if IsWordChar(ed.buf[i]) {
		for i < ed.bufLen && IsWordChar(ed.buf[i]) do i += 1
	} else if ed.buf[i] != ' ' && ed.buf[i] != '\n' {
		for i < ed.bufLen && !IsWordChar(ed.buf[i]) && ed.buf[i] != ' ' && ed.buf[i] != '\n' do i += 1
	}
	for i < ed.bufLen && (ed.buf[i] == ' ' || ed.buf[i] == '\n') do i += 1
	ed.cursor = i
}

MoveWordBackward :: proc(ed: ^Scn) {
	i := ed.cursor
	if i <= 0 do return
	i -= 1
	for i > 0 && (ed.buf[i] == ' ' || ed.buf[i] == '\n') do i -= 1
	if IsWordChar(ed.buf[i]) {
		for i > 0 && IsWordChar(ed.buf[i - 1]) do i -= 1
	} else {
		for i > 0 && !IsWordChar(ed.buf[i - 1]) && ed.buf[i - 1] != ' ' && ed.buf[i - 1] != '\n' do i -= 1
	}
	ed.cursor = i
}

ScnKeyDown :: proc(ed: ^Scn, key: sdl.Keycode) {
	switch ed.mode {
	case .Normal, .Visual:
		switch key {
		case sdl.K_LEFT:
			if ed.cursor > 0 && ed.buf[ed.cursor - 1] != '\n' do ed.cursor -= 1
		case sdl.K_RIGHT:
			if ed.cursor < ed.bufLen && ed.buf[ed.cursor] != '\n' do ed.cursor += 1
		case sdl.K_UP:
			MoveCursorVert(ed, -1)
		case sdl.K_DOWN:
			MoveCursorVert(ed, 1)
		}
	case .Insert:
		switch key {
		case sdl.K_ESCAPE:
			ed.mode = .Normal
			if ed.cursor > 0 && ed.buf[ed.cursor - 1] != '\n' {
				ed.cursor -= 1
			}
		case sdl.K_RETURN, sdl.K_KP_ENTER:
			InsertByte(ed, '\n')
		case sdl.K_BACKSPACE:
			if ed.cursor > 0 {
				for i := ed.cursor - 1; i < ed.bufLen - 1; i += 1 {
					ed.buf[i] = ed.buf[i + 1]
				}
				ed.bufLen -= 1
				ed.cursor -= 1
			}
		}
	case .Command:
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
			if cmd == "w" || cmd == "wq" {
				vfs.WriteFile(ed.fs, string(ed.fileName[:ed.nameLen]), string(ed.buf[:ed.bufLen]))
			}
			if cmd == "q" || cmd == "wq" {
				ed.active = false
				term.InitTerminal(ed.terminal)
				return
			}
			if lineNum, ok := strconv.parse_int(cmd); ok && lineNum > 0 {
				JumpToLine(ed, lineNum)
			}
		}
	}
	RenderScn(ed)
}

ScnPutText :: proc(ed: ^Scn, text: string) {
	if len(text) == 0 do return

	switch ed.mode {
	case .Normal:
		ch := text[0]
		if ed.pendingG {
			ed.pendingG = false
			if ch == 'g' {
				ed.cursor = 0
			}
			RenderScn(ed)
			return
		}
		switch ch {
		case 'h':
			if ed.cursor > 0 && ed.buf[ed.cursor - 1] != '\n' do ed.cursor -= 1
		case 'l':
			if ed.cursor < ed.bufLen && ed.buf[ed.cursor] != '\n' do ed.cursor += 1
		case 'k':
			MoveCursorVert(ed, -1)
		case 'j':
			MoveCursorVert(ed, 1)
		case 'w':
			MoveWordForward(ed)
		case 'b':
			MoveWordBackward(ed)
		case '0':
			for ed.cursor > 0 && ed.buf[ed.cursor - 1] != '\n' do ed.cursor -= 1
		case '$':
			for ed.cursor < ed.bufLen && ed.buf[ed.cursor] != '\n' do ed.cursor += 1
		case 'g':
			ed.pendingG = true
		case 'G':
			ed.cursor = ed.bufLen
		case ':':
			ed.mode = .Command
			ed.cmdLen = 0
		case 'i':
			ed.mode = .Insert
		case 'a':
			if ed.cursor < ed.bufLen && ed.buf[ed.cursor] != '\n' {
				ed.cursor += 1
			}
			ed.mode = .Insert
		case 'o':
			for ed.cursor < ed.bufLen && ed.buf[ed.cursor] != '\n' do ed.cursor += 1
			InsertByte(ed, '\n')
			ed.mode = .Insert
		case 'O':
			for ed.cursor > 0 && ed.buf[ed.cursor - 1] != '\n' do ed.cursor -= 1
			InsertByte(ed, '\n')
			ed.cursor -= 1
			ed.mode = .Insert
		}
	case .Insert:
		for i in 0 ..< len(text) {
			ch := text[i]
			if ch >= 32 && ch <= 126 {
				InsertByte(ed, ch)
			}
		}
	case .Command:
		for i in 0 ..< len(text) {
			ch := text[i]
			if ch >= 32 && ch <= 126 && ed.cmdLen < len(ed.cmdBuf) {
				ed.cmdBuf[ed.cmdLen] = ch
				ed.cmdLen += 1
			}
		}
	case .Visual:
	}
	RenderScn(ed)
}

RenderScn :: proc(ed: ^Scn) {
	viewRows := term.GridRows - 1

	curRow, curCol := 0, 0
	cursorVisRow, cursorVisCol := 0, 0
	for i := 0; i <= ed.bufLen; i += 1 {
		if i == ed.cursor {
			cursorVisRow = curRow
			cursorVisCol = curCol
		}
		if i == ed.bufLen do break
		if ed.buf[i] == '\n' {
			curRow += 1
			curCol = 0
		} else {
			curCol += 1
			if curCol >= term.GridCols {
				curRow += 1
				curCol = 0
			}
		}
	}

	if cursorVisRow < ed.scrollY do ed.scrollY = cursorVisRow
	if cursorVisRow >= ed.scrollY + viewRows do ed.scrollY = cursorVisRow - viewRows + 1

	for &c in ed.terminal.cells do c = term.PackCell(' ')
	ed.terminal.lineLen = {}

	curRow, curCol = 0, 0
	for i := 0; i < ed.bufLen; i += 1 {
		ch := ed.buf[i]
		if ch == '\n' {
			curRow += 1
			curCol = 0
			continue
		}
		screenY := curRow - ed.scrollY
		if screenY >= 0 && screenY < viewRows {
			ed.terminal.cells[screenY * term.GridCols + curCol] = term.PackCell(ch, .White, .Black)
		}
		curCol += 1
		if curCol >= term.GridCols {
			curRow += 1
			curCol = 0
		}
	}

	statusY := term.GridRows - 1
	for x in 0 ..< term.GridCols {
		ed.terminal.cells[statusY * term.GridCols + x] = term.PackCell(' ', .White, .DarkBlue)
	}

	ed.terminal.cursorX = 0
	ed.terminal.cursorY = statusY
	ed.terminal.fg = .White
	ed.terminal.bg = .DarkBlue

	_, logicalRow := ScnCursorCoords(ed)
	logicalCol := 0
	for i := ed.cursor - 1; i >= 0 && ed.buf[i] != '\n'; i -= 1 do logicalCol += 1

	if ed.mode == .Command {
		term.PutChar(ed.terminal, ':')
		term.PutString(ed.terminal, string(ed.cmdBuf[:ed.cmdLen]))
	} else {
		if ed.mode == .Insert {
			term.PutString(ed.terminal, "(black/green): INSERT (white/dark_blue): ")
		} else {
			term.PutString(ed.terminal, "(black/yellow): NORMAL (white/dark_blue): ")
		}
		term.PutString(ed.terminal, string(ed.fileName[:ed.nameLen]))
		term.PutString(ed.terminal, fmt.tprintf(" %d:%d", logicalRow + 1, logicalCol + 1))
		ed.terminal.cursorX = cursorVisCol
		ed.terminal.cursorY = clamp(cursorVisRow - ed.scrollY, 0, viewRows - 1)
		ed.terminal.fg = .Yellow
		ed.terminal.bg = .Black
	}
	ed.terminal.dirty = true
}
