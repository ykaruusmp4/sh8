package vfs

import "core:strings"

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
