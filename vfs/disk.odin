package vfs

import "core:os"
import "core:strings"

CartDir :: "carts"
CartExt :: ".sh8"
CartHeader :: "sh8 1\n__code__\n"

// "foo" -> "foo.sh8"
CartName :: proc(name: string) -> string {
	if strings.has_suffix(name, CartExt) do return name
	return strings.concatenate({name, CartExt}, context.temp_allocator)
}

CartPath :: proc(name: string) -> string {
	return strings.concatenate({CartDir, "/", name}, context.temp_allocator)
}

SaveCart :: proc(name, code: string) -> bool {
	_ = os.make_directory(CartDir)
	data := strings.concatenate({CartHeader, code}, context.temp_allocator)
	return os.write_entire_file(CartPath(name), data) == nil
}

LoadCarts :: proc(fs: ^VirtualFS) {
	infos, err := os.read_directory_by_path(CartDir, -1, context.temp_allocator)
	if err != nil do return

	for info in infos {
		if !strings.has_suffix(info.name, CartExt) do continue
		data, readErr := os.read_entire_file(CartPath(info.name), context.temp_allocator)
		if readErr != nil do continue
		PutFile(fs, info.name, strings.trim_prefix(string(data), CartHeader))
	}
}
