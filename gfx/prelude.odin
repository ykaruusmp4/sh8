package gfx

// SHSL, the standard library every cart is compiled with
Prelude ::
	#load("../shsl/core.wgsl", string) +
	#load("../shsl/color.wgsl", string) +
	#load("../shsl/math.wgsl", string) +
	#load("../shsl/draw.wgsl", string) +
	#load("../shsl/text.wgsl", string) +
	#load("../shsl/layout.wgsl", string)
