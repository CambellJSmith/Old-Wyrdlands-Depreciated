extends Control # Draw cached observed terrain without querying the procedural world.
class_name ExplorationMapCanvas # Keep map rendering and pan interaction separate from gameplay tracking.

var tracker: ExplorationTracker # Resolve exploration through the owning interface.
var centre: Vector2 = Vector2.ZERO # Retain the absolute world point at the middle of the view.
var zoom: float = 1.5 # Convert world distances into screen pixels.
var _textures: Dictionary[Vector2i, ImageTexture] = {} # Cache only recently displayed observed tiles.
var _tile_revisions: Dictionary[Vector2i, int] = {} # Avoid copying pixel data when cached observations are unchanged.
var _revision: int = -1 # Invalidate draw commands when exploration changes.
var _dragging: bool = false # Track pointer panning independently from world input.

func _ready() -> void: # Configure the authored custom canvas for local GUI interaction.
    clip_contents = true # Clip markers, labels and terrain to the viewport.
    texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Preserve unknown pixels without filtering colours into unvisited cells.
    resized.connect(queue_redraw) # Redraw the map after layout changes.

func refresh() -> void: # Rebuild drawing only when displayed knowledge changes.
    if tracker == null: return # Wait until game composition supplies observations.
    if tracker.record.get_revision() != _revision: # Detect new visits and destination changes cheaply.
        _revision = tracker.record.get_revision() # Remember the displayed knowledge revision.
        queue_redraw() # Refresh cached draw commands without generating terrain.

func recenter() -> void: # Return the map view to the player's last exterior footprint.
    if tracker == null: return # Avoid recentering before composition.
    centre = tracker.player_point # Use real recorded exterior coordinates.
    queue_redraw() # Update the visible region.

func change_zoom(factor: float) -> void: # Apply bounded map scale changes.
    zoom = clampf(zoom * factor, 0.12, 8.0) # Bound visible tile work and preserve useful close inspection.
    queue_redraw() # Update cached drawing for the new scale.

func pan(direction: Vector2, delta: float) -> void: # Support controller and keyboard map navigation.
    if direction.is_zero_approx(): return # Avoid redrawing a stationary map.
    centre += direction * 500.0 * delta / zoom # Keep screen pan speed independent from world scale.
    queue_redraw() # Display the newly selected view.

func screen_point(world: Vector2) -> Vector2: # Convert absolute world coordinates into this canvas.
    return size * 0.5 + (world - centre) * zoom # Keep north aligned with decreasing world Z.

func _gui_input(event: InputEvent) -> void: # Handle pointer pan and zoom through the native Control path.
    if event is InputEventMouseButton: # Process map-local pointer actions.
        var button: InputEventMouseButton = event as InputEventMouseButton # Resolve typed button state.
        if button.button_index == MOUSE_BUTTON_LEFT: _dragging = button.pressed # Keep drag ownership until release.
        if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP: change_zoom(1.25) # Zoom toward a closer terrain view.
        if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN: change_zoom(0.8) # Zoom toward a wider terrain view.
        accept_event() # Keep pointer actions out of gameplay and other overlays.
    elif event is InputEventMouseMotion and _dragging: # Continue a map-owned pointer drag.
        centre -= (event as InputEventMouseMotion).relative / zoom # Move the world beneath the pointer.
        queue_redraw() # Refresh the selected view.
        accept_event() # Consume the map-owned motion.

