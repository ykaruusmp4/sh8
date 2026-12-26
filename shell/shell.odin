package shell

import "../scn"
import "../term"
import "../vfs"
import "core:strings"

ShConVersion :: "1.8.2"

Shell :: struct {
	screen:       ^term.Terminal,
	fs:           ^vfs.VirtualFS,
	editor:       ^scn.Scn,
	promptX:      int,
	promptY:      int,
	promptScroll: int,
	runRequest:   ^vfs.VirtualFile,
	cwd:          [vfs.MaxFileName]byte,
	cwdLen:       int,
	user:         [MaxUser]byte,
	userLen:      int,
	awaitingUser: bool,
}

ShellCwd :: proc(s: ^Shell) -> string {
	return string(s.cwd[:s.cwdLen])
}

PromptRow :: proc(s: ^Shell) -> int {
	return s.promptY - (s.screen.scrolled - s.promptScroll)
}

InitShell :: proc(s: ^Shell, screen: ^term.Terminal, fs: ^vfs.VirtualFS, editor: ^scn.Scn) {
	s.screen = screen
	s.fs = fs
	s.editor = editor
	s.userLen = LoadUser(s.user[:])
	s.awaitingUser = s.userLen == 0
	PrintBanner(s)
	if s.awaitingUser {
		PrintUserQuestion(s)
	} else {
		PrintPrompt(s)
	}
}

PrintBanner :: proc(s: ^Shell) {
	term.PutString(s.screen, "(red):shcon (white):v" + ShConVersion + "\n")
	term.PutString(s.screen, "(light_gray):shader fantasy console\n")
	term.PutString(s.screen, "(dark_gray):type 'help' for commands\n\n")
}

PrintUserQuestion :: proc(s: ^Shell) {
	term.PutString(s.screen, "(blue):qual user vc deseja usar?\n")
	term.PutString(s.screen, "(green):> (white):")
	s.promptX = s.screen.cursorX
	s.promptY = s.screen.cursorY
	s.promptScroll = s.screen.scrolled
}

PrintPrompt :: proc(s: ^Shell) {
	term.PutString(s.screen, "(green):")
	term.PutString(s.screen, string(s.user[:s.userLen]))
	if s.cwdLen > 0 {
		term.PutString(s.screen, " (blue):")
		term.PutString(s.screen, ShellCwd(s))
		term.PutString(s.screen, "/")
		term.PutString(s.screen, "(green):")
	}
	term.PutString(s.screen, " -> (white):")
	s.promptX = s.screen.cursorX
	s.promptY = s.screen.cursorY
	s.promptScroll = s.screen.scrolled
}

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
