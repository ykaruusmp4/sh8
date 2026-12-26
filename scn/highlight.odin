package scn

import "../term"

WordColor :: proc(word: string) -> term.Color {
	switch word {
	case "fn", "var", "let", "const", "struct", "return", "true", "false",
	     "if", "else", "for", "while", "loop", "switch", "case", "default", "break", "continue", "in", "draw":
		return .Pink
	case "__logic__", "__shader__":
		return .Orange
	case "bool", "i32", "u32", "f32", "array", "Str", "vec2f", "vec3f", "vec4f",
	     "vec2i", "vec3i", "vec4i", "vec2u", "vec3u", "vec4u", "mat2x2f", "mat3x3f":
		return .Blue
	case "cls", "pset", "rect", "rectfill", "circ", "circfill", "line", "heart",
	     "chr", "bigchr", "text", "bigtext", "stext", "wavytext", "num",
	     "centerx", "ctext", "column", "coltext",
	     "rgb", "hsv", "blend", "bayer", "rainbow",
	     "wave", "wave01", "remap", "rot", "screenuv", "centered",
	     "hash", "noise", "sdcircle", "sdbox":
		return .Green
	case "abs", "all", "any", "atan2", "ceil", "clamp", "cos", "distance", "dot", "floor",
	     "fract", "length", "max", "min", "mix", "normalize", "pow", "round", "select",
	     "sign", "sin", "smoothstep", "sqrt", "step":
		return .Indigo
	case "t", "px", "col", "SIZE", "CENTER", "PI", "TAU",
	     "black", "dark_blue", "dark_purple", "dark_green", "brown", "dark_gray",
	     "light_gray", "white", "red", "orange", "yellow", "green", "blue",
	     "indigo", "pink", "peach":
		return .Peach
	}
	return .White
}

IsWordByte :: proc(c: byte) -> bool {
	switch c {
	case 'a' ..= 'z', 'A' ..= 'Z', '0' ..= '9', '_':
		return true
	}
	return false
}

// one color per byte of the source
Highlight :: proc(src: []byte, colors: []term.Color) {
	for i := 0; i < len(src); {
		start := i
		c := src[i]
		next: byte = i + 1 < len(src) ? src[i + 1] : 0
		color := term.Color.LightGray

		switch {
		case c == '/' && next == '/':
			for i < len(src) && src[i] != '\n' do i += 1
			color = .DarkGray
		case c == '/' && next == '*':
			i += 2
			for i < len(src) && !(src[i - 1] == '*' && src[i] == '/' && i > start + 2) do i += 1
			i = min(i + 1, len(src))
			color = .DarkGray
		case c == '"':
			i += 1
			for i < len(src) && src[i] != '"' && src[i] != '\n' do i += 1
			if i < len(src) && src[i] == '"' do i += 1
			color = .Yellow
		case c >= '0' && c <= '9':
			for i < len(src) && (IsWordByte(src[i]) || src[i] == '.') do i += 1
			color = .Orange
		case IsWordByte(c):
			for i < len(src) && IsWordByte(src[i]) do i += 1
			color = WordColor(string(src[start:i]))
		case:
			i += 1
		}

		for k in start ..< i do colors[k] = color
	}
}
