package main

import "scn"
import "term"
import "gfx"
import "font"
import "vfs"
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

	gpu: gfx.Gpu
	gfx.InitGpu(&gpu, window, WindowSize)
	renderer := gfx.CreateRenderer(&gpu, term.GridSize)

	terminal: term.Terminal
	term.InitTerminal(&terminal)

	fs := new(vfs.VirtualFS)
	defer free(fs)
	vfs.InitFS(fs)

	editor: scn.Scn
	shell: Shell
	InitShell(&shell, &terminal, fs, &editor)

	fmt.printfln("grid: %d x %d", ScreenSize / font.GlyphWidth, ScreenSize / font.GlyphHeight)

	for {
		event: sdl.Event
		for sdl.PollEvent(&event) {
			#partial switch event.type {
			case .QUIT:
				return
			case .TEXT_INPUT:
				if editor.active {
					scn.ScnPutText(&editor, string(event.text.text))
				} else {
					ShellPutText(&shell, string(event.text.text))
				}
			case .KEY_DOWN:
				if editor.active {
					wasActive := editor.active
					scn.ScnKeyDown(&editor, event.key.key)
					if wasActive && !editor.active {
						PrintPrompt(&shell)
					}
				} else {
					switch event.key.key {
					case sdl.K_RETURN, sdl.K_KP_ENTER:
						ShellEnter(&shell)
					case sdl.K_BACKSPACE:
						ShellBackspace(&shell)
					}
				}
			}
		}
		if terminal.dirty {
			display := terminal.cells
			idx := terminal.cursorY * term.GridCols + terminal.cursorX
			if editor.active {
				ch := byte(display[idx] & 0x7F)
				display[idx] = term.PackCell(ch, .Black, .Yellow)
			} else {
				display[idx] = term.PackCell('_', terminal.fg, terminal.bg)
			}
			gfx.UploadCells(&gpu, &renderer, display[:])
			terminal.dirty = false
		}

		gfx.DrawFrame(&gpu, &renderer)
	}
}
