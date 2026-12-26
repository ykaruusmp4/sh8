package vfs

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
