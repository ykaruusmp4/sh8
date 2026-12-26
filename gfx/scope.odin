package gfx

import "base:runtime"
import "core:strings"
import "vendor:wgpu"

ScopeResult :: struct {
	done, failed: bool,
	message:      string,
}

OnScope :: proc "c" (
	status: wgpu.PopErrorScopeStatus,
	errorType: wgpu.ErrorType,
	message: string,
	userData1, userData2: rawptr,
) {
	context = runtime.default_context()
	result := cast(^ScopeResult)userData1
	result.done = true
	result.failed = errorType != .NoError
	result.message = strings.clone(message, context.temp_allocator)
}

PopScope :: proc(gpu: ^Gpu) -> (message: string, ok: bool) {
	result: ScopeResult
	wgpu.DevicePopErrorScope(
		gpu.device,
		{mode = .AllowProcessEvents, callback = OnScope, userdata1 = &result},
	)
	for !result.done do wgpu.InstanceProcessEvents(gpu.instance)
	return result.message, !result.failed
}
