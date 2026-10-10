shader_type spatial; // Animate the existing camp flame geometry directly on the GPU.
render_mode unshaded, cull_disabled; // Keep emissive flames independent of surface lighting and visible from every side.

varying float flame_height; // Carry normalized original mesh height into the flame colour calculation.
varying float flame_phase; // Keep each flame's deterministic flicker offset stable during world rebasing.

void vertex() { // Bend and stretch the flame while anchoring its base to the logs.
    flame_height = clamp(VERTEX.y + 0.5, 0.0, 1.0); // Resolve height from the shared centered unit flame mesh.
    flame_phase = COLOR.r * 6.283185; // Read authored per-flame phase without allocating unique shader materials.
    float clock = TIME * 4.0 + flame_phase; // Drive animation from the renderer's shared clock.
    float flicker = sin(clock * 2.3) * 0.11 + sin(clock * 5.7 + 1.2) * 0.06; // Combine independent rhythms for irregular height flutter.
    float bend = flame_height * flame_height; // Keep lower vertices anchored while allowing the tip to sway.
    VERTEX.y = -0.5 + flame_height * (1.0 + flicker); // Stretch upward from the fixed base instead of bobbing the whole flame.
    VERTEX.x += bend * (sin(clock * 1.7) * 0.17 + sin(clock * 4.1) * 0.06); // Sway the upper flame sideways with layered motion.
    VERTEX.z += bend * (cos(clock * 1.3 + 0.7) * 0.13); // Add depth movement so the flame moves from every viewing direction.
    VERTEX.xz *= 1.0 + sin(clock * 3.1 + flame_height * 5.0) * 0.09; // Flutter the flame width while retaining its grounded shape.
} // Finish vertex movement without CPU updates or particle simulation.

void fragment() { // Flicker warm flame colour and brightness independently across its surface.
    float shimmer = sin(TIME * 17.0 + flame_phase + flame_height * 8.0) * 0.5 + 0.5; // Animate small brightness changes along the rising flame.
    vec3 core = vec3(1.0, 0.82, 0.26); // Define a hot golden base for the visible fire.
    vec3 tip = vec3(1.0, 0.16, 0.015); // Define a warmer orange-red flame tip.
    ALBEDO = mix(core, tip, flame_height); // Grade each flame from its base toward its animated tip.
    EMISSION = ALBEDO * (1.5 + shimmer * 1.1); // Flicker the visible emissive glow while keeping the flame readable.
} // Finish inexpensive opaque flame shading without transparent overdraw.
