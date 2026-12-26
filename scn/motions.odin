package scn

MoveCursorVert :: proc(ed: ^Scn, delta: int) {
	col, row := ScnCursorCoords(ed)
	targetRow := max(0, row + delta)
	if targetRow == row do return

	curRow, lineStart := 0, 0
	found := targetRow == 0
	for i := 0; !found && i < ed.bufLen; i += 1 {
		if ed.buf[i] == '\n' {
			curRow += 1
			if curRow == targetRow {
				lineStart = i + 1
				found = true
			}
		}
	}
	if !found do return

	lineEnd := lineStart
	for lineEnd < ed.bufLen && ed.buf[lineEnd] != '\n' do lineEnd += 1
	ed.cursor = min(lineStart + col, lineEnd)
}

JumpToLine :: proc(ed: ^Scn, line: int) {
	targetRow := max(0, line - 1)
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

IsSpace :: proc(ch: byte) -> bool {
	return ch == ' ' || ch == '\n'
}

IsWordChar :: proc(ch: byte) -> bool {
	switch ch {
	case 'a' ..= 'z', 'A' ..= 'Z', '0' ..= '9', '_':
		return true
	}
	return false
}

MoveWordForward :: proc(ed: ^Scn) {
	i := ed.cursor
	if i >= ed.bufLen do return
	if IsWordChar(ed.buf[i]) {
		for i < ed.bufLen && IsWordChar(ed.buf[i]) do i += 1
	} else {
		for i < ed.bufLen && !IsWordChar(ed.buf[i]) && !IsSpace(ed.buf[i]) do i += 1
	}
	for i < ed.bufLen && IsSpace(ed.buf[i]) do i += 1
	ed.cursor = i
}

MoveWordBackward :: proc(ed: ^Scn) {
	i := ed.cursor
	if i <= 0 do return
	i -= 1
	for i > 0 && IsSpace(ed.buf[i]) do i -= 1
	if IsWordChar(ed.buf[i]) {
		for i > 0 && IsWordChar(ed.buf[i - 1]) do i -= 1
	} else {
		for i > 0 && !IsWordChar(ed.buf[i - 1]) && !IsSpace(ed.buf[i - 1]) do i -= 1
	}
	ed.cursor = i
}
