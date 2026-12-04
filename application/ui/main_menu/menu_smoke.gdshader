shader_type canvas_item; // Declares the native UI shader stage.
render_mode unshaded; // Keeps menu lighting independent from the gameplay world.

uniform float motion = 1.0; // Freezes the drifting mist when reduced motion is requested.

float hash(vec2 p) { // Defines a stable procedural noise seed.
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); // Returns a deterministic surface sample.
} // Closes the procedural hash helper.

float noise(vec2 p) { // Defines smooth low-frequency mist.
    vec2 i = floor(p); // Selects the surrounding noise cell.
    vec2 f = fract(p); // Resolves the local interpolation coordinate.
    f = f * f * (3.0 - 2.0 * f); // Smooths interpolation across cell boundaries.
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y); // Blends surrounding samples without texture resources.
} // Closes the smooth-noise helper.

void fragment() { // Shades the ambient menu background.
    vec2 p = UV * vec2(5.0, 3.0) + vec2(TIME * 0.035, -TIME * 0.015) * motion; // Drifts the mist slowly across the display.
    float mist = noise(p) * 0.6 + noise(p * 2.1 + TIME * 0.012 * motion) * 0.28; // Combines two bounded noise scales for readable movement.
    float lower = smoothstep(0.15, 0.95, UV.y); // Concentrates mist toward the lower screen.
    float vignette = 1.0 - smoothstep(0.2, 0.8, distance(UV, vec2(0.48, 0.6))); // Retains dark edges around the composition.
    COLOR = vec4(vec3(0.035, 0.045, 0.055) * mist * lower * vignette, 1.0); // Outputs restrained atmospheric color behind native controls.
} // Closes the native fragment stage.
