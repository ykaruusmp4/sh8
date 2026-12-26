package vfs

import "core:os"
import "core:strings"

CartDir :: "carts"
ICartDir :: "icarts"
DemosDir :: "demos"
CartExt :: ".sh8"
CartHeader :: "sh8 1\n"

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

// installs the bundled demo carts into demos/ and the virtual filesystem
InstallDemos :: proc(fs: ^VirtualFS) -> int {
	_ = os.make_directory(DemosDir)
	infos, err := os.read_directory_by_path(ICartDir, -1, context.temp_allocator)
	if err != nil do return 0

	count := 0
	for info in infos {
		if !strings.has_suffix(info.name, CartExt) do continue
		src := strings.concatenate({ICartDir, "/", info.name}, context.temp_allocator)
		data, readErr := os.read_entire_file(src, context.temp_allocator)
		if readErr != nil do continue
		dst := strings.concatenate({DemosDir, "/", info.name}, context.temp_allocator)
		if os.write_entire_file(dst, data) != nil do continue
		PutFile(fs, info.name, strings.trim_prefix(string(data), CartHeader))
		count += 1
	}
	return count
}
