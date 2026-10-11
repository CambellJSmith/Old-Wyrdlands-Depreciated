extends RefCounted # Define persistent local wizards independently from random road traffic.
class_name SettlementWizardPopulation # Share deterministic wizard identities between village and city population builders.

const MODEL_INDEX: int = 7 # Select the existing wizard appearance, dialogue and spell lessons.
const TOWN_SEED_OFFSET: int = 16001 # Reserve a wizard identity outside existing resident and guard seed offsets.
const CITY_SEED_OFFSET: int = 900900 # Reserve a wizard identity outside existing city resident, king, shadow and guard offsets.

static func town_resident(points: Array[Vector2], town_seed: int) -> Dictionary: # Add a wizard to the settlement's already validated walking route.
    return {"route": points, "role": "resident", "seed": town_seed + TOWN_SEED_OFFSET, "model": MODEL_INDEX, "start": 0} # Reuse ordinary resident streaming and persistent actor records.

static func city_resident(city_seed: int) -> Dictionary: # Place a wizard on a short circuit of the central square.
    var points: Array[Vector2] = [Vector2(-6.0, 0.0), Vector2(6.0, 0.0), Vector2(6.0, 6.0), Vector2(-6.0, 6.0)] # Stay clear of the fountain, stalls, houses and castle.
    return {"route": points, "role": "city_wizard", "seed": city_seed + CITY_SEED_OFFSET, "model": MODEL_INDEX, "start": 0} # Reuse existing city actor movement, dialogue and save identity.
