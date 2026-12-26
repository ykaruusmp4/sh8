package vfs

import "core:strings"

MaxFiles :: 32
MaxDirs :: 32
MaxFileName :: 32
MaxFileSize :: 8192

VirtualFile :: struct {
	used:    bool,
	name:    [MaxFileName]byte,
	nameLen: int,
	data:    [MaxFileSize]byte,
	size:    int,
}

VirtualDir :: struct {
	used:    bool,
	name:    [MaxFileName]byte,
	nameLen: int,
}

VirtualFS :: struct {
	files: [MaxFiles]VirtualFile,
	dirs:  [MaxDirs]VirtualDir,
}

InitFS :: proc(fs: ^VirtualFS) {
	fs.files = {}
	fs.dirs = {}
	LoadCarts(fs)
}

FileName :: proc(f: ^VirtualFile) -> string {
	return string(f.name[:f.nameLen])
}

DirName :: proc(d: ^VirtualDir) -> string {
	return string(d.name[:d.nameLen])
}

FindFile :: proc(fs: ^VirtualFS, name: string) -> ^VirtualFile {
	for &f in fs.files {
		if f.used && FileName(&f) == name do return &f
	}
	return nil
}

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

CopyFile :: proc(fs: ^VirtualFS, src, dst: string) -> bool {
	if src == dst do return false
	f := FindFile(fs, src)
	if f == nil do return false
	return PutFile(fs, dst, string(f.data[:f.size]))
}

// memory + disk
WriteFile :: proc(fs: ^VirtualFS, name: string, content: string) -> bool {
	if len(name) == 0 || strings.has_prefix(name, "/") do return false
	rest := name
	for part in strings.split_iterator(&rest, "/") {
		if len(part) == 0 || part == "." || part == ".." do return false
	}
	return PutFile(fs, name, content) && SaveCart(name, content)
}

NormalizePath :: proc(path: string) -> string {
	parts: [16]string
	count := 0
	rest := path
	for part in strings.split_iterator(&rest, "/") {
		if len(part) == 0 || part == "." do continue
		if part == ".." {
			if count > 0 do count -= 1
			continue
		}
		if count < len(parts) {
			parts[count] = part
			count += 1
		}
	}
	if count == 0 do return ""

	b := strings.builder_make(context.temp_allocator)
	for i in 0 ..< count {
		if i > 0 do strings.write_byte(&b, '/')
		strings.write_string(&b, parts[i])
	}
	return strings.to_string(b)
}

ResolvePath :: proc(cwd, path: string) -> string {
	if strings.has_prefix(path, "/") do return NormalizePath(path)
	if len(cwd) == 0 do return NormalizePath(path)
	joined := strings.concatenate({cwd, "/", path}, context.temp_allocator)
	return NormalizePath(joined)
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

// memory only
PutFile :: proc(fs: ^VirtualFS, name: string, content: string) -> bool {
	if len(name) == 0 || len(name) > MaxFileName || len(content) > MaxFileSize do return false

	target := FindFile(fs, name)
	if target == nil {
		for &f in fs.files {
			if !f.used {
				target = &f
				break
			}
		}
	}
	if target == nil do return false

	target.used = true
	target.nameLen = len(name)
	copy(target.name[:], name)
	target.size = len(content)
	copy(target.data[:], content)
	return true
}
