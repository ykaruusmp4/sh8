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
}

ShellEnter :: proc(s: ^Shell) {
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

	term.NewLine(t)
	cmd := strings.trim_space(string(buf[:n]))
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
	if len(cmd) > 0 do ExecuteCommand(s, cmd)
	if !s.editor.active && s.runRequest == nil do PrintPrompt(s)
}
