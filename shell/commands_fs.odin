package shell

import "../term"
import "../vfs"
import "core:fmt"
import "core:strings"

PathBase :: proc(path: string) -> string {
	if slash := strings.last_index_byte(path, '/'); slash >= 0 do return path[slash + 1:]
	return path
}

CmdLs :: proc(s: ^Shell, parts: []string) {
	dir := ShellCwd(s)
	if len(parts) > 1 do dir = vfs.ResolvePath(dir, parts[1])
	if !vfs.DirExists(s.fs, dir) {
		term.PutString(s.screen, "(yellow):no such directory: (white):")
		term.PutString(s.screen, len(parts) > 1 ? parts[1] : "")
		term.PutChar(s.screen, '\n')
		return
	}
	ListFiles(s, dir)
}

CmdCd :: proc(s: ^Shell, parts: []string) {
	name := len(parts) > 1 ? parts[1] : ""
	target := vfs.ResolvePath(ShellCwd(s), name)
	if len(target) > len(s.cwd) || !vfs.DirExists(s.fs, target) {
		term.PutString(s.screen, "(yellow):no such directory: (white):")
		term.PutString(s.screen, name)
		term.PutChar(s.screen, '\n')
		return
	}
	s.cwdLen = len(target)
	copy(s.cwd[:], target)
}

CmdMkdir :: proc(s: ^Shell, parts: []string) {
	if len(parts) < 2 {
		term.PutString(s.screen, "(yellow):usage: mkdir <dir>\n")
		return
	}
	for i in 1 ..< len(parts) {
		target := vfs.ResolvePath(ShellCwd(s), parts[i])
		if !vfs.MakeDir(s.fs, target) {
			term.PutString(s.screen, "(yellow):cannot create directory: (white):")
			term.PutString(s.screen, parts[i])
			term.PutChar(s.screen, '\n')
		}
	}
}

CmdCp :: proc(s: ^Shell, parts: []string) {
	if len(parts) != 3 {
		term.PutString(s.screen, "(yellow):usage: cp <src> <dst>\n")
		return
	}
	src := vfs.ResolvePath(ShellCwd(s), parts[1])
	dst := vfs.ResolvePath(ShellCwd(s), parts[2])
	if strings.has_suffix(parts[2], "/") || vfs.DirExists(s.fs, dst) {
		dst = vfs.ResolvePath(dst, PathBase(src))
	}
	if vfs.FindFile(s.fs, src) == nil {
		term.PutString(s.screen, "(yellow):file not found: (white):")
		term.PutString(s.screen, parts[1])
		term.PutChar(s.screen, '\n')
		return
	}
	if !vfs.CopyFile(s.fs, src, dst) {
		term.PutString(s.screen, "(yellow):cannot copy: (white):")
		term.PutString(s.screen, parts[1])
		term.PutString(s.screen, " -> ")
		term.PutString(s.screen, parts[2])
		term.PutChar(s.screen, '\n')
	}
}

CmdInstall :: proc(s: ^Shell, parts: []string) {
	if len(parts) != 2 || parts[1] != "demos" {
		term.PutString(s.screen, "(yellow):usage: install demos\n")
		return
	}
	count := vfs.InstallDemos(s.fs)
	if !vfs.DirExists(s.fs, ShellCwd(s)) do s.cwdLen = 0
	term.PutString(s.screen, fmt.tprintf("(green):installed %d demos\n", count))
}
