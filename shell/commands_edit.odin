package shell

import "../scn"
import "../term"
import "../vfs"

CmdEdit :: proc(s: ^Shell, parts: []string) {
	name := len(parts) > 1 ? parts[1] : "main"
	target := vfs.CartName(vfs.ResolvePath(ShellCwd(s), name))
	scn.OpenScn(s.editor, s.screen, s.fs, target)
}

CmdRunsh :: proc(s: ^Shell, parts: []string) {
	name := len(parts) > 1 ? parts[1] : "main"
	target := vfs.CartName(vfs.ResolvePath(ShellCwd(s), name))
	s.runRequest = vfs.FindFile(s.fs, target)
	if s.runRequest == nil do term.PutString(s.screen, "(yellow):file not found\n")
}
