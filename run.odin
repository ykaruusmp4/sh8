package main

import "gfx"
import "shell"
import "term"
import sdl "vendor:sdl3"

StartRun :: proc(app: ^App) {
	file := app.sh.runRequest
	app.sh.runRequest = nil

	demo, message, ok := gfx.CreateDemo(&app.gpu, string(file.data[:file.size]))
	if ok {
		app.demo = demo
		app.running = true
		app.startTicks = sdl.GetTicks()
	} else {
		term.PutString(&app.terminal, "(red):shader error\n(light_gray):")
		for i in 0 ..< min(len(message), 600) do term.PutChar(&app.terminal, message[i])
		term.PutChar(&app.terminal, '\n')
	}
	shell.PrintPrompt(&app.sh)
}

StopRun :: proc(app: ^App) {
	gfx.ReleaseDemo(&app.demo)
	app.running = false
	app.terminal.dirty = true
}

Draw :: proc(app: ^App) {
	if app.running {
		gfx.UploadTime(&app.gpu, &app.demo, f32(sdl.GetTicks() - app.startTicks) / 1000)
		gfx.DrawFrame(&app.gpu, &app.demo)
		return
	}
	t := &app.terminal
	if t.dirty {
		display := t.cells
		idx := t.cursorY * term.GridCols + t.cursorX
		if app.editor.active {
			display[idx] = term.PackCell(byte(display[idx] & 0x7F), .Black, .Yellow)
		} else {
			display[idx] = term.PackCell('_', t.fg, t.bg)
		}
		gfx.UploadCells(&app.gpu, &app.renderer, display[:])
		t.dirty = false
	}
	gfx.DrawFrame(&app.gpu, &app.renderer)
}
