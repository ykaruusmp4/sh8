package main

import "core:fmt"
import "gfx"
import "scn"
import "shell"
import "term"
import sdl "vendor:sdl3"
import "vfs"

WindowWidth :: 1152
WindowHeight :: 864

App :: struct {
	gpu:        gfx.Gpu,
	renderer:   gfx.Renderer,
	demo:       gfx.Renderer,
	running:    bool,
	startTicks: u64,
	terminal:   term.Terminal,
	fs:         ^vfs.VirtualFS,
	editor:     scn.Scn,
	sh:         shell.Shell,
}

main :: proc() {
	if !sdl.Init({.VIDEO}) do fmt.panicf("SDL init failed: %s", sdl.GetError())
	defer sdl.Quit()

	window := sdl.CreateWindow("shcon", WindowWidth, WindowHeight, {})
	if window == nil do fmt.panicf("window creation failed: %s", sdl.GetError())
	defer sdl.DestroyWindow(window)
	_ = sdl.StartTextInput(window)
	defer _ = sdl.StopTextInput(window)

	app: App
	gfx.InitGpu(&app.gpu, window, WindowWidth, WindowHeight)
	app.renderer = gfx.CreateRenderer(&app.gpu, term.GridSize)
	term.InitTerminal(&app.terminal)
	app.fs = new(vfs.VirtualFS)
	defer free(app.fs)
	vfs.InitFS(app.fs)
	shell.InitShell(&app.sh, &app.terminal, app.fs, &app.editor)

	for HandleEvents(&app) {
		Draw(&app)
		free_all(context.temp_allocator)
	}
}
