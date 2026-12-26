package main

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
			KeyDown(app, event.key.key)
		}
	}
	return true
}

KeyDown :: proc(app: ^App, key: sdl.Keycode) {
	if app.running {
		if key == sdl.K_ESCAPE do StopRun(app)
		return
	}
	if app.editor.active {
		scn.ScnKeyDown(&app.editor, key)
		if !app.editor.active do shell.PrintPrompt(&app.sh)
		return
	}
	switch key {
	case sdl.K_RETURN, sdl.K_KP_ENTER:
		shell.ShellEnter(&app.sh)
		if app.sh.runRequest != nil do StartRun(app)
	case sdl.K_BACKSPACE:
		shell.ShellBackspace(&app.sh)
	}
}
