package gfx

import "core:fmt"
import "core:strings"

// draw {            -> fn draw() {
// for i in 0..10 {  -> for (var i = i32(0); i < i32(10); i++) {
ExpandSugar :: proc(source: string) -> string {
	b := strings.builder_make(context.temp_allocator)
	rest := source
	for line in strings.split_lines_iterator(&rest) {
		ExpandLine(&b, line)
		strings.write_byte(&b, '\n')
	}
	return strings.to_string(b)
}

ExpandLine :: proc(b: ^strings.Builder, line: string) {
	code := strings.trim_space(line)
	// section markers (__logic__, __shader__) only organize the cart
	if strings.has_prefix(code, "__") && strings.has_suffix(code, "__") do return
	if code == "draw {" {
		strings.write_string(b, "fn draw() {")
		return
	}
	if strings.has_prefix(code, "for ") && strings.has_suffix(code, "{") {
		head := code[4:len(code) - 1]
		at := strings.index(head, " in ")
		dots := strings.index(head, "..")
		if at > 0 && dots > at {
			name := strings.trim_space(head[:at])
			from := strings.trim_space(head[at + 4:dots])
			to := strings.trim_space(head[dots + 2:])
			fmt.sbprintf(b, "for (var %s = i32(%s); %s < i32(%s); %s++) {{", name, from, name, to, name)
			return
		}
	}
	strings.write_string(b, line)
}
