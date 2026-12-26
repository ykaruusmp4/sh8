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
	path := CartPath(name)
	if slash := strings.last_index_byte(path, '/'); slash >= 0 {
		if err := os.make_directory_all(path[:slash]); err != nil && err != .Exist do return false
	} else {
		_ = os.make_directory(CartDir)
	}
	data := strings.concatenate({CartHeader, code}, context.temp_allocator)
	return os.write_entire_file(path, data) == nil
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

// installs the bundled demo carts into the virtual filesystem under demos/,
// recreating the folder from scratch so it is always regenerable
InstallDemos :: proc(fs: ^VirtualFS) -> int {
	ClearDir(fs, DemosDir)
	_ = MakeDir(fs, DemosDir)

	infos, err := os.read_directory_by_path(ICartDir, -1, context.temp_allocator)
	if err != nil do return 0

	count := 0
	for info in infos {
		if !strings.has_suffix(info.name, CartExt) do continue
		src := strings.concatenate({ICartDir, "/", info.name}, context.temp_allocator)
		data, readErr := os.read_entire_file(src, context.temp_allocator)
		if readErr != nil do continue
		name := strings.concatenate({DemosDir, "/", info.name}, context.temp_allocator)
		if !PutFile(fs, name, strings.trim_prefix(string(data), CartHeader)) do continue
		count += 1
	}
	return count
}
