package shell

import "../term"
import "../vfs"
import "core:fmt"
import "core:strings"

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