func _draw() -> void: # Render only persistent observations and independently known icons.
    draw_rect(Rect2(Vector2.ZERO, size), Color(0.19, 0.17, 0.14)) # Leave unexplored geography visibly blank.
    if tracker == null: return # Avoid drawing unavailable state.
    var tile_size: float = ExplorationRecord.CELL_SIZE * ExplorationRecord.TILE_CELLS # Resolve one texture's world extent.
    var minimum: Vector2i = Vector2i(((centre - size * 0.5 / zoom) / tile_size).floor()) # Bound drawing to visible world tiles.
    var maximum: Vector2i = Vector2i(((centre + size * 0.5 / zoom) / tile_size).floor()) # Include the final partially visible tile.
    for y: int in range(minimum.y, maximum.y + 1): # Visit only tile rows intersecting the view.
        for x: int in range(minimum.x, maximum.x + 1): # Visit only tile columns intersecting the view.
            var tile: Vector2i = Vector2i(x, y) # Resolve stable texture identity.
            var texture: ImageTexture = _texture(tile) # Fetch existing observations without a world query.
            if texture != null: draw_texture_rect(texture, Rect2(screen_point(Vector2(tile) * tile_size), Vector2.ONE * tile_size * zoom), false) # Draw observed pixels while transparent unknown cells stay blank.
    for marker: Dictionary in tracker.record.get_markers().values(): # Overlay supplied destinations independently from terrain visibility.
        var world: Vector3 = marker.position # Read codec-compatible destination coordinates.
        var point: Vector2 = screen_point(Vector2(world.x, world.z)) # Position the icon in absolute map space.
        if not Rect2(Vector2.ZERO, size).grow(24.0).has_point(point): continue # Cull offscreen labels and icons.
        var glyph: String = _glyph(marker.kind) # Select a readable icon for the location type.
        draw_circle(point, 11.0, Color(0.12, 0.13, 0.14)) # Separate the icon from observed ground and blank parchment.
        draw_string(ThemeDB.fallback_font, point + Vector2(-6, 6), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.98, 0.79, 0.40)) # Draw a destination icon without revealing its surroundings.
        draw_string(ThemeDB.fallback_font, point + Vector2(15, 5), marker.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.90, 0.77)) # Identify the supplied location clearly.
    if tracker.record.has_visited(tracker.player_point): # Avoid inventing an exterior arrow for legacy saves loaded inside an interior.
        var arrow: Vector2 = screen_point(tracker.player_point) # Place the player at the last legitimate exterior position.
        var facing: Vector2 = Vector2(-sin(tracker.heading), -cos(tracker.heading)) # Match the first-person forward direction.
        var side: Vector2 = facing.orthogonal() # Construct a consistent directional arrow.
        draw_colored_polygon(PackedVector2Array([arrow + facing * 12.0, arrow - facing * 7.0 + side * 7.0, arrow - facing * 7.0 - side * 7.0]), Color(0.92, 0.96, 1.0)) # Show player facing without expanding exploration.
    draw_string(ThemeDB.fallback_font, Vector2(size.x - 35.0, 28.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.95, 0.90, 0.77)) # Identify north consistently with world coordinates.
    var scale_metres: float = 100.0 / zoom # Derive the distance represented by the scale bar.
    draw_line(Vector2(24, size.y - 28), Vector2(124, size.y - 28), Color(0.95, 0.90, 0.77), 2.0) # Provide a readable world distance reference.
    draw_string(ThemeDB.fallback_font, Vector2(24, size.y - 40), "%d m" % roundi(scale_metres), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.95, 0.90, 0.77)) # Label the current scale accurately.

func _texture(tile: Vector2i) -> ImageTexture: # Build textures solely from stored visited pixels.
    var revision: int = tracker.record.get_tile_revision(tile) # Check observation availability without allocating pixel snapshots.
    if revision < 0: return null # Leave unexplored tiles completely blank.
    if _textures.has(tile) and _tile_revisions[tile] == revision: return _textures[tile] # Reuse unchanged tile textures without copying or comparing pixels.
    var pixels: Dictionary = tracker.record.get_tile(tile) # Copy observed pixels only when a texture must be built.
    if _textures.size() >= 128: # Bound render cache memory independently from exploration history.
        var oldest: Vector2i = _textures.keys()[0] # Choose an existing cached tile for eviction.
        _textures.erase(oldest) # Release the old texture reference.
        _tile_revisions.erase(oldest) # Release its cached observation revision.
    var image: Image = Image.create(ExplorationRecord.TILE_CELLS, ExplorationRecord.TILE_CELLS, false, Image.FORMAT_RGBA8) # Allocate one small transparent observation texture.
    image.fill(Color.TRANSPARENT) # Preserve every unvisited pixel as unknown geography.
    for pixel: int in pixels: image.set_pixel(posmod(pixel, ExplorationRecord.TILE_CELLS), floori(float(pixel) / ExplorationRecord.TILE_CELLS), Color.hex(int(pixels[pixel]))) # Colour only stored visited pixels.
    _textures[tile] = ImageTexture.create_from_image(image) # Retain the texture for deferred CanvasItem drawing.
    _tile_revisions[tile] = revision # Remember which observation revision this texture represents.
    return _textures[tile] # Supply a retained texture rather than a temporary drawing resource.

func _glyph(kind: String) -> String: # Map marker types to simple font-supported symbols.
    match kind: # Select a concise location icon.
        "city": return "♜" # Identify a city destination.
        "camp": return "△" # Identify a camp destination.
        "cave": return "▣" # Identify a cave entrance.
        "home", "town": return "⌂" # Identify a settlement or home.
        "wayshrine": return "◇" # Identify a wayshrine destination.
    return "!" # Identify externally supplied destinations without a specialized icon.
