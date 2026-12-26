package shell

import "../term"

PrintHelp :: proc(s: ^Shell) {
	term.PutString(s.screen, "(blue):commands:\n")
	term.PutString(s.screen, "(white):  help   (dark_gray):- show this list\n")
	term.PutString(s.screen, "(white):  clear  (dark_gray):- clear screen\n")
	term.PutString(s.screen, "(white):  ls     (dark_gray):- list files\n")
	term.PutString(s.screen, "(white):  cd     (dark_gray):- change directory\n")
	term.PutString(s.screen, "(white):  mkdir  (dark_gray):- create directory\n")
	term.PutString(s.screen, "(white):  cp     (dark_gray):- copy file\n")
	term.PutString(s.screen, "(white):  edit   (dark_gray):- open shader editor\n")
	term.PutString(s.screen, "(white):  runsh  (dark_gray):- run wgsl shader\n")
	term.PutString(s.screen, "(white):  install (dark_gray):- install demos (install demos)\n")
}
