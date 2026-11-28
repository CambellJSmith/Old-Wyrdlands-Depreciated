shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D grass_atlas : source_color, filter_linear_mipmap, repeat_disable; // Shared mipmapped silhouette, only read by the cutout variant.
uniform sampler2D terrain_map : filter_nearest, repeat_disable;
uniform vec2 region_cell_origin = vec2(0.0);
uniform int region_stride = 1;
uniform int clipmap_level = 0;
uniform vec2 level_band = vec2(-1.0, 18.0); // Root distances this level can draw; set per level by the streamer.
uniform vec2 near_blend_band = vec2(12.0, 18.0); // Near/middle blade exchange.
uniform vec2 far_blend_band = vec2(28.0, 38.0); // Middle/far blade exchange.
uniform vec2 fade_band = vec2(48.0, 60.0); // Far blades shrink away; terrain shading continues the meadow.
uniform vec2 terrain_map_world_origin = vec2(0.0);
uniform vec2 player_world_position = vec2(0.0);
uniform float patch_spacing = 2.0;
uniform float terrain_vertex_spacing = 8.0;
uniform float root_embed_depth = 0.035;
uniform vec3 dry_colour = vec3(0.40, 0.40, 0.16);
uniform vec3 lush_colour = vec3(0.23, 0.37, 0.11);
uniform vec3 tip_colour = vec3(0.52, 0.62, 0.26);
uniform float root_shade : hint_range(0.0, 1.0) = 0.5;
uniform float wind_strength : hint_range(0.0, 0.4) = 0.13;
uniform float wind_speed : hint_range(0.0, 4.0) = 0.95;
uniform float wind_scale : hint_range(0.001, 0.2) = 0.052;
uniform float gust_scale : hint_range(0.001, 0.05) = 0.009;
uniform vec2 wind_direction = vec2(0.94, 0.34);
uniform float interaction_strength : hint_range(0.0, 1.5) = 1.0;
uniform float interaction_radius : hint_range(0.1, 4.0) = 1.3;

// Everything is resolved per vertex; the fragment stage only writes the result.
// There is deliberately no discard in the blade variant, so the opaque pass keeps
// early depth rejection across the heavy grass overdraw.
varying vec3 grass_colour;

uint mix_bits(uint value) {
    value = (value ^ (value >> 16u)) * 2246822519u;
    value = (value ^ (value >> 13u)) * 3266489917u;
    return value ^ (value >> 16u);
}

uint cell_hash(vec2 coordinate, uint salt) { // Signed absolute grid identity, free of large-coordinate sine precision loss.
    uvec2 cell = uvec2(ivec2(coordinate));
    return mix_bits(cell.x * 1664525u ^ cell.y * 1013904223u ^ salt);
}

float byte_fraction(uint value, uint shift) { // Split one hash into four independent 8-bit values.
    return (float((value >> shift) & 255u) + 0.5) / 256.0;
}

mat2 rotation_2d(float angle) {
    float sine_value = sin(angle);
    float cosine_value = cos(angle);
    return mat2(vec2(cosine_value, -sine_value), vec2(sine_value, cosine_value));
}

// Returns (height, coverage) with the same triangle interpolation as the terrain mesh.
vec2 sample_rendered_terrain(vec2 world_position) {
    ivec2 map_size = textureSize(terrain_map, 0);
    vec2 lattice_position = (world_position - terrain_map_world_origin) / terrain_vertex_spacing;
    ivec2 cell = ivec2(floor(lattice_position));
    cell = clamp(cell, ivec2(0), map_size - ivec2(2));
    vec2 fraction = clamp(lattice_position - vec2(cell), vec2(0.0), vec2(1.0));
    bool upper_triangle = fraction.x + fraction.y <= 1.0;
    ivec2 diagonal_offset = upper_triangle ? ivec2(0) : ivec2(1);
    vec2 diagonal = texelFetch(terrain_map, cell + diagonal_offset, 0).rg;
    vec2 top_right = texelFetch(terrain_map, cell + ivec2(1, 0), 0).rg;
    vec2 bottom_left = texelFetch(terrain_map, cell + ivec2(0, 1), 0).rg;
    if (upper_triangle) {
        return diagonal + fraction.x * (top_right - diagonal) + fraction.y * (bottom_left - diagonal);
    }
    return diagonal + (1.0 - fraction.y) * (top_right - diagonal) + (1.0 - fraction.x) * (bottom_left - diagonal);
}

bool inside_map(vec2 world_position) { // Never extend clamped edge heights into an unprepared area after travel.
    vec2 map_point = (world_position - terrain_map_world_origin) / terrain_vertex_spacing;
    vec2 map_end = vec2(textureSize(terrain_map, 0) - ivec2(1));
    return all(greaterThanEqual(map_point, vec2(0.25))) && all(lessThanEqual(map_point, map_end - vec2(0.25)));
}

