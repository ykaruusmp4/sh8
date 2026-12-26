package main

import "scn"
import "term"
import "vfs"
import "core:fmt"
import "core:strings"

ShConVersion :: "1.8.2"

Shell :: struct {
	terminal:    ^term.Terminal,
	fs:      ^vfs.VirtualFS,
	editor:     ^scn.Scn,
	promptX: int,
	promptY: int,
}

InitShell :: proc(s: ^Shell, terminal: ^term.Terminal, fs: ^vfs.VirtualFS, editor: ^scn.Scn) {
	s.terminal = terminal
	s.fs = fs
	s.editor = editor
	PrintBanner(s)
	PrintPrompt(s)
}

PrintBanner :: proc(s: ^Shell) {
	term.PutString(s.terminal, "(red):shcon (white):v" + ShConVersion + "\n")
	term.PutString(s.terminal, "(light_gray):shader fantasy console\n")
	term.PutString(s.terminal, "(dark_gray):type 'help' for commands\n\n")
}

PrintPrompt :: proc(s: ^Shell) {
	term.PutString(s.terminal, "(green):> (white):")
	s.promptX = s.terminal.cursorX
	s.promptY = s.terminal.cursorY
}

ShellPutText :: proc(s: ^Shell, text: string) {
	term.PutString(s.terminal, text)
}

ShellBackspace :: proc(s: ^Shell) {
	if s.terminal.cursorY < s.promptY do return
	if s.terminal.cursorY == s.promptY && s.terminal.cursorX <= s.promptX do return
	term.Backspace(s.terminal)
}

ShellEnter :: proc(s: ^Shell) {
	buf: [512]byte
	n := 0
	for y := s.promptY; y <= s.terminal.cursorY; y += 1 {
		startX := y == s.promptY ? s.promptX : 0
		endX := y == s.terminal.cursorY ? s.terminal.cursorX : s.terminal.lineLen[y]
		for x := startX; x < endX && n < len(buf); x += 1 {
			buf[n] = byte(s.terminal.cells[y * term.GridCols + x] & 0x7F)
			n += 1
		}
	}

	term.NewLine(s.terminal)
	cmd := strings.trim_space(string(buf[:n]))
	if len(cmd) > 0 {
		ExecuteCommand(s, cmd)
	}
	if !s.editor.active {
		PrintPrompt(s)
	}
}

ExecuteCommand :: proc(s: ^Shell, line: string) {
	parts := strings.fields(line, context.temp_allocator)
	if len(parts) == 0 do return

	switch parts[0] {
	case "help":
		term.PutString(s.terminal, "(blue):commands:\n")
		term.PutString(s.terminal, "(white):  help   (dark_gray):- show this list\n")
		term.PutString(s.terminal, "(white):  clear  (dark_gray):- clear screen\n")
		term.PutString(s.terminal, "(white):  ls     (dark_gray):- list files\n")
		term.PutString(s.terminal, "(white):  edit   (dark_gray):- open shader editor\n")
		term.PutString(s.terminal, "(white):  runsh  (dark_gray):- run wgsl shader\n")
	case "clear":
		term.InitTerminal(s.terminal)
	case "ls":
		count := 0
		for &f in s.fs.files {
			if !f.used do continue
			count += 1
			term.PutString(s.terminal, "(peach):")
			term.PutString(s.terminal, vfs.FileName(&f))
			term.PutString(s.terminal, fmt.tprintf(" (dark_gray):(%dB)\n", f.size))
		}
		if count == 0 {
			term.PutString(s.terminal, "(dark_gray):(empty)\n")
		}
	case "edit":
		target := len(parts) > 1 ? parts[1] : "main.wgsl"
		scn.OpenScn(s.editor, s.terminal, s.fs, target)
	case "runsh", "cat", "rm":
		term.PutString(s.terminal, "(orange):this is a WIP\n")
	case:
		term.PutString(s.terminal, "(yellow):unknown command: (white):")
		term.PutString(s.terminal, parts[0])
		term.PutChar(s.terminal, '\n')
	}
}
