package shell

import "core:encoding/json"
import "core:os"
import "core:strings"

MaxUser :: 32
UserFile :: "user.json"

UserConfig :: struct {
	user: string `json:"user"`,
}

ValidUser :: proc(user: string) -> bool {
	if len(user) == 0 || len(user) > MaxUser do return false
	for i in 0 ..< len(user) {
		ch := user[i]
		if ch < 33 || ch > 126 do return false
	}
	return true
}

LoadUser :: proc(buf: []byte) -> int {
	data, readErr := os.read_entire_file(UserFile, context.temp_allocator)
	if readErr != nil do return 0

	cfg: UserConfig
	unmarshalErr := json.unmarshal(data, &cfg, allocator = context.temp_allocator)
	if unmarshalErr != nil do return 0

	user := strings.trim_space(cfg.user)
	if !ValidUser(user) || len(user) > len(buf) do return 0
	copy(buf[:], user)
	return len(user)
}

SaveUser :: proc(user: string) -> bool {
	data, marshalErr := json.marshal(UserConfig{user = user}, allocator = context.temp_allocator)
	if marshalErr != nil do return false
	return os.write_entire_file(UserFile, data) == nil
}
