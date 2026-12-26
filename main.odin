package main

import "base:runtime"
import "core:fmt"
import sdl "vendor:sdl3"
import "vendor:wgpu"
import "vendor:wgpu/sdl3glue"

SCREEN :: 192
SCALE :: 2
WINDOW :: SCREEN * SCALE

FONT_DATA := #load("assets/yk_4x6.bin")

SHADER :: `
@group(0) @binding(0) var<storage, read> font: array<u32, 128>;

@vertex
fn vs(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f {
    let p = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    return vec4f(p * 2.0 - 1.0, 0.0, 1.0);
}

@fragment
fn fs(@builtin(position) pos: vec4f) -> @location(0) vec4f {
    let p = vec2u(pos.xy) / 2u;           // SCALE
    let local = p % vec2u(4u, 6u);
    let cell = p / vec2u(4u, 6u);
    let ch = 32u + (cell.x + cell.y * 48u) % 95u;
    let on = (font[ch] >> (local.y * 4u + local.x)) & 1u;
    return vec4f(vec3f(f32(on)), 1.0);
}
`

adapter: wgpu.Adapter
device: wgpu.Device

on_adapter :: proc "c" (
	status: wgpu.RequestAdapterStatus,
	a: wgpu.Adapter,
	msg: string,
	u1, u2: rawptr,
) {
	context = runtime.default_context()
	if status != .Success do fmt.panicf("adapter: %v %s", status, msg)
	adapter = a
}

on_device :: proc "c" (
	status: wgpu.RequestDeviceStatus,
	d: wgpu.Device,
	msg: string,
	u1, u2: rawptr,
) {
	context = runtime.default_context()
	if status != .Success do fmt.panicf("device: %v %s", status, msg)
	device = d
}

pack_font :: proc() -> (out: [128]u32) {
	assert(len(FONT_DATA) == 128 * 6, "yk_4x6.bin devia ter 768 bytes")
	for c in 0 ..< 128 {
		for y in 0 ..< 6 {
			row := FONT_DATA[c * 6 + y]
			for x in 0 ..< 4 {
				if (row >> uint(7 - x)) & 1 == 1 {
					out[c] |= 1 << uint(y * 4 + x)
				}
			}
		}
	}
	return
}

main :: proc() {
	if !sdl.Init({.VIDEO}) do fmt.panicf("sdl: %s", sdl.GetError())
	defer sdl.Quit()

	window := sdl.CreateWindow("sh8", WINDOW, WINDOW, {})
	if window == nil do fmt.panicf("janela: %s", sdl.GetError())
	defer sdl.DestroyWindow(window)

	instance := wgpu.CreateInstance(nil)
	surface := sdl3glue.GetSurface(instance, window)

	wgpu.InstanceRequestAdapter(instance, &{compatibleSurface = surface}, {callback = on_adapter})
	for adapter == nil do wgpu.InstanceProcessEvents(instance)
	wgpu.AdapterRequestDevice(adapter, nil, {callback = on_device})
	for device == nil do wgpu.InstanceProcessEvents(instance)

	queue := wgpu.DeviceGetQueue(device)

	config := wgpu.SurfaceConfiguration {
		device      = device,
		format      = .BGRA8Unorm,
		usage       = {.RenderAttachment},
		width       = WINDOW,
		height      = WINDOW,
		presentMode = .Fifo,
		alphaMode   = .Opaque,
	}
	wgpu.SurfaceConfigure(surface, &config)

	font := pack_font()
	font_buf := wgpu.DeviceCreateBuffer(
		device,
		&{usage = {.Storage, .CopyDst}, size = size_of(font)},
	)
	wgpu.QueueWriteBuffer(queue, font_buf, 0, &font, size_of(font))

	module := wgpu.DeviceCreateShaderModule(
		device,
		&{nextInChain = &wgpu.ShaderSourceWGSL{sType = .ShaderSourceWGSL, code = SHADER}},
	)

	target := wgpu.ColorTargetState {
		format    = config.format,
		writeMask = wgpu.ColorWriteMaskFlags_All,
	}
	pipeline := wgpu.DeviceCreateRenderPipeline(
		device,
		&{
			vertex = {module = module, entryPoint = "vs"},
			fragment = &{module = module, entryPoint = "fs", targetCount = 1, targets = &target},
			primitive = {topology = .TriangleList},
			multisample = {count = 1, mask = 0xFFFFFFFF},
		},
	)

	entry := wgpu.BindGroupEntry {
		binding = 0,
		buffer  = font_buf,
		size    = size_of(font),
	}
	bind_group := wgpu.DeviceCreateBindGroup(
		device,
		&{
			layout = wgpu.RenderPipelineGetBindGroupLayout(pipeline, 0),
			entryCount = 1,
			entries = &entry,
		},
	)

	fmt.printfln("grade: %d x %d", SCREEN / 4, SCREEN / 6)

	for {
		e: sdl.Event
		for sdl.PollEvent(&e) {
			if e.type == .QUIT do return
		}

		frame := wgpu.SurfaceGetCurrentTexture(surface)
		if frame.status != .SuccessOptimal && frame.status != .SuccessSuboptimal {
			if frame.texture != nil do wgpu.TextureRelease(frame.texture)
			wgpu.SurfaceConfigure(surface, &config)
			continue
		}

		view := wgpu.TextureCreateView(frame.texture)
		encoder := wgpu.DeviceCreateCommandEncoder(device)

		color := wgpu.RenderPassColorAttachment {
			view       = view,
			loadOp     = .Clear,
			storeOp    = .Store,
			depthSlice = wgpu.DEPTH_SLICE_UNDEFINED,
		}
		pass := wgpu.CommandEncoderBeginRenderPass(
			encoder,
			&{colorAttachmentCount = 1, colorAttachments = &color},
		)
		wgpu.RenderPassEncoderSetPipeline(pass, pipeline)
		wgpu.RenderPassEncoderSetBindGroup(pass, 0, bind_group)
		wgpu.RenderPassEncoderDraw(pass, 3, 1, 0, 0)
		wgpu.RenderPassEncoderEnd(pass)
		wgpu.RenderPassEncoderRelease(pass)

		cmd := wgpu.CommandEncoderFinish(encoder)
		wgpu.QueueSubmit(queue, {cmd})
		wgpu.SurfacePresent(surface)

		wgpu.CommandBufferRelease(cmd)
		wgpu.CommandEncoderRelease(encoder)
		wgpu.TextureViewRelease(view)
		wgpu.TextureRelease(frame.texture)
	}
}
