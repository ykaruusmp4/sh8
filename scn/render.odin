package scn

import "../term"
import "core:fmt"

ViewRows :: term.GridRows - 1

// draws visible lines without wrapping and returns the cursor's visual position
DrawText :: proc(ed: ^Scn, draw: bool) -> (cursorRow, cursorCol: int) {
	row, col := 0, 0
	for i := 0; i <= ed.bufLen; i += 1 {
		if i == ed.cursor do cursorRow, cursorCol = row, col
		if i == ed.bufLen do break
		if ed.buf[i] == '\n' {
			row += 1
			col = 0
			continue
		}
		y := row - ed.scrollY
		x := col - ed.scrollX
		if draw && y >= 0 && y < ViewRows && x >= 0 && x < term.GridCols {
			ed.screen.cells[y * term.GridCols + x] = term.PackCell(ed.buf[i], ed.colors[i])
		}
		col += 1
	}
	return
}

RenderScn :: proc(ed: ^Scn) {
	cursorRow, cursorCol := DrawText(ed, false)
	if cursorRow < ed.scrollY do ed.scrollY = cursorRow
	if cursorRow >= ed.scrollY + ViewRows do ed.scrollY = cursorRow - ViewRows + 1
	if cursorCol < ed.scrollX do ed.scrollX = cursorCol
	if cursorCol >= ed.scrollX + term.GridCols do ed.scrollX = cursorCol - term.GridCols + 1

	t := ed.screen
	for &c in t.cells do c = term.PackCell(' ')
	t.lineLen = {}
	Highlight(ed.buf[:ed.bufLen], ed.colors[:])
	DrawText(ed, true)

	statusY := term.GridRows - 1
	for x in 0 ..< term.GridCols {
		t.cells[statusY * term.GridCols + x] = term.PackCell(' ', .White, .DarkBlue)
	}
	t.cursorX, t.cursorY = 0, statusY
	t.fg, t.bg = .White, .DarkBlue
	DrawStatus(ed, cursorRow, cursorCol)
	t.dirty = true
}

DrawStatus :: proc(ed: ^Scn, cursorRow, cursorCol: int) {
	t := ed.screen
	if ed.mode == .Command {
		term.PutChar(t, ':')
		term.PutString(t, string(ed.cmdBuf[:ed.cmdLen]))
		return
	}
	col, row := ScnCursorCoords(ed)
	if ed.mode == .Insert {
		term.PutString(t, "(black/green): INSERT (white/dark_blue): ")
	} else {
		term.PutString(t, "(black/yellow): NORMAL (white/dark_blue): ")
	}
	if ed.messageLen > 0 {
		term.PutString(t, "(yellow):")
		n := min(ed.messageLen, term.GridCols - t.cursorX)
		for i in 0 ..< n do term.PutChar(t, ed.message[i])
	} else {
		term.PutString(t, string(ed.fileName[:ed.nameLen]))
		term.PutString(t, fmt.tprintf(" %d:%d", row + 1, col + 1))
	}
	t.cursorX = clamp(cursorCol - ed.scrollX, 0, term.GridCols - 1)
	t.cursorY = clamp(cursorRow - ed.scrollY, 0, ViewRows - 1)
	t.fg, t.bg = .Yellow, .Black
}
