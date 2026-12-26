package main

import "base:runtime"
import "core:fmt"
import sdl "vendor:sdl3"
import "vendor:wgpu"
import "vendor:wgpu/sdl3glue"

ScreenSize :: 192
PixelScale :: 2
WindowSize :: ScreenSize * PixelScale
GlyphWidth :: 4
GlyphHeight :: 6
GlyphCount :: 128

FontData := #load("assets/yk_4x6.bin")

ShaderSource :: `
@group(0) @binding(0) var<storage, read> font: array<u32, 128>;

@vertex
fn vsMain(@builtin(vertex_index) vertexIndex: u32) -> @builtin(position) vec4f {
    let uv = vec2f(f32((vertexIndex << 1u) & 2u), f32(vertexIndex & 2u));
    return vec4f(uv * 2.0 - 1.0, 0.0, 1.0);
}

@fragment
fn fsMain(@builtin(position) position: vec4f) -> @location(0) vec4f {
    let pixel = vec2u(position.xy) / 2u; // PixelScale
    let glyphSize = vec2u(4u, 6u);
    let cell = pixel / glyphSize;
    let local = pixel % glyphSize;
    let code = 32u + (cell.x + cell.y * 48u) % 95u;
    let isOn = (font[code] >> (local.y * 4u + local.x)) & 1u;
    return vec4f(vec3f(f32(isOn)), 1.0);
}
`

gpuAdapter: wgpu.Adapter
gpuDevice: wgpu.Device

OnAdapter :: proc "c" (
	status: wgpu.RequestAdapterStatus,
	adapter: wgpu.Adapter,
	message: string,
	userData1, userData2: rawptr,
) {
	context = runtime.default_context()
	if status != .Success do fmt.panicf("adapter request failed: %v %s", status, message)
	gpuAdapter = adapter
}

OnDevice :: proc "c" (
	status: wgpu.RequestDeviceStatus,
	device: wgpu.Device,
	message: string,
	userData1, userData2: rawptr,
) {
	context = runtime.default_context()
	if status != .Success do fmt.panicf("device request failed: %v %s", status, message)
	gpuDevice = device
}

PackFont :: proc() -> (glyphs: [GlyphCount]u32) {
	assert(len(FontData) == GlyphCount * GlyphHeight, "yk_4x6.bin should be 768 bytes")
	for code in 0 ..< GlyphCount {
		for y in 0 ..< GlyphHeight {
			row := FontData[code * GlyphHeight + y]
			for x in 0 ..< GlyphWidth {
				if (row >> uint(7 - x)) & 1 == 1 {
					glyphs[code] |= 1 << uint(y * GlyphWidth + x)
				}
			}
		}
	}
	return
}

main :: proc() {
	if !sdl.Init({.VIDEO}) do fmt.panicf("SDL init failed: %s", sdl.GetError())
	defer sdl.Quit()

	window := sdl.CreateWindow("shcon", WindowSize, WindowSize, {})
	if window == nil do fmt.panicf("window creation failed: %s", sdl.GetError())
	defer sdl.DestroyWindow(window)

	instance := wgpu.CreateInstance(nil)
	surface := sdl3glue.GetSurface(instance, window)

	wgpu.InstanceRequestAdapter(instance, &{compatibleSurface = surface}, {callback = OnAdapter})
	for gpuAdapter == nil do wgpu.InstanceProcessEvents(instance)
	wgpu.AdapterRequestDevice(gpuAdapter, nil, {callback = OnDevice})
	for gpuDevice == nil do wgpu.InstanceProcessEvents(instance)

	queue := wgpu.DeviceGetQueue(gpuDevice)

	surfaceConfig := wgpu.SurfaceConfiguration {
		device      = gpuDevice,
		format      = .BGRA8Unorm,
		usage       = {.RenderAttachment},
		width       = WindowSize,
		height      = WindowSize,
		presentMode = .Fifo,
		alphaMode   = .Opaque,
	}
	wgpu.SurfaceConfigure(surface, &surfaceConfig)

	glyphs := PackFont()
	fontBuffer := wgpu.DeviceCreateBuffer(
		gpuDevice,
		&{usage = {.Storage, .CopyDst}, size = size_of(glyphs)},
	)
	wgpu.QueueWriteBuffer(queue, fontBuffer, 0, &glyphs, size_of(glyphs))

	shaderModule := wgpu.DeviceCreateShaderModule(
		gpuDevice,
		&{nextInChain = &wgpu.ShaderSourceWGSL{sType = .ShaderSourceWGSL, code = ShaderSource}},
	)

	colorTarget := wgpu.ColorTargetState {
		format    = surfaceConfig.format,
		writeMask = wgpu.ColorWriteMaskFlags_All,
	}
	pipeline := wgpu.DeviceCreateRenderPipeline(
		gpuDevice,
		&{
			vertex = {module = shaderModule, entryPoint = "vsMain"},
			fragment = &{
				module = shaderModule,
				entryPoint = "fsMain",
				targetCount = 1,
				targets = &colorTarget,
			},
			primitive = {topology = .TriangleList},
			multisample = {count = 1, mask = 0xFFFFFFFF},
		},
	)

	bindEntry := wgpu.BindGroupEntry {
		binding = 0,
		buffer  = fontBuffer,
		size    = size_of(glyphs),
	}
	bindGroup := wgpu.DeviceCreateBindGroup(
		gpuDevice,
		&{
			layout = wgpu.RenderPipelineGetBindGroupLayout(pipeline, 0),
			entryCount = 1,
			entries = &bindEntry,
		},
	)

	fmt.printfln("grid: %d x %d", ScreenSize / GlyphWidth, ScreenSize / GlyphHeight)

	for {
		event: sdl.Event
		for sdl.PollEvent(&event) {
			if event.type == .QUIT do return
		}

		frame := wgpu.SurfaceGetCurrentTexture(surface)
		if frame.status != .SuccessOptimal && frame.status != .SuccessSuboptimal {
			if frame.texture != nil do wgpu.TextureRelease(frame.texture)
			wgpu.SurfaceConfigure(surface, &surfaceConfig)
			continue
		}

		view := wgpu.TextureCreateView(frame.texture)
		encoder := wgpu.DeviceCreateCommandEncoder(gpuDevice)

		colorAttachment := wgpu.RenderPassColorAttachment {
			view       = view,
			loadOp     = .Clear,
			storeOp    = .Store,
			depthSlice = wgpu.DEPTH_SLICE_UNDEFINED,
		}
		renderPass := wgpu.CommandEncoderBeginRenderPass(
			encoder,
			&{colorAttachmentCount = 1, colorAttachments = &colorAttachment},
		)
		wgpu.RenderPassEncoderSetPipeline(renderPass, pipeline)
		wgpu.RenderPassEncoderSetBindGroup(renderPass, 0, bindGroup)
		wgpu.RenderPassEncoderDraw(renderPass, 3, 1, 0, 0)
		wgpu.RenderPassEncoderEnd(renderPass)
		wgpu.RenderPassEncoderRelease(renderPass)

		commandBuffer := wgpu.CommandEncoderFinish(encoder)
		wgpu.QueueSubmit(queue, {commandBuffer})
		wgpu.SurfacePresent(surface)

		wgpu.CommandBufferRelease(commandBuffer)
		wgpu.CommandEncoderRelease(encoder)
		wgpu.TextureViewRelease(view)
		wgpu.TextureRelease(frame.texture)
	}
}
