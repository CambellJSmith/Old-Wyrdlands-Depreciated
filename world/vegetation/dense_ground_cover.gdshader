shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D grass_atlas : source_color, filter_linear_mipmap, repeat_disable; // Share a mipmapped silhouette only in the cutout shader variant.
uniform sampler2D terrain_map : filter_nearest, repeat_disable;
uniform vec2 region_cell_origin = vec2(0.0);
uniform int region_grid_width = 14;
uniform int region_stride = 1;
uniform int clipmap_level = 0;
uniform vec2 terrain_map_world_origin = vec2(0.0);
uniform vec2 player_world_position = vec2(0.0);
uniform float patch_spacing = 2.0;
uniform float terrain_vertex_spacing = 8.0;
uniform float root_embed_depth = 0.035;
uniform vec3 dry_colour = vec3(0.36, 0.36, 0.12);
uniform vec3 lush_colour = vec3(0.18, 0.32, 0.08);
uniform float wind_strength : hint_range(0.0, 0.4) = 0.13;
uniform float wind_speed : hint_range(0.0, 4.0) = 0.95;
uniform float wind_scale : hint_range(0.001, 0.2) = 0.052;
uniform float gust_scale : hint_range(0.001, 0.05) = 0.009;

varying float patch_visible;
varying vec3 grass_colour;
varying vec2 detail_interval;

float hash_2d(vec2 coordinate) {
    uvec2 cell = uvec2(ivec2(coordinate)); // Preserve signed absolute grid identity through deterministic integer hashing.
    uint value = cell.x * 1664525u ^ cell.y * 1013904223u; // Mix the stable horizontal cell coordinates.
    value = (value ^ (value >> 16u)) * 2246822519u; // Spread nearby cells across the full integer range.
    value = value ^ (value >> 13u); // Remove visible lattice correlation.
    return float(value & 16777215u) / 16777216.0; // Return a reproducible variation value without large-coordinate sine precision loss.
}

mat2 rotation_2d(float angle) {
    float sine_value = sin(angle);
    float cosine_value = cos(angle);
    return mat2(vec2(cosine_value, -sine_value), vec2(sine_value, cosine_value));
}

vec2 sample_rendered_terrain(vec2 world_position) {
    ivec2 map_size = textureSize(terrain_map, 0);
    vec2 lattice_position = (world_position - terrain_map_world_origin) / terrain_vertex_spacing;
    ivec2 cell = ivec2(floor(lattice_position));
    cell = clamp(cell, ivec2(0), map_size - ivec2(2));
    vec2 fraction = clamp(lattice_position - vec2(cell), vec2(0.0), vec2(1.0));

    vec2 top_right = texelFetch(terrain_map, cell + ivec2(1, 0), 0).rg;
    vec2 bottom_left = texelFetch(terrain_map, cell + ivec2(0, 1), 0).rg;

    if (fraction.x + fraction.y <= 1.0) { // Fetch only the third corner belonging to the rendered triangle.
        vec2 top_left = texelFetch(terrain_map, cell, 0).rg; // Complete the upper triangle without reading the unused corner.
        return top_left
            + fraction.x * (top_right - top_left)
            + fraction.y * (bottom_left - top_left);
    }
    vec2 bottom_right = texelFetch(terrain_map, cell + ivec2(1, 1), 0).rg; // Complete the lower triangle with the original interpolation arithmetic.
    return bottom_right
        + (1.0 - fraction.y) * (top_right - bottom_right)
        + (1.0 - fraction.x) * (bottom_left - bottom_right);
}

