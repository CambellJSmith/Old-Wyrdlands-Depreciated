extends RefCounted
class_name CastleResidence
## Match the city's existing keep and royal NPC identities to one enterable home.

const NAME: String = "CityCastle"
const WIDTH: float = 24.0
const DEPTH: float = 18.0
const FLOOR_HEIGHT: float = 4.4

static func exterior(city: Node3D, seed_value: int) -> Node3D:
    var keep: Node3D = Node3D.new()
    keep.name = NAME
    keep.position = Vector3(0.0, 0.0, -90.0)
    keep.rotation.y = PI # The existing keep entrance faces the city square.
    keep.set_meta("house_parameters", {
        "seed": seed_value, "width": WIDTH, "depth": DEPTH, "floors": 2,
        "floor_height": FLOOR_HEIGHT, "layout": HouseRecipe.Layout.COTTAGE,
        "interior_kind": "castle"})
    city.add_child(keep)
    return keep

static func home(keep: Node3D, duty: String, slot: int = 0) -> Dictionary:
    var definition: Dictionary = NpcHouseholdIdentity.from_exterior(keep, slot)
    definition["duty"] = duty
    return definition
