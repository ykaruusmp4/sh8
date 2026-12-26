package gfx

import "vendor:wgpu"

ScreenWidth :: 384
ScreenHeight :: 288
MaxScale :: 3

Resize :: proc(gpu: ^Gpu, width, height: u32) {
	gpu.surfaceConfig.width = width
	gpu.surfaceConfig.height = height
	wgpu.SurfaceConfigure(gpu.surface, &gpu.surfaceConfig)
}

// keeps the screen centered, whatever the window size is
CenterViewport :: proc(gpu: ^Gpu, renderPass: wgpu.RenderPassEncoder) {
	w, h := f32(gpu.surfaceConfig.width), f32(gpu.surfaceConfig.height)
	scale := min(MaxScale, w / ScreenWidth, h / ScreenHeight)
	vw, vh := ScreenWidth * scale, ScreenHeight * scale
	wgpu.RenderPassEncoderSetViewport(renderPass, (w - vw) / 2, (h - vh) / 2, vw, vh, 0, 1)
}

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
		clearValue = {0.03, 0.03, 0.035, 1},
	}
	renderPass := wgpu.CommandEncoderBeginRenderPass(
		encoder,
		&{colorAttachmentCount = 1, colorAttachments = &colorAttachment},
	)
	CenterViewport(gpu, renderPass)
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
