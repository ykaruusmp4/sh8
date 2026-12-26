package main

import "core:strings"

ShConVersion :: "1.8.2"

Shell :: struct {
	term:     ^Terminal,
	input:    [256]byte,
	inputLen: int,
}

InitShell :: proc(s: ^Shell, term: ^Terminal) {
	s.term = term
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

ExecuteCommand :: proc(s: ^Shell, cmd: string) {
	PutString(s.term, "(yellow):unknown command: (white):")
	PutString(s.term, cmd)
	PutChar(s.term, '\n')
}
