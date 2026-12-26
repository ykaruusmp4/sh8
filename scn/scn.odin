package scn

import "../term"
import "../vfs"
import "core:strings"

Template :: #load("../shaders/template.wgsl", string)

ScnMode :: enum {
	Normal,
	Insert,
	Visual,
	Command,
}

Scn :: struct {
	active:       bool,
	screen:       ^term.Terminal,
	fs:           ^vfs.VirtualFS,
	fileName:     [vfs.MaxFileName]byte,
	nameLen:      int,
	buf:          [vfs.MaxFileSize]byte,
	bufLen:       int,
	cursor:       int,
	scrollY:      int,
	scrollX:      int,
	mode:         ScnMode,
	cmdBuf:       [32]byte,
	cmdLen:       int,
	pendingG:     bool,
	colors:       [vfs.MaxFileSize]term.Color,
	dirty:        bool,
	message:      [96]byte,
	messageLen:   int,
	runRequested: bool,
}

OpenScn :: proc(ed: ^Scn, screen: ^term.Terminal, fs: ^vfs.VirtualFS, name: string) {
	ed.active = true
	ed.screen = screen
	ed.fs = fs
	ed.nameLen = min(len(name), vfs.MaxFileName)
	copy(ed.fileName[:], name[:ed.nameLen])
	ed.cursor, ed.scrollY, ed.scrollX, ed.cmdLen, ed.bufLen = 0, 0, 0, 0, 0
	ed.mode = .Normal
	ed.pendingG = false
	ed.dirty = false
	ed.messageLen = 0
	ed.runRequested = false

	if f := vfs.FindFile(fs, string(ed.fileName[:ed.nameLen])); f != nil {
		ed.bufLen = min(f.size, vfs.MaxFileSize)
		copy(ed.buf[:], f.data[:ed.bufLen])
	} else {
		ed.bufLen = copy(ed.buf[:], Template)
	}
	RenderScn(ed)
}

ScnMessage :: proc(ed: ^Scn, message: string) {
	msg := message
	if nl := strings.index_byte(msg, '\n'); nl >= 0 do msg = msg[:nl]
	ed.messageLen = min(len(msg), len(ed.message))
	copy(ed.message[:], msg[:ed.messageLen])
}

CloseScn :: proc(ed: ^Scn) {
	ed.active = false
	ed.dirty = false
	ed.messageLen = 0
	ed.runRequested = false
	term.InitTerminal(ed.screen)
}