void vertex() {
    // MultiMesh buffers contain only identity transforms. INSTANCE_ID addresses
    // a recycled grid; hashing absolute cells keeps overlapping roots unchanged.
    ivec2 slot = ivec2(INSTANCE_ID % region_grid_width, INSTANCE_ID / region_grid_width);
    vec2 world_cell = region_cell_origin + vec2(slot) * float(region_stride);
    vec2 local_patch_root = (vec2(slot) * float(region_stride) + vec2(0.5)) * patch_spacing;
    vec2 absolute_patch_root = (world_cell + vec2(0.5)) * patch_spacing;
    float density_random = hash_2d(world_cell + vec2(19.0, 47.0));
    vec2 jitter = (vec2(hash_2d(world_cell + vec2(5.0, 13.0)), hash_2d(world_cell + vec2(17.0, 3.0))) - vec2(0.5)) * patch_spacing * 0.65; // Break up the lattice while retaining absolute-world placement.
    absolute_patch_root += jitter; // Sample terrain and wind at the actual jittered clump root.

    float player_distance = distance(absolute_patch_root, player_world_position);
    // Complementary pixel coverage blends nested meshes without transparent draws
    // or abruptly removing entire clumps. Stay inside the retained grid extents.
    float near_blend = smoothstep(16.0, 24.0, player_distance);
    float far_blend = smoothstep(32.0, 44.0, player_distance);
    detail_interval = clipmap_level == 0 ? vec2(0.0, 1.0 - near_blend)
        : (clipmap_level == 1 ? vec2(1.0 - near_blend, 1.0 - far_blend)
        : vec2(1.0 - far_blend, 1.0));
    float distance_weight = 1.0 - smoothstep(55.0, 70.0, player_distance);
    // Never extend clamped edge heights into an unprepared area after travel.
    // Keep enough margin for every rotated blade and its grounding samples.
    vec2 map_point = (absolute_patch_root - terrain_map_world_origin) / terrain_vertex_spacing;
    vec2 map_end = vec2(textureSize(terrain_map, 0) - ivec2(1));
    bool map_valid = all(greaterThanEqual(map_point, vec2(0.25))) && all(lessThanEqual(map_point, map_end - vec2(0.25)));
    float effective_coverage = 0.0; // Leave rejected clipmap slots independent of terrain texture reads.
    patch_visible = 0.0; // Reject invalid maps and fully faded levels before sampling coverage.
    grass_colour = vec3(0.0); // Initialize the varying even for collapsed clumps.
    if (map_valid && detail_interval.y > detail_interval.x && distance_weight >= 0.001) { // Preserve the original visibility conditions before any terrain lookup.
        effective_coverage = clamp(sample_rendered_terrain(absolute_patch_root).g, 0.0, 1.0); // Read authoritative coverage only for potentially visible clumps.
        float density_threshold = mix(0.02, 0.98, density_random); // Retain the same deterministic density decision.
        patch_visible = step(density_threshold, effective_coverage); // Preserve every accepted clump.
    }

    if (patch_visible < 0.5) {
        VERTEX = vec3(0.0); // Collapse rejected clumps before rasterization.
    } else { // Calculate appearance only for accepted clumps.
        float rotation_random = hash_2d(world_cell + vec2(73.0, 11.0)); // Preserve the existing world-anchored rotation.
        float colour_random = hash_2d(world_cell + vec2(31.0, 89.0)); // Preserve the existing colour variation.
        float meadow_growth = smoothstep(0.35, 0.75, sin(absolute_patch_root.x * 0.07) * sin(absolute_patch_root.y * 0.065)); // Preserve tall-grass regions and stealth correspondence.
        float height_scale = (1.0 + meadow_growth * 1.8) * mix(0.78, 1.18, hash_2d(world_cell + vec2(43.0, 7.0))); // Preserve the original clump heights.
        grass_colour = mix(dry_colour, lush_colour, clamp(effective_coverage * 0.72 + colour_random * 0.28, 0.0, 1.0)); // Preserve the original grass palette.
        mat2 patch_rotation = rotation_2d(rotation_random * TAU);
        vec2 rotated_blade_root = patch_rotation * UV2;
        vec2 blade_world_root = absolute_patch_root + rotated_blade_root;
        vec2 rotated_vertex_offset = patch_rotation * VERTEX.xz;
        vec2 projected_vertex_world = absolute_patch_root + rotated_vertex_offset;
        float base_grounding_weight = 1.0 - smoothstep(0.0, 0.24, UV.y);
        float grounded_height; // Sample only the terrain position that affects this vertex.
        if (base_grounding_weight <= 0.0) { // Upper stems use their fixed blade root.
            grounded_height = sample_rendered_terrain(blade_world_root).r; // Preserve upright blades without sampling the unused projected point.
        } else if (base_grounding_weight >= 1.0) { // Root edges lie directly on their terrain triangle.
            grounded_height = sample_rendered_terrain(projected_vertex_world).r; // Preserve slope contact without sampling an unused blade center.
        } else { // Retain exact blended grounding for future meshes with intermediate root vertices.
            float root_height = sample_rendered_terrain(blade_world_root).r; // Sample the original blade-root endpoint.
            float projected_surface_height = sample_rendered_terrain(projected_vertex_world).r; // Sample the original projected endpoint.
            grounded_height = mix(root_height, projected_surface_height, base_grounding_weight); // Preserve the original interpolation rather than interpolating sample coordinates.
        }

        VERTEX.xz = local_patch_root + rotated_vertex_offset + jitter; // Keep visible geometry aligned with its jittered terrain samples.
        NORMAL.xz = patch_rotation * NORMAL.xz; // Rotate lighting normals with the actual clump orientation.
        VERTEX.y = VERTEX.y * height_scale * distance_weight + grounded_height - root_embed_depth;

        float tip_weight = clamp(UV.y, 0.0, 1.0);
        float sway_weight = tip_weight * tip_weight * distance_weight;
        float local_wave = sin(TIME * wind_speed + blade_world_root.x * wind_scale + blade_world_root.y * wind_scale * 0.73);
        float broad_gust = sin(TIME * wind_speed * 0.29 + blade_world_root.x * gust_scale - blade_world_root.y * gust_scale * 0.63);
        VERTEX.x += (local_wave * 0.68 + broad_gust * 0.32) * wind_strength * sway_weight;
        VERTEX.z += (cos(TIME * wind_speed * 0.81 + blade_world_root.y * wind_scale) * 0.54 + broad_gust * 0.24) * wind_strength * sway_weight;
    }
}

void fragment() {
    if (patch_visible < 0.5) {
        discard;
    }
    // A fixed screen-space pattern avoids time noise and retains the opaque path.
    float detail_sample = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
    if (detail_sample < detail_interval.x || detail_sample >= detail_interval.y) {
        discard;
    }
    vec3 tint = grass_colour * mix(0.62, 1.08, UV.y); // Darken rooted stems and softly brighten the upper grass.
#ifdef TEXTURED_TUFTS
    vec4 blade = texture(grass_atlas, UV); // Represent several grass blades with each small crossing plane.
    ALPHA = blade.a; // Supply cutout coverage only in the separate textured shader variant.
    ALPHA_SCISSOR_THRESHOLD = 0.42; // Reject empty card pixels without ordinary alpha blending.
    tint *= blade.rgb; // Retain subtle atlas variation between individual blades.
#endif
    if (!FRONT_FACING) { NORMAL = -NORMAL; } // Keep both sides of the thin grass lit consistently.
    ALBEDO = tint; // Use the same landscape palette for both comparison styles.
    ROUGHNESS = 0.98;
    METALLIC = 0.0;
    SPECULAR = 0.12;
}
