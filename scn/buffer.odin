package scn

import "../vfs"

InsertByte :: proc(ed: ^Scn, ch: byte) {
	if ed.bufLen >= vfs.MaxFileSize do return
	for i := ed.bufLen; i > ed.cursor; i -= 1 do ed.buf[i] = ed.buf[i - 1]
	ed.buf[ed.cursor] = ch
	ed.bufLen += 1
	ed.cursor += 1
	ed.dirty = true
}

DeleteBack :: proc(ed: ^Scn) {
	if ed.cursor <= 0 do return
	for i := ed.cursor - 1; i < ed.bufLen - 1; i += 1 do ed.buf[i] = ed.buf[i + 1]
	ed.bufLen -= 1
	ed.cursor -= 1
	ed.dirty = true
}

CanMoveLeft :: proc(ed: ^Scn) -> bool {
	return ed.cursor > 0 && ed.buf[ed.cursor - 1] != '\n'
}

CanMoveRight :: proc(ed: ^Scn) -> bool {
	return ed.cursor < ed.bufLen && ed.buf[ed.cursor] != '\n'
}

LineStart :: proc(ed: ^Scn) {
	for CanMoveLeft(ed) do ed.cursor -= 1
}

LineEnd :: proc(ed: ^Scn) {
	for CanMoveRight(ed) do ed.cursor += 1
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
