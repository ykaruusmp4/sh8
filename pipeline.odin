package main

import "vendor:wgpu"

ShaderSource :: #load("shader.wgsl", string)

Renderer :: struct {
	pipeline:  wgpu.RenderPipeline,
	bindGroup: wgpu.BindGroup,
}

CreateRenderer :: proc(gpu: ^Gpu) -> (renderer: Renderer) {
	glyphs := PackFont()
	fontBuffer := wgpu.DeviceCreateBuffer(
		gpu.device,
		&{usage = {.Storage, .CopyDst}, size = size_of(glyphs)},
	)
	wgpu.QueueWriteBuffer(gpu.queue, fontBuffer, 0, &glyphs, size_of(glyphs))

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

	bindEntry := wgpu.BindGroupEntry {
		binding = 0,
		buffer  = fontBuffer,
		size    = size_of(glyphs),
	}
	renderer.bindGroup = wgpu.DeviceCreateBindGroup(
		gpu.device,
		&{
			layout = wgpu.RenderPipelineGetBindGroupLayout(renderer.pipeline, 0),
			entryCount = 1,
			entries = &bindEntry,
		},
	)
	return
}
