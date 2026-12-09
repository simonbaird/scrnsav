//----------------------------------------
// Inspired by/stolen from:
// "The 10 Levels of Shader Math" by Xor
// https://fragcoord.xyz/t/tf1bv2g5
//----------------------------------------

// Revolving point light over a checkerboard floor in height fog.
struct Uniforms {
    time: f32,
    seed: f32,
    resolution: vec2<f32>,
};
@group(0) @binding(0) var<uniform> u: Uniforms;

const LIGHT_COL = vec3<f32>(1.0, 0.6, 0.3);
const DENSITY = 0.3;
const FALLOFF = 1.0;
const GLOW = 1.0;

@vertex
fn vs_main(@builtin(vertex_index) vi: u32) -> @builtin(position) vec4<f32> {
    var verts = array<vec2<f32>, 3>(
        vec2<f32>(-1.0, -1.0),
        vec2<f32>( 3.0, -1.0),
        vec2<f32>(-1.0,  3.0),
    );
    return vec4<f32>(verts[vi], 0.0, 1.0);
}

// Height fog integrated along a ray: returns the optical depth.
fn fog_depth(ro: vec3<f32>, rd: vec3<f32>, t: f32) -> f32 {
    var k = FALLOFF * rd.y;
    if (abs(k) < 1e-4) {
        return DENSITY * exp(-FALLOFF * ro.y) * t;
    }
    return DENSITY * exp(-FALLOFF * ro.y) * (1.0 - exp(-k * t)) / k;
}

// Point light scattering integrated along a ray.
fn light_scatter(ro: vec3<f32>, rd: vec3<f32>, light: vec3<f32>, t: f32) -> f32 {
    let to_light = light - ro;
    let b = dot(to_light, rd);
    let h = sqrt(max(dot(to_light, to_light) - b * b, 1e-6));
    return (atan((t - b) / h) + atan(b / h)) / h;
}

fn look_at(ro: vec3<f32>, ta: vec3<f32>) -> mat3x3<f32> {
    let f = normalize(ta - ro);
    let r = normalize(cross(vec3<f32>(0.0, 1.0, 0.0), f));
    let up = cross(f, r);
    return mat3x3<f32>(r, up, f);
}

@fragment
fn fs_main(@builtin(position) frag: vec4<f32>) -> @location(0) vec4<f32> {
    // WGSL pixel coordinates start at the top, unlike GLSL's gl_FragCoord.
    let pixel = vec2<f32>(frag.x, u.resolution.y - frag.y);
    let p = (2.0 * pixel - u.resolution) / u.resolution.y;
    let ro = vec3<f32>(0.0, 1.0, -5.0);
    let rd = look_at(ro, vec3<f32>(0.0, 0.6, 0.0)) * normalize(vec3<f32>(p, 1.5));

    let a = u.time * 0.5 + u.seed;
    let light = vec3<f32>(2.0 * cos(a), 0.6 + 0.3 * sin(a * 1.7), 2.0 * sin(a));

    var t = 100.0;
    if (rd.y < 0.0) {
        t = min(-ro.y / rd.y, 100.0);
    }
    let pos = ro + rd * t;

    let cell = floor(pos.xz);
    let checker = cell.x + cell.y;
    let albedo = 0.2 + 0.3 * (checker - 2.0 * floor(checker / 2.0));
    let to_light = light - pos;
    let d2 = max(dot(to_light, to_light), 1e-6);
    let diffuse = max(to_light.y, 0.0) / (d2 * sqrt(d2));
    var col = vec3<f32>(0.0);
    if (rd.y < 0.0) {
        col = albedo * (LIGHT_COL * 4.0 * diffuse + vec3<f32>(0.03));
    }

    let transmit = exp(-fog_depth(ro, rd, t));
    col = col * transmit + vec3<f32>(0.1, 0.12, 0.16) * (1.0 - transmit);

    let density = DENSITY * exp(-FALLOFF * light.y);
    col += LIGHT_COL * GLOW * density * 0.1 * light_scatter(ro, rd, light, t);
    return vec4<f32>(tanh(col), 1.0);
}
