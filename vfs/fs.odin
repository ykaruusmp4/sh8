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
	PutFile(fs, "demo.sh8", #load("../shaders/hello.wgsl", string))
	PutFile(fs, "shsl.sh8", strings.trim_prefix(#load("../icarts/shsl.sh8", string), CartHeader))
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
	if strings.contains_rune(name, '/') do return false
	return PutFile(fs, name, content) && SaveCart(name, content)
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
