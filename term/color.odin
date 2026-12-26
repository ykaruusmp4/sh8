package term

Color :: enum u8 {
	Black,
	DarkBlue,
	DarkPurple,
	DarkGreen,
	Brown,
	DarkGray,
	LightGray,
	White,
	Red,
	Orange,
	Yellow,
	Green,
	Blue,
	Indigo,
	Pink,
	Peach,
}

PackCell :: proc(ch: byte, fg: Color = .White, bg: Color = .Black) -> u32 {
	return u32(ch & 0x7F) | (u32(fg) << 8) | (u32(bg) << 12)
}

ParseColor :: proc(name: string) -> (Color, bool) {
	switch name {
	case "black":
		return .Black, true
	case "dark_blue":
		return .DarkBlue, true
	case "dark_purple":
		return .DarkPurple, true
	case "dark_green":
		return .DarkGreen, true
	case "brown":
		return .Brown, true
	case "dark_gray":
		return .DarkGray, true
	case "light_gray":
		return .LightGray, true
	case "white":
		return .White, true
	case "red":
		return .Red, true
	case "orange":
		return .Orange, true
	case "yellow":
		return .Yellow, true
	case "green":
		return .Green, true
	case "blue":
		return .Blue, true
	case "indigo":
		return .Indigo, true
	case "pink":
		return .Pink, true
	case "peach":
		return .Peach, true
	}
	return .White, false
}
