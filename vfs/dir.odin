package vfs

import "core:strings"

FindDir :: proc(fs: ^VirtualFS, name: string) -> ^VirtualDir {
	for &d in fs.dirs {
		if d.used && DirName(&d) == name do return &d
	}
	return nil
}

PutDir :: proc(fs: ^VirtualFS, name: string) -> bool {
	if len(name) == 0 || len(name) > MaxFileName do return false
	if FindDir(fs, name) != nil do return true
	if FindFile(fs, name) != nil do return false
	for &d in fs.dirs {
		if !d.used {
			d.used = true
			d.nameLen = len(name)
			copy(d.name[:], name)
			return true
		}
	}
	return false
}

MakeDir :: proc(fs: ^VirtualFS, path: string) -> bool {
	if len(path) == 0 || len(path) > MaxFileName do return false
	if FindFile(fs, path) != nil || FindDir(fs, path) != nil do return false
	for i in 0 ..< len(path) {
		if path[i] == '/' {
			if !PutDir(fs, path[:i]) do return false
		}
	}
	return PutDir(fs, path)
}

DirExists :: proc(fs: ^VirtualFS, dir: string) -> bool {
	if len(dir) == 0 do return true
	if FindDir(fs, dir) != nil do return true
	prefix := strings.concatenate({dir, "/"}, context.temp_allocator)
	for &f in fs.files {
		if f.used && strings.has_prefix(FileName(&f), prefix) do return true
	}
	return false
}

ClearDir :: proc(fs: ^VirtualFS, dir: string) -> bool {
	if len(dir) == 0 do return false
	prefix := strings.concatenate({dir, "/"}, context.temp_allocator)
	for &f in fs.files {
		if !f.used do continue
		name := FileName(&f)
		if name == dir || strings.has_prefix(name, prefix) {
			f.used = false
			f.nameLen = 0
			f.size = 0
		}
	}
	for &d in fs.dirs {
		if !d.used do continue
		name := DirName(&d)
		if name == dir || strings.has_prefix(name, prefix) {
			d.used = false
			d.nameLen = 0
		}
	}
	return true
}
