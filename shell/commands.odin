package shell

import "../scn"
import "../term"
import "../vfs"
import "core:fmt"
import "core:strings"

ExecuteCommand :: proc(s: ^Shell, line: string) {
	parts := strings.fields(line, context.temp_allocator)
	if len(parts) == 0 do return

	switch parts[0] {
	case "help":
		PrintHelp(s)
	case "clear":
		term.InitTerminal(s.screen)
	case "ls":
		ListFiles(s)
	case "edit":
		target := vfs.CartName(len(parts) > 1 ? parts[1] : "main")
		scn.OpenScn(s.editor, s.screen, s.fs, target)
	case "runsh":
		target := vfs.CartName(len(parts) > 1 ? parts[1] : "main")
		s.runRequest = vfs.FindFile(s.fs, target)
		if s.runRequest == nil do term.PutString(s.screen, "(yellow):file not found\n")
	case "install":
		if len(parts) == 2 && parts[1] == "demos" {
			count := vfs.InstallDemos(s.fs)
			term.PutString(s.screen, fmt.tprintf("(green):installed %d demos\n", count))
		} else {
			term.PutString(s.screen, "(yellow):usage: install demos\n")
		}
	case "cat", "rm":
		term.PutString(s.screen, "(orange):this is a WIP\n")
	case:
		term.PutString(s.screen, "(yellow):unknown command: (white):")
		term.PutString(s.screen, parts[0])
		term.PutChar(s.screen, '\n')
	}
}

PrintHelp :: proc(s: ^Shell) {
	term.PutString(s.screen, "(blue):commands:\n")
	term.PutString(s.screen, "(white):  help   (dark_gray):- show this list\n")
	term.PutString(s.screen, "(white):  clear  (dark_gray):- clear screen\n")
	term.PutString(s.screen, "(white):  ls     (dark_gray):- list files\n")
	term.PutString(s.screen, "(white):  edit   (dark_gray):- open shader editor\n")
	term.PutString(s.screen, "(white):  runsh  (dark_gray):- run wgsl shader\n")
	term.PutString(s.screen, "(white):  install (dark_gray):- install demos (install demos)\n")
}

ListFiles :: proc(s: ^Shell) {
	count := 0
	for &f in s.fs.files {
		if !f.used do continue
		count += 1
		term.PutString(s.screen, "(peach):")
		term.PutString(s.screen, vfs.FileName(&f))
		term.PutString(s.screen, fmt.tprintf(" (dark_gray):(%dB)\n", f.size))
	}
	if count == 0 do term.PutString(s.screen, "(dark_gray):(empty)\n")
}
