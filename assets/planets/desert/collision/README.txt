POLYGON COLLISION V2
65 blocking sprites converted from rectangles to estimated ground-contact polygons using alpha masks. Other 94 entries remain nonblocking as in original; water blocking is not configured.
Coordinates are image pixels, top-left origin. For a sprite positioned at its anchor, subtract anchor from every polygon vertex. Create a StaticBody2D and one CollisionPolygon2D per polygon, with BUILD_SOLIDS. Use the same scale as the sprite.
These are automatically estimated footprints, not manually authored or gameplay-tested. Review preview and adjust as needed, particularly cliffs, buildings and trees. Original PNGs unchanged.
