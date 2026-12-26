package main

import "font"
import "vendor:wgpu"

ShaderSource :: #load("shader.wgsl", string)
GridCols :: 48
GridRows :: 32
GridSize :: GridCols * GridRows

Renderer :: struct {
	pipeline:   wgpu.RenderPipeline,
	bindGroup:  wgpu.BindGroup,
	cellBuffer: wgpu.Buffer,
}

CreateRenderer :: proc(gpu: ^Gpu) -> (renderer: Renderer) {
	glyphs := font.PackFont()
	fontBuffer := wgpu.DeviceCreateBuffer(
		gpu.device,
		&{usage = {.Storage, .CopyDst}, size = size_of(glyphs)},
	)
	wgpu.QueueWriteBuffer(gpu.queue, fontBuffer, 0, &glyphs, size_of(glyphs))
	renderer.cellBuffer = wgpu.DeviceCreateBuffer(
		gpu.device,
		&{usage = {.Storage, .CopyDst}, size = GridSize * size_of(u32)},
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
		{binding = 1, buffer = renderer.cellBuffer, size = GridSize * size_of(u32)},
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

UploadCells :: proc(gpu: ^Gpu, renderer: ^Renderer, cells: ^[GridSize]u32) {
	wgpu.QueueWriteBuffer(gpu.queue, renderer.cellBuffer, 0, cells, size_of(cells^))
}
