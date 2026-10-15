extends RefCounted # Keep grass comparison controls independent of the general developer console.
class_name GrassComparisonCommand # Expose reproducible live style switches and renderer timing diagnostics.

static func execute(game: Node, arguments: PackedStringArray) -> String: # Apply a comparison request to the composed grass renderer.
    var grass: DenseGroundCoverStreamer = game.get_node_or_null("DenseGroundCover") as DenseGroundCoverStreamer # Resolve the existing scene-authored grass system.
    if grass == null: # Handle compositions without outdoor vegetation.
        return "Grass Is Unavailable In This Scene." # Explain the missing system without modifying unrelated nodes.
    var action: String = arguments[1].to_lower() if arguments.size() > 1 else "status" # Default to a read-only live diagnostic.
    if arguments.size() > 2 or action not in ["blades", "tufts", "status"]: # Reject unsupported comparison requests.
        return "Usage: grass [blades|tufts|status]" # Show accepted developer syntax.
    if action != "status": # Switch styles only when explicitly requested.
        grass.set_grass_style(action) # Reuse identical placement, masks and detail thresholds for both alternatives.
    var viewport: Viewport = game.get_viewport() # Resolve the viewport that actually draws the game.
    RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true) # Enable renderer timing for subsequent live status queries.
    var statistics: Dictionary = grass.get_grass_statistics() # Read submitted geometry independently of elapsed frame time.
    var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid()) # Read measured whole-viewport GPU time when supported.
    var cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(viewport.get_viewport_rid()) # Read the renderer's whole-viewport CPU contribution.
    var timing: String = "GPU Timing Unavailable" if gpu <= 0.0 else "Viewport GPU %.3f ms" % gpu # Avoid interpreting missing or headless timings as fast grass.
    return "%s Grass | %d Clipmap Regions | %d Submitted Clumps | %d Triangles | %s | Viewport Render CPU %.3f ms. Wait For Warmup Before Comparing; These Are Whole-Scene Timings." % [str(statistics.style).capitalize(), statistics.regions, statistics.instances, statistics.triangles, timing, cpu] # Report actual geometry and clearly scoped measurements.
