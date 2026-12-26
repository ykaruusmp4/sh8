package shell

import "../scn"
import "../term"
import "../vfs"

ShConVersion :: "1.8.2"

Shell :: struct {
	screen:           ^term.Terminal,
	fs:               ^vfs.VirtualFS,
	editor:           ^scn.Scn,
	promptX:          int,
	promptY:          int,
	promptScroll:     int,
	runRequest:       ^vfs.VirtualFile,
	cwd:              [vfs.MaxFileName]byte,
	cwdLen:           int,
	user:             [MaxUser]byte,
	userLen:          int,
	awaitingUser:     bool,
	history:          [32][512]byte,
	historyLen:       [32]int,
	historyCount:     int,
	historyPos:       int,
	historyDraft:     [512]byte,
	draftLen:         int,
	completionPrefix: [512]byte,
	completionLen:    int,
	completionIndex:  int,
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
