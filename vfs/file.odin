package vfs

import "core:strings"

FindFile :: proc(fs: ^VirtualFS, name: string) -> ^VirtualFile {
	for &f in fs.files {
		if f.used && FileName(&f) == name do return &f
	}
	return nil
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
