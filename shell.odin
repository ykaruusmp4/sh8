package main

import "core:fmt"
import "core:strings"

ShConVersion :: "1.8.2"

Shell :: struct {
	term:     ^Terminal,
	fs:       ^VirtualFS,
	input:    [256]byte,
	inputLen: int,
}

InitShell :: proc(s: ^Shell, term: ^Terminal, fs: ^VirtualFS) {
	s.term = term
	s.fs = fs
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
}

ShellPutText :: proc(s: ^Shell, text: string) {
	for i in 0 ..< len(text) {
		ch := text[i]
		if ch < 32 || ch > 126 do continue
		if s.inputLen < len(s.input) {
			s.input[s.inputLen] = ch
			s.inputLen += 1
			PutChar(s.term, ch)
		}
	}
}

ShellBackspace :: proc(s: ^Shell) {
	if s.inputLen <= 0 do return
	s.inputLen -= 1
	Backspace(s.term)
}

ShellEnter :: proc(s: ^Shell) {
	NewLine(s.term)
	cmd := strings.trim_space(string(s.input[:s.inputLen]))
	s.inputLen = 0
	if len(cmd) > 0 {
		ExecuteCommand(s, cmd)
	}
	PrintPrompt(s)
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
			PutString(s.term, FileName(&f))
			PutString(s.term, fmt.tprintf(" (dark_gray):(%dB)\n", f.size))
		}
		if count == 0 {
			PutString(s.term, "(dark_gray):(empty)\n")
		}
	case "edit", "runsh", "cat", "rm":
		PutString(s.term, "(orange):this is a WIP\n")
	case:
		PutString(s.term, "(yellow):unknown command: (white):")
		PutString(s.term, parts[0])
		PutChar(s.term, '\n')
	}
}
