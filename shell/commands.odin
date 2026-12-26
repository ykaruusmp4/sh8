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
	case "mkdir":
		if len(parts) < 2 {
			term.PutString(s.screen, "(yellow):usage: mkdir <dir>\n")
		} else {
			for i in 1 ..< len(parts) {
				target := vfs.ResolvePath(ShellCwd(s), parts[i])
				if !vfs.MakeDir(s.fs, target) {
					term.PutString(s.screen, "(yellow):cannot create directory: (white):")
					term.PutString(s.screen, parts[i])
					term.PutChar(s.screen, '\n')
				}
			}
		}
	case "cp":
		if len(parts) != 3 {
			term.PutString(s.screen, "(yellow):usage: cp <src> <dst>\n")
		} else {
			src := vfs.ResolvePath(ShellCwd(s), parts[1])
			dst := vfs.ResolvePath(ShellCwd(s), parts[2])
			if strings.has_suffix(parts[2], "/") || vfs.DirExists(s.fs, dst) {
				dst = vfs.ResolvePath(dst, PathBase(src))
			}
			if vfs.FindFile(s.fs, src) == nil {
				term.PutString(s.screen, "(yellow):file not found: (white):")
				term.PutString(s.screen, parts[1])
				term.PutChar(s.screen, '\n')
			} else if !vfs.CopyFile(s.fs, src, dst) {
				term.PutString(s.screen, "(yellow):cannot copy: (white):")
				term.PutString(s.screen, parts[1])
				term.PutString(s.screen, " -> ")
				term.PutString(s.screen, parts[2])
				term.PutChar(s.screen, '\n')
			}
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
			if !vfs.DirExists(s.fs, ShellCwd(s)) do s.cwdLen = 0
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
	term.PutString(s.screen, "(white):  mkdir  (dark_gray):- create directory\n")
	term.PutString(s.screen, "(white):  cp     (dark_gray):- copy file\n")
	term.PutString(s.screen, "(white):  edit   (dark_gray):- open shader editor\n")
	term.PutString(s.screen, "(white):  runsh  (dark_gray):- run wgsl shader\n")
	term.PutString(s.screen, "(white):  install (dark_gray):- install demos (install demos)\n")
}

PathBase :: proc(path: string) -> string {
	if slash := strings.last_index_byte(path, '/'); slash >= 0 do return path[slash + 1:]
	return path
}

AddListedDir :: proc(s: ^Shell, dirs: []string, count: ^int, name: string) -> bool {
	for i in 0 ..< count^ {
		if dirs[i] == name do return false
	}
	if count^ >= len(dirs) do return false
	dirs[count^] = name
	count^ += 1
	term.PutString(s.screen, "(blue):")
	term.PutString(s.screen, name)
	term.PutString(s.screen, "/\n")
	return true
}

ListFiles :: proc(s: ^Shell, dir: string) {
	prefix := len(dir) > 0 ? strings.concatenate({dir, "/"}, context.temp_allocator) : ""
	dirs: [vfs.MaxFiles + vfs.MaxDirs]string
	dirCount := 0
	entries := 0

	for &d in s.fs.dirs {
		if !d.used do continue
		name := vfs.DirName(&d)
		if len(prefix) > 0 {
			if !strings.has_prefix(name, prefix) do continue
			name = name[len(prefix):]
		}
		slash := strings.index_byte(name, '/')
		child := slash >= 0 ? name[:slash] : name
		if len(child) > 0 && AddListedDir(s, dirs[:], &dirCount, child) do entries += 1
	}

	for &f in s.fs.files {
		if !f.used do continue
		name := vfs.FileName(&f)
		if len(prefix) > 0 {
			if !strings.has_prefix(name, prefix) do continue
			name = name[len(prefix):]
		}
		slash := strings.index_byte(name, '/')
		if slash < 0 do continue
		if AddListedDir(s, dirs[:], &dirCount, name[:slash]) do entries += 1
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
