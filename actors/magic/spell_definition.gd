extends RefCounted # Store immutable authored spell rules without exposing editor properties.
class_name SpellDefinition # Share the same spell contract between players and NPCs.

enum Delivery { SELF, PROJECTILE } # Distinguish personal application from a travelling collision effect.
var _id: StringName # Retain the stable spell identity used by learned abilities and saves.
var _data: Array # Keep the authored rule row private and detached from the catalogue.

func _init(id: StringName, data: Array) -> void: # Freeze one authored spell row for shared runtime use.
    _id = id # Retain the canonical ability identifier.
    _data = data.duplicate(true) # Prevent callers from changing catalogue rules through an input array.
    _data.make_read_only() # Keep shared spell rules immutable after construction.

func get_id() -> StringName: # Expose the stable learned-ability identity.
    return _id # Preserve private ownership of spell rules.
func get_title() -> String: # Expose the native UI spell label.
    return str(_data[0]) # Read the authored readable title.
func get_delivery() -> Delivery: # Expose the spell's application method.
    return int(_data[1]) as Delivery # Return the authored delivery enum.
func get_cost() -> float: # Expose the mana needed for a completed cast.
    return float(_data[2]) # Read the shared mana rule.
func get_cast_time() -> float: # Expose the interruptible preparation duration.
    return float(_data[3]) # Read the shared windup rule.
func get_cooldown() -> float: # Expose the recovery duration after delivery.
    return float(_data[4]) # Read the shared casting recovery rule.
func get_damage() -> float: # Expose immediate hostile impact strength.
    return float(_data[5]) # Read the authored direct damage.
func get_healing() -> float: # Expose immediate restorative impact strength.
    return float(_data[6]) # Read the authored direct healing.
func get_effect() -> StringName: # Expose the persistent or utility effect identity.
    return StringName(str(_data[7])) # Read the shared effect key.
func get_power() -> float: # Expose status potency or instant utility strength.
    return float(_data[8]) # Read the effect-specific authored magnitude.
func get_duration() -> float: # Expose the lifetime of a lasting effect.
    return float(_data[9]) # Read the authored effect duration.
func get_speed() -> float: # Expose travelling spell velocity.
    return float(_data[10]) # Read the authored projectile speed.
func get_description() -> String: # Expose concrete spell behaviour for selection and learning.
    return str(_data[11]) # Read the authored description.
func get_colour() -> Color: # Expose the spell's lightweight visual identity.
    return _data[12] as Color # Read the shared cast and impact colour.
func is_channelled() -> bool: # Distinguish held construct growth from ordinary completed spell delivery.
    return get_effect() == &"raise_boulder" # Keep the existing saved projectile and personal delivery slots compatible.
func is_hostile() -> bool: # Identify impacts that should trigger combat consequences.
    return get_damage() > 0.0 or get_effect() in [&"burn", &"poison", &"frost", &"silence", &"drain_mana", &"root", &"weakness", &"vulnerability", &"dispel", &"steal_mana", &"leech"] # Recognize damaging and disabling effects independently from healing.
