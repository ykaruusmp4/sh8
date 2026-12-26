package main

import "vendor:wgpu"

DrawFrame :: proc(gpu: ^Gpu, renderer: ^Renderer) {
	frame := wgpu.SurfaceGetCurrentTexture(gpu.surface)
	if frame.status != .SuccessOptimal && frame.status != .SuccessSuboptimal {
		if frame.texture != nil do wgpu.TextureRelease(frame.texture)
		wgpu.SurfaceConfigure(gpu.surface, &gpu.surfaceConfig)
		return
	}
	defer wgpu.TextureRelease(frame.texture)

	view := wgpu.TextureCreateView(frame.texture)
	defer wgpu.TextureViewRelease(view)
	encoder := wgpu.DeviceCreateCommandEncoder(gpu.device)
	defer wgpu.CommandEncoderRelease(encoder)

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
	wgpu.RenderPassEncoderSetPipeline(renderPass, renderer.pipeline)
	wgpu.RenderPassEncoderSetBindGroup(renderPass, 0, renderer.bindGroup)
	wgpu.RenderPassEncoderDraw(renderPass, 3, 1, 0, 0)
	wgpu.RenderPassEncoderEnd(renderPass)
	wgpu.RenderPassEncoderRelease(renderPass)

	commandBuffer := wgpu.CommandEncoderFinish(encoder)
	defer wgpu.CommandBufferRelease(commandBuffer)
	wgpu.QueueSubmit(gpu.queue, {commandBuffer})
	wgpu.SurfacePresent(gpu.surface)
}
