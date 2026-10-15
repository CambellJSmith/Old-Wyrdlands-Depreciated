extends RefCounted
class_name SkillCatalogue

const ROOT: String = "awakening"
const NODES: Array[Dictionary] = [
    {"id":"awakening", "title":"Awakening", "parent":"", "cost":1, "cluster":"root", "position":Vector2.ZERO, "description":"The first light within you.\n+5 maximum Health, Stamina and Mana.", "bonuses":{"health":5.0,"stamina":5.0,"mana":5.0}},
    {"id":"heartfire", "title":"Heartfire", "parent":"awakening", "cost":1, "cluster":"health", "position":Vector2(-210,-100), "description":"A stronger heartbeat.\n+10 maximum Health.", "bonuses":{"health":10.0}},
    {"id":"mending", "title":"Mending Light", "parent":"heartfire", "cost":2, "cluster":"health", "position":Vector2(-360,-220), "description":"Warmth knits your wounds.\nHealth regenerates 25% faster.", "bonuses":{"health_recovery":0.25}},
    {"id":"iron_heart", "title":"Iron Heart", "parent":"heartfire", "cost":2, "cluster":"health", "position":Vector2(-360,30), "description":"Stand firm through punishment.\n+20 maximum Health.", "bonuses":{"health":20.0}},
    {"id":"phoenix", "title":"Phoenix Blood", "parent":"mending", "cost":3, "cluster":"health", "position":Vector2(-500,-330), "description":"Life burns bright within you.\n+25 maximum Health.\nHealth regenerates another 50% faster.", "bonuses":{"health":25.0,"health_recovery":0.5}},
    {"id":"titan", "title":"Titan Soul", "parent":"iron_heart", "cost":3, "cluster":"health", "position":Vector2(-500,130), "description":"An unyielding reservoir of life.\n+40 maximum Health.", "bonuses":{"health":40.0}},
    {"id":"wayfarer", "title":"Wayfarer", "parent":"awakening", "cost":1, "cluster":"stamina", "position":Vector2(210,-100), "description":"Begin the long road.\n+10 maximum Stamina and carrying capacity.", "bonuses":{"stamina":10.0}},
    {"id":"second_wind", "title":"Second Wind", "parent":"wayfarer", "cost":2, "cluster":"stamina", "position":Vector2(360,-220), "description":"Find your breath again.\nStamina recovers 25% faster.", "bonuses":{"stamina_recovery":0.25}},
    {"id":"deep_reserves", "title":"Deep Reserves", "parent":"wayfarer", "cost":2, "cluster":"stamina", "position":Vector2(360,30), "description":"Carry more and travel farther.\n+20 maximum Stamina and carrying capacity.", "bonuses":{"stamina":20.0}},
    {"id":"tireless", "title":"Tireless", "parent":"second_wind", "cost":3, "cluster":"stamina", "position":Vector2(500,-330), "description":"The road no longer exhausts you.\n+25 maximum Stamina.\nStamina recovers another 50% faster.", "bonuses":{"stamina":25.0,"stamina_recovery":0.5}},
    {"id":"endless_stride", "title":"Endless Stride", "parent":"deep_reserves", "cost":3, "cluster":"stamina", "position":Vector2(500,130), "description":"A mighty reserve for every journey.\n+40 maximum Stamina and carrying capacity.", "bonuses":{"stamina":40.0}},
    {"id":"starwell", "title":"Starwell", "parent":"awakening", "cost":1, "cluster":"mana", "position":Vector2(0,190), "description":"Draw from the quiet sky.\n+10 maximum Mana.", "bonuses":{"mana":10.0}},
    {"id":"meditation", "title":"Meditation", "parent":"starwell", "cost":2, "cluster":"mana", "position":Vector2(-140,320), "description":"Stillness restores your magic.\nMana regenerates 25% faster.", "bonuses":{"mana_recovery":0.25}},
    {"id":"deep_well", "title":"Deep Well", "parent":"starwell", "cost":2, "cluster":"mana", "position":Vector2(140,320), "description":"Let the stars fill your soul.\n+20 maximum Mana.", "bonuses":{"mana":20.0}},
    {"id":"astral_current", "title":"Astral Current", "parent":"meditation", "cost":3, "cluster":"mana", "position":Vector2(-235,470), "description":"Magic flows like a river of light.\n+25 maximum Mana.\nMana regenerates another 50% faster.", "bonuses":{"mana":25.0,"mana_recovery":0.5}},
    {"id":"archmage", "title":"Archmage", "parent":"deep_well", "cost":3, "cluster":"mana", "position":Vector2(235,470), "description":"A vast well of spellcasting power.\n+40 maximum Mana.", "bonuses":{"mana":40.0}}
]

static func definition(id: String) -> Dictionary:
    for node: Dictionary in NODES:
        if node.id == id: return node
    return {}

static func colour(cluster: String) -> Color:
    match cluster:
        "health": return Color("f29e95")
        "stamina": return Color("8ed9b6")
        "mana": return Color("91b9f3")
    return Color("ead39c")