void vertex() {
    // MultiMesh buffers hold identity transforms plus a static cell offset from
    // the level's origin cell (the cell containing the player). Hashing absolute
    // cells keeps every root unchanged when the origin snaps or the world rebases.
    vec2 cell_offset_in_level = INSTANCE_CUSTOM.xy;
    vec2 world_cell = region_cell_origin + cell_offset_in_level;
    vec2 local_patch_root = (cell_offset_in_level + vec2(0.5)) * patch_spacing;
    vec2 cell_centre = (world_cell + vec2(0.5)) * patch_spacing;

    // Nested levels exchange individual blades across the blend bands, then
    // shrink away. Reject slots whose whole clump lies outside this level's band
    // using the unjittered centre before any hashing or fetches.
    float jitter_reach = patch_spacing * 0.47; // Diagonal reach of the ±0.325-cell jitter.
    float centre_distance = distance(cell_centre, player_world_position);
    bool in_band = centre_distance - jitter_reach < level_band.y && centre_distance + jitter_reach > level_band.x;

    // A clump is either rejected outright (every vertex collapses to one point)
    // or drawn, in which case each blade scales between 0 (folded onto its tuft
    // root, a zero-area triangle) and 1. Shared tuft base vertices only follow
    // clump-level and tuft-level visibility, so they never tear a visible blade.
    bool clump_visible = false;
    float blade_scale = 0.0;
    vec2 terrain = vec2(0.0);
    vec2 jitter = vec2(0.0);
    vec2 absolute_patch_root = cell_centre;
    vec2 blade_world_root = vec2(0.0);
    vec2 rotated_root = vec2(0.0);
    mat2 patch_rotation = mat2(1.0);
    uint shape_hash = 0u;
    bool base_vertex = UV.y <= 0.0;
    if (in_band) {
        uint placement = cell_hash(world_cell, 0u); // jitter x/y, rotation, LOD/density offset
        shape_hash = cell_hash(world_cell, 2654435761u); // height, colour, blade offsets
        jitter = (vec2(byte_fraction(placement, 0u), byte_fraction(placement, 8u)) - vec2(0.5)) * patch_spacing * 0.65;
        absolute_patch_root = cell_centre + jitter;
        float player_distance = distance(absolute_patch_root, player_world_position);
        float near_blend = smoothstep(near_blend_band.x, near_blend_band.y, player_distance);
        float far_blend = smoothstep(far_blend_band.x, far_blend_band.y, player_distance);
        vec2 detail_interval = clipmap_level == 0 ? vec2(0.0, 1.0 - near_blend)
            : (clipmap_level == 1 ? vec2(1.0 - near_blend, 1.0 - far_blend)
            : vec2(1.0 - far_blend, 1.0));
        float distance_weight = 1.0 - smoothstep(fade_band.x, fade_band.y, player_distance);
        clump_visible = detail_interval.y > detail_interval.x && distance_weight >= 0.001 && inside_map(absolute_patch_root);
        if (clump_visible) {
            // Each blade owns a stable rank; a level keeps the blades whose rank
            // lies in its detail interval and grows/shrinks them over a soft
            // window, so density cross-fades without dithering or discard.
            const float WINDOW = 0.2;
            float cell_offset = byte_fraction(placement, 24u);
            float rank = fract(COLOR.r + cell_offset);
            float upper = detail_interval.y * (1.0 + WINDOW);
            float lower = detail_interval.x * (1.0 + WINDOW) - WINDOW;
            blade_scale = base_vertex ? distance_weight
                : clamp((upper - rank) / WINDOW, 0.0, 1.0) * clamp((rank - lower) / WINDOW, 0.0, 1.0) * distance_weight;
            patch_rotation = rotation_2d(byte_fraction(placement, 16u) * TAU);
            rotated_root = patch_rotation * UV2;
            blade_world_root = absolute_patch_root + rotated_root;
            // One terrain lookup per vertex supplies both grounding height and the
            // road/shore/clearing mask at this tuft, so masks thin the meadow tuft
            // by tuft and blade by blade instead of removing whole clumps.
            bool root_valid = inside_map(blade_world_root);
            terrain = root_valid ? sample_rendered_terrain(blade_world_root) : vec2(0.0);
            float coverage = clamp(terrain.g, 0.0, 1.0);
            if (!root_valid || coverage < 0.02) {
                blade_scale = 0.0; // The whole tuft, base included, folds onto its root.
            } else if (!base_vertex && coverage < mix(0.02, 0.98, fract(COLOR.g + cell_offset * 1.618034))) {
                blade_scale = 0.0;
            }
        }
    }

    if (!clump_visible) {
        VERTEX = vec3(0.0); // Collapse rejected clumps before rasterization.
        grass_colour = vec3(0.0);
    } else {
        float coverage = clamp(terrain.g, 0.0, 1.0);
        float blade_random = fract(COLOR.b + byte_fraction(shape_hash, 16u));
        float meadow_growth = smoothstep(0.35, 0.75, sin(absolute_patch_root.x * 0.07) * sin(absolute_patch_root.y * 0.065)); // Must match DenseGroundCoverStreamer.tall_grass_growth for stealth.
        float height_scale = (1.0 + meadow_growth * 1.8) * mix(0.78, 1.18, byte_fraction(shape_hash, 0u)) * mix(0.85, 1.15, blade_random);
        height_scale *= mix(0.5, 1.0, smoothstep(0.1, 0.75, coverage)); // Shorter, trampled-looking grass along road and shore edges.

        vec3 shape = VERTEX - vec3(UV2.x, 0.0, UV2.y);
        shape.y *= height_scale;
        shape *= blade_scale; // Blades grow from their roots during LOD and distance transitions.
        vec2 rotated_shape = patch_rotation * shape.xz;
        float tip_weight = clamp(UV.y, 0.0, 1.0);
        float blade_height = shape.y / max(tip_weight, 0.05);

        // Rolling gusts travel across the field along the wind, with a per-blade flutter.
        vec2 wind_axis = normalize(wind_direction);
        vec2 cross_axis = vec2(-wind_axis.y, wind_axis.x);
        float along = dot(blade_world_root, wind_axis);
        float across = dot(blade_world_root, cross_axis);
        float gust = 0.5 + 0.5 * sin(along * wind_scale * 1.4 - TIME * wind_speed * 1.9 + sin(across * gust_scale * 5.0 + along * gust_scale - TIME * wind_speed * 0.31) * 1.8);
        gust *= gust;
        float flutter = sin(TIME * wind_speed * 3.4 + blade_random * TAU + along * 0.9);
        vec2 push = wind_axis * (wind_strength * (0.7 + gust * 2.2)) + cross_axis * (flutter * wind_strength * 0.35);

        // Grass parts around the player.
        vec2 away = blade_world_root - player_world_position;
        float away_length = max(length(away), 0.0001);
        float pressed = interaction_strength * (1.0 - smoothstep(interaction_radius * 0.3, interaction_radius, away_length));
        push += away * (pressed * 1.3 / away_length);

        float bend = min(dot(push, push), 1.6);
        vec2 bend_offset = push * (tip_weight * tip_weight * blade_height);
        float lowered = shape.y * (1.0 - 0.42 * bend * tip_weight); // Keep roughly constant blade length as it bends.

#ifdef TEXTURED_TUFTS
        // Wide cards: ground each base vertex at its own projected position.
        vec2 grounding_point = tip_weight <= 0.0 ? absolute_patch_root + rotated_root + rotated_shape : blade_world_root;
        float grounded_height = sample_rendered_terrain(grounding_point).r;
#else
        float grounded_height = terrain.r;
#endif
        VERTEX.xz = local_patch_root + jitter + rotated_root + rotated_shape + bend_offset;
        VERTEX.y = lowered + grounded_height - root_embed_depth;

        // Soft, sky-facing normals light blades like the meadow they belong to;
        // a small sideways tilt across each blade gives it a rounded crease.
        vec2 facing = patch_rotation * NORMAL.xz;
        vec2 side = vec2(facing.y, -facing.x) * (UV.x * 2.0 - 1.0);
        vec2 tilt = facing * 0.35 + side * 0.4 + push * 0.5;
        NORMAL = normalize(vec3(tilt.x, 1.0, tilt.y));

        // Colour: landscape palette, broad dry/lush patches, per-blade variation,
        // dark self-shadowed roots and sun-bleached tips, brightened by passing gusts.
        vec3 base = mix(dry_colour, lush_colour, clamp(coverage * 0.72 + byte_fraction(shape_hash, 8u) * 0.28, 0.0, 1.0));
        float patches = sin(absolute_patch_root.x * 0.041 + absolute_patch_root.y * 0.017) * sin(absolute_patch_root.y * 0.036 - absolute_patch_root.x * 0.013);
        base = mix(base, base * vec3(1.22, 1.1, 0.72), smoothstep(0.15, 0.85, patches) * 0.55);
        base *= mix(0.84, 1.14, blade_random) * mix(1.0, 0.86, smoothstep(-0.2, -0.9, patches));
        float tip_amount = smoothstep(0.45, 1.0, tip_weight) * mix(0.08, 0.5, fract(COLOR.a + byte_fraction(shape_hash, 24u)));
        vec3 colour = mix(base, tip_colour, tip_amount);
        colour *= mix(root_shade, 1.0, smoothstep(0.0, 0.8, tip_weight));
        colour *= 1.0 + gust * tip_weight * min(wind_strength * 2.4, 0.5);
        grass_colour = colour;
    }
}

void fragment() {
    vec3 tint = grass_colour;
#ifdef TEXTURED_TUFTS
    vec4 blade = texture(grass_atlas, UV); // Represent several grass blades with each small crossing plane.
    ALPHA = blade.a;
    ALPHA_SCISSOR_THRESHOLD = 0.42; // Cutout coverage only in the separate textured variant.
    tint *= blade.rgb;
#endif
    if (!FRONT_FACING) { NORMAL = -NORMAL; } // Both sides of the thin grass share the sky-facing normal.
    ALBEDO = tint;
    ROUGHNESS = 0.95;
    METALLIC = 0.0;
}
