shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Shared by every tree form and LOD. Vertex colours carry bark and foliage
// tones with baked canopy shading; COLOR.a is 0 on foliage and 1 on wood.
uniform float wind_strength : hint_range(0.0, 1.0) = 0.25;
uniform float wind_speed : hint_range(0.0, 4.0) = 0.8;
uniform vec2 wind_direction = vec2(0.94, 0.34); // Matches the grass gusts.
uniform float colour_variation : hint_range(0.0, 0.3) = 0.1;

varying vec3 tint;

void vertex() {
    // Per-tree identity from the instance's own yaw and scale, which floating
    // origin rebases never change (unlike its translation).
    vec3 axis_x = MODEL_MATRIX[0].xyz;
    float scale = length(axis_x);
    float yaw = atan(axis_x.z, axis_x.x);
    float seed = fract(sin(yaw * 12.9898 + scale * 78.233) * 43758.5453);
    float foliage = 1.0 - COLOR.a;

    // Neighbouring trees of one form differ slightly in hue and brightness;
    // foliage varies more than bark.
    vec3 shift = mix(vec3(0.94, 0.97, 1.03), vec3(1.07, 1.03, 0.92), seed);
    tint = COLOR.rgb * mix(vec3(1.0), shift, colour_variation * 10.0 * mix(0.3, 1.0, foliage));

    // Whole-tree sway grows with height; foliage adds a faster flutter. Wind is
    // a world direction, converted into this instance's local frame.
    float height = max(VERTEX.y, 0.0);
    vec3 local_wind = (transpose(mat3(MODEL_MATRIX)) * vec3(wind_direction.x, 0.0, wind_direction.y)) / (scale * scale);
    float phase = TIME * wind_speed + seed * 6.2831;
    float sway = (0.55 + 0.45 * sin(phase) + 0.2 * sin(phase * 2.3 + 1.7)) * height * height * 0.0022 * wind_strength / max(scale, 0.01);
    float flutter = foliage * sin(TIME * wind_speed * 4.1 + dot(VERTEX, vec3(1.7, 2.3, 1.3)) + seed * 13.0) * 0.06 * wind_strength * min(height * 0.25, 1.0);
    VERTEX += local_wind * sway + vec3(flutter, flutter * 0.5, -flutter);
}

void fragment() {
    ALBEDO = tint;
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
}
