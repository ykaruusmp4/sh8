package shell

import "../term"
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
		CmdLs(s, parts)
	case "cd":
		CmdCd(s, parts)
	case "mkdir":
		CmdMkdir(s, parts)
	case "cp":
		CmdCp(s, parts)
	case "edit":
		CmdEdit(s, parts)
	case "runsh":
		CmdRunsh(s, parts)
	case "install":
		CmdInstall(s, parts)
	case "cat", "rm":
		term.PutString(s.screen, "(orange):this is a WIP\n")
	case:
		term.PutString(s.screen, "(yellow):unknown command: (white):")
		term.PutString(s.screen, parts[0])
		term.PutChar(s.screen, '\n')
	}
}
