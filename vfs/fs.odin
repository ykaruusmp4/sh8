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
		`@fragment
fn fsMain(@builtin(position) pos: vec4f)
    -> @location(0) vec4f {
  let p = floor(pos.xy / 2.0) / 192.0;
  let k = u.time + p.xyx * 6.0;
  let c = cos(k + vec3f(0.0, 2.0, 4.0));
  return vec4f(0.5 + 0.5 * c, 1.0);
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
