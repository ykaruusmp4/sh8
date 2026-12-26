package shell

import "../term"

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
