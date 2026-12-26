package shell

import "../term"
import "core:strings"

ShellPutText :: proc(s: ^Shell, text: string) {
	term.PutString(s.screen, text)
}

ShellBackspace :: proc(s: ^Shell) {
	t := s.screen
	row := PromptRow(s)
	if t.cursorY < row do return
	if t.cursorY == row && t.cursorX <= s.promptX do return
	term.Backspace(t)
	s.historyPos = s.historyCount
}

ShellInput :: proc(s: ^Shell) -> string {
	t := s.screen
	row := PromptRow(s)
	buf: [512]byte
	n := 0
	for y := max(row, 0); y <= t.cursorY; y += 1 {
		startX := y == row ? s.promptX : 0
		endX := y == t.cursorY ? t.cursorX : t.lineLen[y]
		for x := startX; x < endX && n < len(buf); x += 1 {
			buf[n] = byte(t.cells[y * term.GridCols + x] & 0x7F)
			n += 1
		}
	}
	return strings.clone(string(buf[:n]), context.temp_allocator)
}

ShellSetInput :: proc(s: ^Shell, value: string) {
	t := s.screen
	row := PromptRow(s)
	for y := max(row, 0); y <= t.cursorY; y += 1 {
		startX := y == row ? s.promptX : 0
		endX := y == t.cursorY ? t.cursorX : t.lineLen[y]
		for x := startX; x < endX; x += 1 do t.cells[y * term.GridCols + x] = term.PackCell(' ')
	}
	t.cursorY = max(row, 0)
	t.cursorX = s.promptX
	t.lineLen[t.cursorY] = s.promptX
	for i := 0; i < len(value) && i < 512; i += 1 do term.PutChar(t, value[i])
	s.historyPos = s.historyCount
	t.dirty = true
}

ShellHistoryMove :: proc(s: ^Shell, delta: int) {
	if s.historyCount == 0 do return
	if s.historyPos == s.historyCount {
		draft := ShellInput(s)
		s.draftLen = min(len(draft), len(s.historyDraft))
		copy(s.historyDraft[:], draft[:s.draftLen])
	}
	s.historyPos = clamp(s.historyPos + delta, 0, s.historyCount)
	if s.historyPos == s.historyCount {
		ShellSetInput(s, string(s.historyDraft[:s.draftLen]))
	} else {
		ShellSetInput(s, string(s.history[s.historyPos][:s.historyLen[s.historyPos]]))
	}
}

ShellRemember :: proc(s: ^Shell, cmd: string) {
	if len(cmd) == 0 do return
	if s.historyCount > 0 && string(s.history[s.historyCount - 1][:s.historyLen[s.historyCount - 1]]) == cmd do return
	if s.historyCount == len(s.history) {
		for i in 1 ..< s.historyCount {
			s.history[i - 1] = s.history[i]
			s.historyLen[i - 1] = s.historyLen[i]
		}
		s.historyCount -= 1
	}
	n := min(len(cmd), len(s.history[0]))
	copy(s.history[s.historyCount][:], cmd[:n])
	s.historyLen[s.historyCount] = n
	s.historyCount += 1
	s.historyPos = s.historyCount
}

ShellEnter :: proc(s: ^Shell) {
	t := s.screen
	row := PromptRow(s)
	cmd := strings.trim_space(ShellInput(s))

	term.NewLine(t)
	if s.awaitingUser {
		if !ValidUser(cmd) {
			term.PutString(t, "(yellow):user invalido\n")
			PrintUserQuestion(s)
			return
		}
		s.userLen = len(cmd)
		copy(s.user[:], cmd)
		s.awaitingUser = false
		if !SaveUser(cmd) {
			term.PutString(t, "(yellow):failed to save user.json\n")
		}
		PrintPrompt(s)
		return
	}
	if len(cmd) > 0 {
		ShellRemember(s, cmd)
		ExecuteCommand(s, cmd)
	}
	if !s.editor.active && s.runRequest == nil do PrintPrompt(s)
}
