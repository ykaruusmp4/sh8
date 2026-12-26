package gfx

import "base:runtime"
import "core:fmt"
import sdl "vendor:sdl3"
import "vendor:wgpu"
import "vendor:wgpu/sdl3glue"

Gpu :: struct {
	instance:      wgpu.Instance,
	surface:       wgpu.Surface,
	adapter:       wgpu.Adapter,
	device:        wgpu.Device,
	queue:         wgpu.Queue,
	surfaceConfig: wgpu.SurfaceConfiguration,
}

OnAdapter :: proc "c" (
	status: wgpu.RequestAdapterStatus,
	adapter: wgpu.Adapter,
	message: string,
	userData1, userData2: rawptr,
) {
	context = runtime.default_context()
	if status != .Success do fmt.panicf("adapter request failed: %v %s", status, message)
	(cast(^Gpu)userData1).adapter = adapter
}

OnDevice :: proc "c" (
	status: wgpu.RequestDeviceStatus,
	device: wgpu.Device,
	message: string,
	userData1, userData2: rawptr,
) {
	context = runtime.default_context()
	if status != .Success do fmt.panicf("device request failed: %v %s", status, message)
	(cast(^Gpu)userData1).device = device
}

InitGpu :: proc(gpu: ^Gpu, window: ^sdl.Window, width, height: u32) {
	gpu.instance = wgpu.CreateInstance(nil)
	gpu.surface = sdl3glue.GetSurface(gpu.instance, window)

	wgpu.InstanceRequestAdapter(
		gpu.instance,
		&{compatibleSurface = gpu.surface},
		{callback = OnAdapter, userdata1 = gpu},
	)
	for gpu.adapter == nil do wgpu.InstanceProcessEvents(gpu.instance)
	wgpu.AdapterRequestDevice(gpu.adapter, nil, {callback = OnDevice, userdata1 = gpu})
	for gpu.device == nil do wgpu.InstanceProcessEvents(gpu.instance)

	gpu.queue = wgpu.DeviceGetQueue(gpu.device)
	gpu.surfaceConfig = {
		device      = gpu.device,
		format      = .BGRA8Unorm,
		usage       = {.RenderAttachment},
		width       = width,
		height      = height,
		presentMode = .Fifo,
		alphaMode   = .Opaque,
	}
	wgpu.SurfaceConfigure(gpu.surface, &gpu.surfaceConfig)
}
