package gfx

import "../font"
import "vendor:wgpu"

ShaderSource :: #load("../shaders/shader.wgsl", string)

Renderer :: struct {
	pipeline:   wgpu.RenderPipeline,
	bindGroup:  wgpu.BindGroup,
	cellBuffer: wgpu.Buffer,
}

CreateRenderer :: proc(gpu: ^Gpu, cellCount: int) -> (renderer: Renderer) {
	glyphs := font.PackFont()
	fontBuffer := wgpu.DeviceCreateBuffer(
		gpu.device,
		&{usage = {.Storage, .CopyDst}, size = size_of(glyphs)},
	)
	wgpu.QueueWriteBuffer(gpu.queue, fontBuffer, 0, &glyphs, size_of(glyphs))
	renderer.cellBuffer = wgpu.DeviceCreateBuffer(
		gpu.device,
		&{usage = {.Storage, .CopyDst}, size = u64(cellCount * size_of(u32))},
	)

	shaderModule := wgpu.DeviceCreateShaderModule(
		gpu.device,
		&{nextInChain = &wgpu.ShaderSourceWGSL{sType = .ShaderSourceWGSL, code = ShaderSource}},
	)

	colorTarget := wgpu.ColorTargetState {
		format    = gpu.surfaceConfig.format,
		writeMask = wgpu.ColorWriteMaskFlags_All,
	}
	renderer.pipeline = wgpu.DeviceCreateRenderPipeline(
		gpu.device,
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

	entries := [2]wgpu.BindGroupEntry {
		{binding = 0, buffer = fontBuffer, size = size_of(glyphs)},
		{binding = 1, buffer = renderer.cellBuffer, size = u64(cellCount * size_of(u32))},
	}
	renderer.bindGroup = wgpu.DeviceCreateBindGroup(
		gpu.device,
		&{
			layout = wgpu.RenderPipelineGetBindGroupLayout(renderer.pipeline, 0),
			entryCount = len(entries),
			entries = raw_data(&entries),
		},
	)
	return
}

UploadCells :: proc(gpu: ^Gpu, renderer: ^Renderer, cells: []u32) {
	wgpu.QueueWriteBuffer(gpu.queue, renderer.cellBuffer, 0, raw_data(cells), uint(len(cells) * size_of(u32)))
}
