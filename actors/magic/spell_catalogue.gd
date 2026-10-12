extends RefCounted # Keep authored abilities separate from delivery and actor state.
class_name SpellCatalogue # Resolve canonical spells and learnable tome identities.

const ROWS: Dictionary[StringName, Array] = { # Author spell costs, preparation, recovery, impact, status and visual identity together.
    &"fire_bolt": ["Fire Bolt", 1, 12.0, 0.3, 0.8, 18.0, 0.0, "burn", 3.0, 4.0, 32.0, "Strike With Fire And Burn The Target Over Time.", Color(1.0, 0.28, 0.05)], # Define a basic travelling flame spell.
    &"frost_shard": ["Frost Shard", 1, 14.0, 0.35, 0.9, 14.0, 0.0, "frost", 0.5, 5.0, 28.0, "Deal Frost Damage And Slow The Target's Movement.", Color(0.35, 0.8, 1.0)], # Define a slowing ice projectile.
    &"arc_spark": ["Arc Spark", 1, 18.0, 0.25, 0.9, 22.0, 0.0, "drain_mana", 18.0, 0.0, 52.0, "Strike With Lightning And Deplete The Target's Mana.", Color(0.75, 0.6, 1.0)], # Define a fast anti-caster projectile.
    &"venom_dart": ["Venom Dart", 1, 16.0, 0.35, 1.1, 4.0, 0.0, "poison", 4.0, 8.0, 30.0, "Deliver A Lingering Poison That Can Be Cleansed.", Color(0.4, 0.9, 0.15)], # Define a sustained hostile poison.
    &"siphon_orb": ["Siphon Orb", 1, 22.0, 0.45, 1.2, 24.0, 0.0, "siphon", 0.5, 0.0, 24.0, "Drain Life And Heal The Caster From Actual Damage Dealt.", Color(0.8, 0.12, 0.35)], # Define life theft with shield-aware healing.
    &"mending_orb": ["Mending Orb", 1, 18.0, 0.4, 1.0, 0.0, 32.0, "", 0.0, 0.0, 24.0, "Send Healing To The Living Actor Struck By The Orb.", Color(0.3, 1.0, 0.65)], # Define restorative projectile delivery.
    &"hush_bolt": ["Hush Bolt", 1, 24.0, 0.45, 1.4, 0.0, 0.0, "silence", 1.0, 4.0, 35.0, "Interrupt Casting And Prevent Spells Until Silence Expires.", Color(0.55, 0.35, 0.85)], # Define an interrupting control projectile.
    &"sun_lance": ["Sun Lance", 1, 28.0, 0.6, 1.3, 38.0, 0.0, "", 0.0, 0.0, 42.0, "Deliver A Powerful Direct Strike Of Radiant Magic.", Color(1.0, 0.88, 0.35)], # Define a strong direct-impact spell.
    &"mend": ["Mend", 0, 18.0, 0.45, 1.0, 0.0, 35.0, "", 0.0, 0.0, 0.0, "Restore Your Own Health Without Reviving The Dead.", Color(0.3, 1.0, 0.65)], # Define a basic personal heal.
    &"regrowth": ["Regrowth", 0, 24.0, 0.5, 1.2, 0.0, 0.0, "regrowth", 6.0, 8.0, 0.0, "Restore Health Gradually While The Effect Lasts.", Color(0.45, 0.85, 0.3)], # Define timed personal regeneration.
    &"ward": ["Ward", 0, 25.0, 0.35, 1.0, 0.0, 0.0, "ward", 45.0, 12.0, 0.0, "Absorb Incoming Damage Until The Ward Breaks Or Expires.", Color(0.45, 0.65, 1.0)], # Define a consumable damage barrier.
    &"stone_skin": ["Stone Skin", 0, 20.0, 0.4, 1.0, 0.0, 0.0, "stone_skin", 0.35, 15.0, 0.0, "Reduce Incoming Damage While Your Skin Is Hardened.", Color(0.65, 0.62, 0.54)], # Define timed damage resistance.
    &"haste": ["Haste", 0, 18.0, 0.3, 1.0, 0.0, 0.0, "haste", 1.35, 15.0, 0.0, "Increase Ground And Swimming Movement Speed Temporarily.", Color(0.95, 0.8, 0.3)], # Define movement enhancement without changing travel coordinates.
    &"purify": ["Purify", 0, 16.0, 0.35, 1.0, 0.0, 0.0, "cleanse", 0.0, 0.0, 0.0, "Remove Harmful Magic; Silence Must Expire Before You Can Cast.", Color(0.9, 1.0, 0.95)], # Define cleansing within the same casting restrictions as other spells.
    &"second_wind": ["Second Wind", 0, 15.0, 0.35, 1.0, 0.0, 0.0, "stamina", 45.0, 0.0, 0.0, "Restore Your Stamina For Movement And Exertion.", Color(0.7, 0.95, 0.25)], # Define a personal resource restoration spell.
    &"focus": ["Focus", 0, 20.0, 0.5, 12.0, 0.0, 0.0, "focus", 5.0, 10.0, 0.0, "Recover Mana Faster While The Focus Effect Lasts.", Color(0.3, 0.55, 1.0)], # Define sustained concentration with its own longer recovery.
    &"entangling_seed": ["Entangling Seed", 1, 18.0, 0.35, 1.2, 3.0, 0.0, "root", 1.0, 3.0, 28.0, "Root The Target In Place; They Can Still Attack And Cast.", Color(0.3, 0.65, 0.15)], # Define temporary movement control without suspending actor simulation.
    &"withering_hex": ["Withering Hex", 1, 20.0, 0.4, 1.2, 0.0, 0.0, "weakness", 0.45, 9.0, 30.0, "Weaken The Target's Weapon And Spell Damage Temporarily.", Color(0.55, 0.35, 0.2)], # Define an offensive weakening curse.
    &"brittle_curse": ["Brittle Curse", 1, 22.0, 0.45, 1.3, 0.0, 0.0, "vulnerability", 0.4, 8.0, 30.0, "Make The Target Take More Damage Before Resistance And Wards.", Color(1.0, 0.45, 0.7)], # Define a setup curse that composes with protective effects.
    &"null_orb": ["Null Orb", 1, 24.0, 0.45, 1.4, 0.0, 0.0, "dispel", 1.0, 0.0, 32.0, "Strip Beneficial Magic Including Wards, Haste And Empowerment.", Color(0.6, 0.65, 0.75)], # Define hostile buff removal rather than health damage.
    &"mage_leech": ["Mage Leech", 1, 20.0, 0.4, 1.1, 8.0, 0.0, "steal_mana", 25.0, 0.0, 30.0, "Steal Available Mana From The Actor Struck To Refill Your Own Pool.", Color(0.2, 0.45, 0.9)], # Define conserved hostile resource transfer.
    &"renewal_orb": ["Renewal Orb", 1, 22.0, 0.4, 1.1, 0.0, 0.0, "regrowth", 5.0, 8.0, 26.0, "Give The Living Actor Struck Gradual Health Regeneration.", Color(0.35, 0.95, 0.45)], # Define sustained support through physical projectile delivery.
    &"aegis_orb": ["Aegis Orb", 1, 24.0, 0.4, 1.2, 0.0, 0.0, "ward", 40.0, 12.0, 28.0, "Place A Protective Damage Ward On The Living Actor Struck.", Color(0.3, 0.7, 1.0)], # Define projectile protection for another actor.
    &"cleansing_orb": ["Cleansing Orb", 1, 18.0, 0.35, 1.0, 0.0, 0.0, "cleanse", 1.0, 0.0, 30.0, "Remove Harmful Magic From The Actor Struck, Including Silence And Roots.", Color(0.85, 1.0, 0.9)], # Define ally cleansing that can reach a silenced recipient.
    &"chain_lightning": ["Chain Lightning", 1, 32.0, 0.55, 1.5, 20.0, 0.0, "chain", 4.0, 0.0, 46.0, "Lightning Jumps To Nearby Actors With Fading Damage; Cover Blocks Each Jump.", Color(0.7, 0.75, 1.0)], # Define bounded multi-target propagation with physical cover checks.
    &"starburst": ["Starburst", 1, 30.0, 0.6, 1.6, 22.0, 0.0, "blast", 4.0, 0.0, 30.0, "Explode On Contact, Damaging Nearby Actors With Distance Falloff And Cover.", Color(1.0, 0.65, 0.2)], # Define a cover-aware area projectile impact.
    &"thunderclap": ["Thunderclap", 0, 28.0, 0.45, 1.5, 20.0, 0.0, "nova", 5.0, 0.0, 0.0, "Release A Damaging Burst Around You; Walls Shield Nearby Actors.", Color(0.65, 0.75, 1.0)], # Define a caster-safe personal area attack.
    &"battle_trance": ["Battle Trance", 0, 24.0, 0.45, 1.3, 0.0, 0.0, "empower", 0.35, 12.0, 0.0, "Empower Your Weapon And Spell Damage Temporarily.", Color(1.0, 0.45, 0.15)], # Define a temporary shared offensive enhancement.
    &"blood_pact": ["Blood Pact", 0, 8.0, 0.5, 2.0, 0.0, 0.0, "blood_mana", 35.0, 20.0, 0.0, "Sacrifice Health To Restore Mana; Cannot Be Cast Without Enough Health.", Color(0.7, 0.1, 0.3)], # Define an explicit health-for-resource trade that cannot kill its caster.
    &"leeching_mark": ["Leeching Mark", 1, 26.0, 0.5, 1.4, 0.0, 0.0, "leech", 4.0, 8.0, 28.0, "Drain Health Over Time And Heal The Caster From Actual Damage Dealt.", Color(0.65, 0.1, 0.55)], # Define attributed periodic life theft with shield-aware recovery.
    &"raise_boulder": ["Raise Boulder", 1, 10.0, 0.3, 0.6, 0.0, 0.0, "raise_boulder", 1.5, 90.0, 0.0, "Hold Attack To Raise One Solid Boulder At Your Aimed Surface. Growth Uses 8 Mana Per Second And Keeps Its Base And Width Fixed. Release To Stop; Stone Remains For 90 Seconds. Growth Stops At Obstructions Or Its Height Limit.", Color(0.55, 0.48, 0.34)], # Define a learnable aimed stone construct with sustained player-controlled vertical growth.
} # Finish the shared authored spell collection.
static var _definitions: Dictionary[StringName, SpellDefinition] = {} # Lazily retain immutable definitions instead of rebuilding spell resources.

