shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

uniform vec4 water_colour : source_color = vec4(0.10, 0.34, 0.31, 0.82);
varying vec3 world_position;

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float x = world_position.x * 0.8 + TIME * 0.65;
    float z = world_position.z * 0.65 - TIME * 0.45;
    float ripple = sin(x) * sin(z);
    ALBEDO = water_colour.rgb * (0.94 + 0.06 * ripple);
    EMISSION = vec3(0.018, 0.045, 0.04) * (1.0 + 0.12 * ripple);
    NORMAL = normalize((VIEW_MATRIX * vec4(0.045 * cos(x), 1.0, 0.045 * cos(z), 0.0)).xyz);
    ROUGHNESS = 0.28;
    SPECULAR = 0.55;
    ALPHA = water_colour.a;
}
