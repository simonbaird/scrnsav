//----------------------------------------
// Inspired by/stolen from:
// "3D Fire" by Xor
// https://fragcoord.xyz/s/3zoe0vgo
//----------------------------------------

struct Uniforms {
    time: f32,
    seed: f32,
    resolution: vec2<f32>,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

@vertex
fn vs_main(@builtin(vertex_index) vi: u32) -> @builtin(position) vec4<f32> {
    var verts = array<vec2<f32>, 3>(
        vec2<f32>(-1.0, -1.0),
        vec2<f32>( 3.0, -1.0),
        vec2<f32>(-1.0,  3.0),
    );
    return vec4<f32>(verts[vi], 0.0, 1.0);
}

@fragment
fn fs_main(@builtin(position) frag: vec4<f32>) -> @location(0) vec4<f32> {
    let pixel = vec2<f32>(frag.x, u.resolution.y - frag.y);
    let ray = normalize(vec3<f32>(2.0 * pixel, 0.0) - u.resolution.xyy);
    let t = u.time * 0.25 + u.seed;
    var depth = 0.0;
    var color = vec3<f32>(0.0);

    // Fewer, larger steps trade fine detail for cheaper fullscreen rendering.
    let steps = 32;
    let stride = 50.0 / f32(steps);
    for (var i = 0; i < steps; i += 1) {
        var p = depth * ray;
        p.z += 5.0 + cos(t);

        // Twist, rotate, and widen the flame toward the top.
        let angle = cos(p.y * 0.5 + vec4<f32>(0.0, 33.0, 11.0, 0.0));
        let rotation = mat2x2<f32>(angle.xy, angle.zw);
        let xz = (p.xz * rotation) / max(p.y * 0.1 + 1.0, 0.1);
        p = vec3<f32>(xz.x, p.y, xz.y);

        // Increasing-frequency turbulence waves.
        for (var frequency = 2.0; frequency < 8.0; frequency /= 0.6) {
            p += cos((p.yzx - vec3<f32>(t / 0.1, t, frequency)) * frequency) / frequency;
        }

        // Approximate distance to a hollow cone.
        let step_size = 0.01 + abs(length(p.xz) + p.y * 0.3 - 0.5) / 7.0;
        depth += step_size * stride;
        color += (sin(depth / 3.0 + vec3<f32>(7.0, 2.0, 3.0)) + vec3<f32>(1.1)) * stride / step_size;
    }

    return vec4<f32>(tanh(color / 1e3), 1.0);
}
