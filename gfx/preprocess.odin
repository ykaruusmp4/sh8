package gfx

import "core:fmt"
import "core:strings"

MaxText :: 48

// "abc" -> Str(array<u32, 48>(97u, 98u, 99u, 0u, ...), 3u)
ExpandStrings :: proc(source: string) -> string {
	b := strings.builder_make(context.temp_allocator)
	for i := 0; i < len(source); i += 1 {
		if source[i] != '"' {
			strings.write_byte(&b, source[i])
			continue
		}
		end := strings.index_byte(source[i + 1:], '"')
		if end < 0 {
			strings.write_string(&b, source[i:])
			break
		}
		text := source[i + 1:][:end]
		fmt.sbprintf(&b, "Str(array<u32, %d>(", MaxText)
		for k in 0 ..< MaxText {
			fmt.sbprintf(&b, "%du,", k < len(text) ? u32(text[k]) : 0)
		}
		fmt.sbprintf(&b, "), %du)", min(len(text), MaxText))
		i += end + 1
	}
	return strings.to_string(b)
}
