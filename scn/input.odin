package scn

ScnPutText :: proc(ed: ^Scn, text: string) {
	ed.messageLen = 0
	if len(text) == 0 do return

	switch ed.mode {
	case .Normal:
		NormalKey(ed, text[0])
	case .Insert:
		for i in 0 ..< len(text) {
			if text[i] >= 32 && text[i] <= 126 do InsertByte(ed, text[i])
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

NormalKey :: proc(ed: ^Scn, ch: byte) {
	if ed.pendingG {
		ed.pendingG = false
		if ch == 'g' do ed.cursor = 0
		return
	}
	switch ch {
	case 'h':
		if CanMoveLeft(ed) do ed.cursor -= 1
	case 'l':
		if CanMoveRight(ed) do ed.cursor += 1
	case 'k':
		MoveCursorVert(ed, -1)
	case 'j':
		MoveCursorVert(ed, 1)
	case 'w':
		MoveWordForward(ed)
	case 'b':
		MoveWordBackward(ed)
	case '0':
		LineStart(ed)
	case '$':
		LineEnd(ed)
	case 'g':
		ed.pendingG = true
	case 'G':
		ed.cursor = ed.bufLen
	case 'i':
		ed.mode = .Insert
	case ':':
		ed.mode = .Command
		ed.cmdLen = 0
	case 'a':
		if CanMoveRight(ed) do ed.cursor += 1
		ed.mode = .Insert
	case 'o':
		LineEnd(ed)
		InsertByte(ed, '\n')
		ed.mode = .Insert
	case 'O':
		LineStart(ed)
		InsertByte(ed, '\n')
		ed.cursor -= 1
		ed.mode = .Insert
	}
}
