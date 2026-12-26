package gfx

import "base:runtime"
import "core:strings"
import "vendor:wgpu"

Prelude :: `
struct Uniforms { time: f32, size: f32, pad: vec2f }
@group(0) @binding(0) var<uniform> u: Uniforms;

@vertex
fn vsMain(@builtin(vertex_index) i: u32) -> @builtin(position) vec4f {
    let uv = vec2f(f32((i << 1u) & 2u), f32(i & 2u));
    return vec4f(uv * 2.0 - 1.0, 0.0, 1.0);
}
`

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

CreateDemo :: proc(gpu: ^Gpu, source: string) -> (demo: Renderer, message: string, ok: bool) {
	wgpu.DevicePushErrorScope(gpu.device, .Validation)

	code := strings.concatenate({Prelude, source}, context.temp_allocator)
	module := wgpu.DeviceCreateShaderModule(
		gpu.device,
		&{nextInChain = &wgpu.ShaderSourceWGSL{sType = .ShaderSourceWGSL, code = code}},
	)
	defer wgpu.ShaderModuleRelease(module)

	entry := wgpu.BindGroupLayoutEntry {
		binding = 0,
		visibility = {.Fragment},
		buffer = {type = .Uniform},
	}
	layout := wgpu.DeviceCreateBindGroupLayout(gpu.device, &{entryCount = 1, entries = &entry})
	defer wgpu.BindGroupLayoutRelease(layout)
	pipelineLayout := wgpu.DeviceCreatePipelineLayout(
		gpu.device,
		&{bindGroupLayoutCount = 1, bindGroupLayouts = &layout},
	)
	defer wgpu.PipelineLayoutRelease(pipelineLayout)

	target := wgpu.ColorTargetState {
		format    = gpu.surfaceConfig.format,
		writeMask = wgpu.ColorWriteMaskFlags_All,
	}
	demo.pipeline = wgpu.DeviceCreateRenderPipeline(
		gpu.device,
		&{
			layout = pipelineLayout,
			vertex = {module = module, entryPoint = "vsMain"},
			fragment = &{
				module = module,
				entryPoint = "fsMain",
				targetCount = 1,
				targets = &target,
			},
			primitive = {topology = .TriangleList},
			multisample = {count = 1, mask = 0xFFFFFFFF},
		},
	)

	demo.cellBuffer = wgpu.DeviceCreateBuffer(
		gpu.device,
		&{usage = {.Uniform, .CopyDst}, size = 16},
	)
	bind := wgpu.BindGroupEntry {
		binding = 0,
		buffer  = demo.cellBuffer,
		size    = 16,
	}
	demo.bindGroup = wgpu.DeviceCreateBindGroup(
		gpu.device,
		&{layout = layout, entryCount = 1, entries = &bind},
	)

	result: ScopeResult
	wgpu.DevicePopErrorScope(
		gpu.device,
		{mode = .AllowProcessEvents, callback = OnScope, userdata1 = &result},
	)
	for !result.done do wgpu.InstanceProcessEvents(gpu.instance)

	if result.failed do ReleaseDemo(&demo)
	return demo, result.message, !result.failed
}

UploadTime :: proc(gpu: ^Gpu, demo: ^Renderer, seconds: f32) {
	data := [4]f32{seconds, f32(gpu.surfaceConfig.width), 0, 0}
	wgpu.QueueWriteBuffer(gpu.queue, demo.cellBuffer, 0, &data, size_of(data))
}

ReleaseDemo :: proc(demo: ^Renderer) {
	wgpu.RenderPipelineRelease(demo.pipeline)
	wgpu.BindGroupRelease(demo.bindGroup)
	wgpu.BufferRelease(demo.cellBuffer)
}
