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
	_ = sdl.StartTextInput(window)
	defer _ = sdl.StopTextInput(window)

	gpu: Gpu
	InitGpu(&gpu, window)
	renderer := CreateRenderer(&gpu)

	term: Terminal
	InitTerminal(&term)
	PutString(&term, "(red):texto(yellow):colorido(green):foda\n(white):")

	fmt.printfln("grid: %d x %d", ScreenSize / GlyphWidth, ScreenSize / GlyphHeight)

	for {
		event: sdl.Event
		for sdl.PollEvent(&event) {
			#partial switch event.type {
			case .QUIT:
				return
			case .TEXT_INPUT:
				PutString(&term, string(event.text.text))
			case .KEY_DOWN:
				switch event.key.key {
				case sdl.K_RETURN, sdl.K_KP_ENTER:
					NewLine(&term)
				case sdl.K_BACKSPACE:
					Backspace(&term)
				}
			}
		}

		if term.dirty {
			display := term.cells
			display[term.cursorY * GridCols + term.cursorX] = PackCell('_', term.fg, term.bg)
			UploadCells(&gpu, &renderer, &display)
			term.dirty = false
		}

		DrawFrame(&gpu, &renderer)
	}
}
