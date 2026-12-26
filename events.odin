package main

import "gfx"
import "scn"
import "shell"
import sdl "vendor:sdl3"

HandleEvents :: proc(app: ^App) -> bool {
	event: sdl.Event
	for sdl.PollEvent(&event) {
		#partial switch event.type {
		case .QUIT:
			return false
		case .TEXT_INPUT:
			if app.running do continue
			text := string(event.text.text)
			if app.editor.active {
				scn.ScnPutText(&app.editor, text)
			} else {
				shell.ShellPutText(&app.sh, text)
			}
		case .KEY_DOWN:
			if event.key.key == sdl.K_F11 {
				ToggleFullscreen(sdl.GetWindowFromID(event.key.windowID))
			} else {
				KeyDown(app, event.key.key)
			}
		case .WINDOW_PIXEL_SIZE_CHANGED:
			gfx.Resize(&app.gpu, u32(event.window.data1), u32(event.window.data2))
		}
	}
	return true
}

ToggleFullscreen :: proc(window: ^sdl.Window) {
	full := .FULLSCREEN in sdl.GetWindowFlags(window)
	_ = sdl.SetWindowFullscreen(window, !full)
}

KeyDown :: proc(app: ^App, key: sdl.Keycode) {
	if app.running {
		if key == sdl.K_ESCAPE do StopRun(app)
		return
	}
	if app.editor.active {
		scn.ScnKeyDown(&app.editor, key)
		if app.editor.runRequested do StartEditorRun(app)
		if !app.editor.active && !app.running do shell.PrintPrompt(&app.sh)
		return
	}
	switch key {
	case sdl.K_RETURN, sdl.K_KP_ENTER:
		shell.ShellEnter(&app.sh)
		if app.sh.runRequest != nil do StartRun(app)
	case sdl.K_BACKSPACE:
		shell.ShellBackspace(&app.sh)
	case sdl.K_UP:
		shell.ShellHistoryMove(&app.sh, -1)
	case sdl.K_DOWN:
		shell.ShellHistoryMove(&app.sh, 1)
	case sdl.K_TAB:
		shell.ShellComplete(&app.sh)
	}
}
