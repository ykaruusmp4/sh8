package shell

import "../term"
import "../vfs"

import "core:strings"

ShellPutText :: proc(s: ^Shell, text: string) {
	term.PutString(s.screen, text)
}

ShellBackspace :: proc(s: ^Shell) {
	t := s.screen
	row := PromptRow(s)
	if t.cursorY < row do return
	if t.cursorY == row && t.cursorX <= s.promptX do return
	term.Backspace(t)
	s.historyPos = s.historyCount
}

ShellInput :: proc(s: ^Shell) -> string {
	t := s.screen
	row := PromptRow(s)
	buf: [512]byte
	n := 0
	for y := max(row, 0); y <= t.cursorY; y += 1 {
		startX := y == row ? s.promptX : 0
		endX := y == t.cursorY ? t.cursorX : t.lineLen[y]
		for x := startX; x < endX && n < len(buf); x += 1 {
			buf[n] = byte(t.cells[y * term.GridCols + x] & 0x7F)
			n += 1
		}
	}
	return strings.clone(string(buf[:n]), context.temp_allocator)
}

ShellSetInput :: proc(s: ^Shell, value: string) {
	t := s.screen
	row := PromptRow(s)
	for y := max(row, 0); y <= t.cursorY; y += 1 {
		startX := y == row ? s.promptX : 0
		endX := y == t.cursorY ? t.cursorX : t.lineLen[y]
		for x := startX; x < endX; x += 1 do t.cells[y * term.GridCols + x] = term.PackCell(' ')
	}
	t.cursorY = max(row, 0)
	t.cursorX = s.promptX
	t.lineLen[t.cursorY] = s.promptX
	for i := 0; i < len(value) && i < 512; i += 1 do term.PutChar(t, value[i])
	s.historyPos = s.historyCount
	t.dirty = true
}

ShellComplete :: proc(s: ^Shell) {
	input := ShellInput(s)
	if s.completionLen > 0 &&
	   len(input) >= s.completionLen &&
	   input[:s.completionLen] == string(s.completionPrefix[:s.completionLen]) {
		s.completionIndex += 1
	} else {
		s.completionLen = min(len(input), len(s.completionPrefix))
		copy(s.completionPrefix[:], input[:s.completionLen])
		s.completionIndex = 0
	}
	prefix := string(s.completionPrefix[:s.completionLen])
	matches: [vfs.MaxFiles + vfs.MaxDirs + 10]string
	count := 0
	space := strings.last_index_byte(prefix, ' ')
	argStart := space + 1
	argPrefix := prefix[argStart:]
	if space < 0 {
		commands := [10]string {
			"help",
			"clear",
			"info",
			"ls",
			"cd",
			"mkdir",
			"cp",
			"edit",
			"runsh",
			"install",
		}
		for name in commands {
			if strings.has_prefix(name, argPrefix) do AddCompletion(matches[:], &count, name)
		}
	} else {
		baseDir := ShellCwd(s)
		if slash := strings.last_index_byte(argPrefix, '/'); slash >= 0 {
			baseDir = vfs.ResolvePath(ShellCwd(s), argPrefix[:slash])
			argPrefix = argPrefix[slash + 1:]
		}

		for &d in s.fs.dirs {
			if !d.used do continue
			name := vfs.DirName(&d)
			if strings.has_prefix(name, baseDir) {
				rel := baseDir == "" ? name : name[len(baseDir) + 1:]
				if strings.index_byte(rel, '/') < 0 && strings.has_prefix(rel, argPrefix) do AddCompletion(matches[:], &count, strings.concatenate({rel, "/"}, context.temp_allocator))
			}
		}
		for &f in s.fs.files {
			if !f.used do continue
			name := vfs.FileName(&f)
			if strings.has_prefix(name, baseDir) {
				rel := baseDir == "" ? name : name[len(baseDir) + 1:]
				if strings.index_byte(rel, '/') < 0 && strings.has_prefix(rel, argPrefix) do AddCompletion(matches[:], &count, rel)
			}
		}
	}
	if count == 0 do return
	choice := matches[s.completionIndex % count]
	newInput := strings.concatenate({prefix[:argStart], choice}, context.temp_allocator)
	if space < 0 || s.completionIndex + 1 >= count do newInput = strings.concatenate({newInput, " "}, context.temp_allocator)
	ShellSetInput(s, newInput)
	s.historyPos = s.historyCount
}

AddCompletion :: proc(matches: []string, count: ^int, value: string) {
	for i in 0 ..< count^ {
		if matches[i] == value do return
	}
	if count^ >= len(matches) do return
	matches[count^] = value
	count^ += 1
}

ShellHistoryMove :: proc(s: ^Shell, delta: int) {
	if s.historyCount == 0 do return
	if s.historyPos == s.historyCount {
		draft := ShellInput(s)
		s.draftLen = min(len(draft), len(s.historyDraft))
		copy(s.historyDraft[:], draft[:s.draftLen])
	}
	s.historyPos = clamp(s.historyPos + delta, 0, s.historyCount)
	if s.historyPos == s.historyCount {
		ShellSetInput(s, string(s.historyDraft[:s.draftLen]))
	} else {
		ShellSetInput(s, string(s.history[s.historyPos][:s.historyLen[s.historyPos]]))
	}
}

ShellRemember :: proc(s: ^Shell, cmd: string) {
	if len(cmd) == 0 do return
	if s.historyCount > 0 && string(s.history[s.historyCount - 1][:s.historyLen[s.historyCount - 1]]) == cmd do return
	if s.historyCount == len(s.history) {
		for i in 1 ..< s.historyCount {
			s.history[i - 1] = s.history[i]
			s.historyLen[i - 1] = s.historyLen[i]
		}
		s.historyCount -= 1
	}
	n := min(len(cmd), len(s.history[0]))
	copy(s.history[s.historyCount][:], cmd[:n])
	s.historyLen[s.historyCount] = n
	s.historyCount += 1
	s.historyPos = s.historyCount
}

ShellEnter :: proc(s: ^Shell) {
	t := s.screen
	row := PromptRow(s)
	cmd := strings.trim_space(ShellInput(s))

	term.NewLine(t)
	if s.awaitingUser {
		if !ValidUser(cmd) {
			term.PutString(t, "(yellow):user invalido\n")
			PrintUserQuestion(s)
			return
		}
		s.userLen = len(cmd)
		copy(s.user[:], cmd)
		s.awaitingUser = false
		if !SaveUser(cmd) {
			term.PutString(t, "(yellow):failed to save user.json\n")
		}
		PrintPrompt(s)
		return
	}
	if len(cmd) > 0 {
		ShellRemember(s, cmd)
		ExecuteCommand(s, cmd)
	}
	if !s.editor.active && s.runRequest == nil do PrintPrompt(s)
}
