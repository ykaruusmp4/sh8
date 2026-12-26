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
		dir := ShellCwd(s)
		if len(parts) > 1 do dir = vfs.ResolvePath(dir, parts[1])
		if !vfs.DirExists(s.fs, dir) {
			term.PutString(s.screen, "(yellow):no such directory: (white):")
			term.PutString(s.screen, parts[1])
			term.PutChar(s.screen, '\n')
		} else {
			ListFiles(s, dir)
		}
	case "cd":
		name := len(parts) > 1 ? parts[1] : ""
		target := vfs.ResolvePath(ShellCwd(s), name)
		if len(target) > len(s.cwd) || !vfs.DirExists(s.fs, target) {
			term.PutString(s.screen, "(yellow):no such directory: (white):")
			term.PutString(s.screen, name)
			term.PutChar(s.screen, '\n')
		} else {
			s.cwdLen = len(target)
			copy(s.cwd[:], target)
		}
	case "edit":
		name := len(parts) > 1 ? parts[1] : "main"
		target := vfs.CartName(vfs.ResolvePath(ShellCwd(s), name))
		scn.OpenScn(s.editor, s.screen, s.fs, target)
	case "runsh":
		name := len(parts) > 1 ? parts[1] : "main"
		target := vfs.CartName(vfs.ResolvePath(ShellCwd(s), name))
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
	term.PutString(s.screen, "(white):  cd     (dark_gray):- change directory\n")
	term.PutString(s.screen, "(white):  edit   (dark_gray):- open shader editor\n")
	term.PutString(s.screen, "(white):  runsh  (dark_gray):- run wgsl shader\n")
	term.PutString(s.screen, "(white):  install (dark_gray):- install demos (install demos)\n")
}

ListFiles :: proc(s: ^Shell, dir: string) {
	prefix := len(dir) > 0 ? strings.concatenate({dir, "/"}, context.temp_allocator) : ""
	dirs: [vfs.MaxFiles]string
	dirCount := 0
	entries := 0

	for &f in s.fs.files {
		if !f.used do continue
		name := vfs.FileName(&f)
		if len(prefix) > 0 {
			if !strings.has_prefix(name, prefix) do continue
			name = name[len(prefix):]
		}
		slash := strings.index_byte(name, '/')
		if slash < 0 do continue
		d := name[:slash]
		seen := false
		for i in 0 ..< dirCount {
			if dirs[i] == d {
				seen = true
				break
			}
		}
		if seen do continue
		dirs[dirCount] = d
		dirCount += 1
		term.PutString(s.screen, "(blue):")
		term.PutString(s.screen, d)
		term.PutString(s.screen, "/\n")
		entries += 1
	}

	for &f in s.fs.files {
		if !f.used do continue
		name := vfs.FileName(&f)
		if len(prefix) > 0 {
			if !strings.has_prefix(name, prefix) do continue
			name = name[len(prefix):]
		}
		if strings.index_byte(name, '/') >= 0 do continue
		term.PutString(s.screen, "(peach):")
		term.PutString(s.screen, name)
		term.PutString(s.screen, fmt.tprintf(" (dark_gray):(%dB)\n", f.size))
		entries += 1
	}
	if entries == 0 do term.PutString(s.screen, "(dark_gray):(empty)\n")
}
