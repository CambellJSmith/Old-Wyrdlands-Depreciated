extends RefCounted # Build a small reusable grass silhouette without requiring external artwork.
class_name GrassTuftAtlas # Keep texture preparation outside runtime streaming and shader animation.

static func create_texture() -> ImageTexture: # Generate one deterministic blade-clump atlas at initialization.
    var image: Image = Image.create_empty(128, 128, false, Image.FORMAT_RGBA8) # Store a compact shared cutout with colour variation.
    for y: int in range(image.get_height()): # Rasterize each root-to-tip texture row.
        var v: float = float(y) / float(image.get_height() - 1) # Resolve normalized blade height.
        for blade: int in range(12): # Layer independent narrow blade silhouettes into one tuft.
            var height: float = lerpf(0.48, 0.98, float((blade * 7) % 13) / 12.0) # Vary tip heights deterministically.
            if v > height: # Leave pixels above this blade transparent.
                continue # Avoid unnecessary raster work outside the silhouette.
            var fraction: float = v / height # Resolve this blade's normalized height.
            var root: float = 0.16 + float(blade) / 11.0 * 0.68 # Spread stems across the shared card base.
            var bend: float = sin(float(blade) * 2.4) * 0.13 * fraction * fraction # Curve each tip independently.
            var centre: float = root + bend # Locate this row's blade centre.
            var width: float = lerpf(0.024, 0.001, fraction) # Taper the silhouette towards its tip.
            var first: int = maxi(0, floori((centre - width) * 127.0)) # Restrict rasterization to this blade's row span.
            var last: int = mini(127, ceili((centre + width) * 127.0)) # Clamp the opposite silhouette edge.
            for x: int in range(first, last + 1): # Write only occupied blade pixels.
                var coverage: float = clampf((width - absf(float(x) / 127.0 - centre)) * 127.0 + 0.5, 0.0, 1.0) # Antialias silhouette edges before mip generation.
                var previous: Color = image.get_pixel(x, y) # Retain the strongest overlapping blade coverage.
                var tone: float = 0.86 + float(blade % 4) * 0.04 # Add subtle blade-to-blade tint variation.
                if coverage > previous.a: # Keep overlapping stems opaque without accumulating transparency.
                    image.set_pixel(x, y, Color(tone, tone, tone, coverage)) # Supply a tintable silhouette with soft sampled edges.
    image.generate_mipmaps() # Filter distant card silhouettes without full-resolution texture sampling.
    return ImageTexture.create_from_image(image) # Upload one shared atlas for all tuft tiles.
