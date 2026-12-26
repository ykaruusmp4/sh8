package scn

import "../term"
import "../vfs"
import "core:strconv"
import "core:strings"
import sdl "vendor:sdl3"

ScnKeyDown :: proc(ed: ^Scn, key: sdl.Keycode) {
	switch ed.mode {
	case .Normal, .Visual:
		switch key {
		case sdl.K_LEFT:
			if CanMoveLeft(ed) do ed.cursor -= 1
		case sdl.K_RIGHT:
			if CanMoveRight(ed) do ed.cursor += 1
		case sdl.K_UP:
			MoveCursorVert(ed, -1)
		case sdl.K_DOWN:
			MoveCursorVert(ed, 1)
		}
	case .Insert:
		switch key {
		case sdl.K_ESCAPE:
			ed.mode = .Normal
			if CanMoveLeft(ed) do ed.cursor -= 1
		case sdl.K_RETURN, sdl.K_KP_ENTER:
			InsertByte(ed, '\n')
		case sdl.K_BACKSPACE:
			DeleteBack(ed)
		case sdl.K_LEFT:
			if CanMoveLeft(ed) do ed.cursor -= 1
		case sdl.K_RIGHT:
			if CanMoveRight(ed) do ed.cursor += 1
		case sdl.K_UP:
			MoveCursorVert(ed, -1)
		case sdl.K_DOWN:
			MoveCursorVert(ed, 1)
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
			RunCommand(ed)
			if !ed.active do return
		}
	}
	RenderScn(ed)
}

RunCommand :: proc(ed: ^Scn) {
	cmd := strings.trim_space(string(ed.cmdBuf[:ed.cmdLen]))
	ed.cmdLen = 0
	ed.mode = .Normal
	if cmd == "w" || cmd == "wq" {
		vfs.WriteFile(ed.fs, string(ed.fileName[:ed.nameLen]), string(ed.buf[:ed.bufLen]))
	}
	if cmd == "q" || cmd == "wq" {
		ed.active = false
		term.InitTerminal(ed.screen)
		return
	}
	if line, ok := strconv.parse_int(cmd); ok && line > 0 do JumpToLine(ed, line)
}
