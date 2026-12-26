package main

import "vfs"
import "core:fmt"
import "core:strings"

ShConVersion :: "1.8.2"

Shell :: struct {
	term:    ^Terminal,
	fs:      ^vfs.VirtualFS,
	scn:     ^Scn,
	promptX: int,
	promptY: int,
}

InitShell :: proc(s: ^Shell, term: ^Terminal, fs: ^vfs.VirtualFS, scn: ^Scn) {
	s.term = term
	s.fs = fs
	s.scn = scn
	PrintBanner(s)
	PrintPrompt(s)
}

PrintBanner :: proc(s: ^Shell) {
	PutString(s.term, "(red):shcon (white):v" + ShConVersion + "\n")
	PutString(s.term, "(light_gray):shader fantasy console\n")
	PutString(s.term, "(dark_gray):type 'help' for commands\n\n")
}

PrintPrompt :: proc(s: ^Shell) {
	PutString(s.term, "(green):> (white):")
	s.promptX = s.term.cursorX
	s.promptY = s.term.cursorY
}

ShellPutText :: proc(s: ^Shell, text: string) {
	PutString(s.term, text)
}

ShellBackspace :: proc(s: ^Shell) {
	if s.term.cursorY < s.promptY do return
	if s.term.cursorY == s.promptY && s.term.cursorX <= s.promptX do return
	Backspace(s.term)
}

ShellEnter :: proc(s: ^Shell) {
	buf: [512]byte
	n := 0
	for y := s.promptY; y <= s.term.cursorY; y += 1 {
		startX := y == s.promptY ? s.promptX : 0
		endX := y == s.term.cursorY ? s.term.cursorX : s.term.lineLen[y]
		for x := startX; x < endX && n < len(buf); x += 1 {
			buf[n] = byte(s.term.cells[y * GridCols + x] & 0x7F)
			n += 1
		}
	}

	NewLine(s.term)
	cmd := strings.trim_space(string(buf[:n]))
	if len(cmd) > 0 {
		ExecuteCommand(s, cmd)
	}
	if !s.scn.active {
		PrintPrompt(s)
	}
}

ExecuteCommand :: proc(s: ^Shell, line: string) {
	parts := strings.fields(line, context.temp_allocator)
	if len(parts) == 0 do return

	switch parts[0] {
	case "help":
		PutString(s.term, "(blue):commands:\n")
		PutString(s.term, "(white):  help   (dark_gray):- show this list\n")
		PutString(s.term, "(white):  clear  (dark_gray):- clear screen\n")
		PutString(s.term, "(white):  ls     (dark_gray):- list files\n")
		PutString(s.term, "(white):  edit   (dark_gray):- open shader editor\n")
		PutString(s.term, "(white):  runsh  (dark_gray):- run wgsl shader\n")
	case "clear":
		InitTerminal(s.term)
	case "ls":
		count := 0
		for &f in s.fs.files {
			if !f.used do continue
			count += 1
			PutString(s.term, "(peach):")
			PutString(s.term, vfs.FileName(&f))
			PutString(s.term, fmt.tprintf(" (dark_gray):(%dB)\n", f.size))
		}
		if count == 0 {
			PutString(s.term, "(dark_gray):(empty)\n")
		}
	case "edit":
		target := len(parts) > 1 ? parts[1] : "main.wgsl"
		OpenScn(s.scn, s.term, s.fs, target)
	case "runsh", "cat", "rm":
		PutString(s.term, "(orange):this is a WIP\n")
	case:
		PutString(s.term, "(yellow):unknown command: (white):")
		PutString(s.term, parts[0])
		PutChar(s.term, '\n')
	}
}
