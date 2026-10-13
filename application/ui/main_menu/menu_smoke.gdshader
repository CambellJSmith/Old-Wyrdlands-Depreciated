shader_type canvas_item;
render_mode unshaded;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
    vec2 p = UV * vec2(5.0, 3.0) + vec2(TIME * 0.035, -TIME * 0.015);
    float mist = noise(p) * 0.6 + noise(p * 2.1 + TIME * 0.012) * 0.28;
    float lower = smoothstep(0.15, 0.95, UV.y);
    float vignette = 1.0 - smoothstep(0.2, 0.8, distance(UV, vec2(0.48, 0.6)));
    COLOR = vec4(vec3(0.035, 0.045, 0.055) * mist * lower * vignette, 1.0);
}
