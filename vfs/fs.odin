package vfs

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
	WriteFile(
		fs,
		"demo.wgsl",
		`fn draw() {
  cls(0u);
  var s = "HELLO WORLD";
  for (var i = 0u; i < s.len; i++) {
    let y = 60.0 + sin(t * 4.0 + f32(i) * 0.6) * 5.0;
    chr(s.ch[i], 74 + i32(i) * 4, i32(y), 8u + i % 8u);
  }
  text("THIS IS SHCON", 70, 90, 14u);
  text("NICE TO MEET YOU", 64, 100, 12u);
  circfill(96, 118, 4, 8u);
}
`,
	)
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

WriteFile :: proc(fs: ^VirtualFS, name: string, content: string) -> bool {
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
