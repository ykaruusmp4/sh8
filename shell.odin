package main

ShConVersion :: "1.8.2"

Shell :: struct {
	term: ^Terminal,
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
