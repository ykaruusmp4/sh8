package main

import "core:fmt"
import sdl "vendor:sdl3"

ScreenSize :: 192
PixelScale :: 2
WindowSize :: ScreenSize * PixelScale

main :: proc() {
	if !sdl.Init({.VIDEO}) do fmt.panicf("SDL init failed: %s", sdl.GetError())
	defer sdl.Quit()

	window := sdl.CreateWindow("shcon", WindowSize, WindowSize, {})
	if window == nil do fmt.panicf("window creation failed: %s", sdl.GetError())
	defer sdl.DestroyWindow(window)

	gpu: Gpu
	InitGpu(&gpu, window)
	renderer := CreateRenderer(&gpu)

	term: Terminal
	InitTerminal(&term)
	PutString(&term, "hello\n")

	fmt.printfln("grid: %d x %d", ScreenSize / GlyphWidth, ScreenSize / GlyphHeight)

	for {
		event: sdl.Event
		for sdl.PollEvent(&event) {
			if event.type == .QUIT do return
		}

		if term.dirty {
			display := term.cells
			display[term.cursorY * GridCols + term.cursorX] = '_'
			UploadCells(&gpu, &renderer, &display)
			term.dirty = false
		}

		DrawFrame(&gpu, &renderer)
	}
}
