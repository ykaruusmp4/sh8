package vfs

import "core:strings"

MaxFiles :: 32
MaxFileName :: 32
MaxFileSize :: 8192

VirtualFile :: struct {
	used:    bool,
	name:    [MaxFileName]byte,
	nameLen: int,
	data:    [MaxFileSize]byte,
	size:    int,
}

VirtualFS :: struct {
	files: [MaxFiles]VirtualFile,
}

InitFS :: proc(fs: ^VirtualFS) {
	fs.files = {}
	LoadCarts(fs)
}

FileName :: proc(f: ^VirtualFile) -> string {
	return string(f.name[:f.nameLen])
}

FindFile :: proc(fs: ^VirtualFS, name: string) -> ^VirtualFile {
	for &f in fs.files {
		if f.used && FileName(&f) == name do return &f
	}
	return nil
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
	prefix := strings.concatenate({dir, "/"}, context.temp_allocator)
	for &f in fs.files {
		if f.used && strings.has_prefix(FileName(&f), prefix) do return true
	}
	return false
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