static func get_spell(id: StringName) -> SpellDefinition: # Resolve an authored ability without accepting unknown identifiers.
    if not ROWS.has(id): return null # Reject unsupported abilities before allocation.
    if not _definitions.has(id): _definitions[id] = SpellDefinition.new(id, ROWS[id]) # Construct each immutable rule row once.
    return _definitions[id] # Reuse the canonical shared spell definition.

static func get_ids() -> Array[StringName]: # Supply stable catalogue ordering without exposing the authored dictionary.
    var result: Array[StringName] = [] # Retain a caller-owned ordered identifier collection.
    result.assign(ROWS.keys()) # Copy only the lightweight spell identities.
    return result # Leave authored rows privately owned by the catalogue.

static func tome_id(spell: StringName) -> StringName: # Map learned abilities to physical inventory books.
    return StringName("spell_tome_" + String(spell)) if ROWS.has(spell) else &"" # Reject unknown spell book identities.

static func spell_from_tome(item: StringName) -> StringName: # Recognize functional spell books without treating ordinary books as magic.
    var id: StringName = StringName(String(item).trim_prefix("spell_tome_")) # Resolve the potential ability identity.
    return id if String(item).begins_with("spell_tome_") and ROWS.has(id) else &"" # Require both the tome prefix and a real spell.

static func description(item: StringName) -> String: # Describe functional tomes in inventory and loot interfaces.
    var spell: SpellDefinition = get_spell(spell_from_tome(item)) # Resolve only known magical book definitions.
    return "Learn %s. %s" % [spell.get_title(), spell.get_description()] if spell != null else "" # Leave ordinary item descriptions to their own catalogue.
