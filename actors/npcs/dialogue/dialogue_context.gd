extends RefCounted # Isolate world facts from authored phrases and interface state.
class_name DialogueContext # Build a factual snapshot only when a conversation starts.

const HUMAN_BASE_DIALOGUE_CLASSES: Array[String] = ["human", "orc", "ghost", "wizard", "knight", "king", "shadow_person"] # Treat every currently dialogue-capable humanoid class as human for the shared dialogue layer.

static func build(npc: Villager, terrain: InfiniteTerrain, cycle: DayNightCycle) -> Dictionary: # Resolve shared context for every dialogue-capable NPC in populated spaces.
    var dialogue_class: String = dialogue_class_for_model(npc.model_index) # Preserve visible authored class separately from relationship grouping and base dialogue species.
    var context: Dictionary = {"species": base_dialogue_species_for_class(dialogue_class), "relationship_species": npc.get_relationship_species(), "dialogue_class": dialogue_class, "dialogue_species": dialogue_class, "role": npc.role, "occupation": npc.role.trim_prefix("radiant_").replace("_", " "), "affection": npc.get_affection(), "time_of_day": "day"} # Keep the shared layer human while retaining social identity and class flavour independently.
    var occupation: String = String(npc.home_definition.get("occupation", ""))
    if not occupation.is_empty(): context["occupation"] = occupation
    if cycle != null: # Use the actual world clock when present.
        var hour: float = cycle.get_time_of_day_hours() # Resolve the current world hour.
        context["clock_time"] = cycle.get_formatted_time() # Preserve the game's time display format.
        context["time_of_day"] = "night" if DayNightCycle.is_night_hour(hour) else "morning" if hour < 12.0 else "afternoon" if hour < 17.0 else "evening" # Choose a natural greeting from the world clock.
    var ancestor: Node = npc.get_parent() # Inspect composition for an active city interior.
    while ancestor != null: # Support actors nested in city containers.
        if ancestor is CitySpace: # Prefer the actual city containing the speaker.
            var city: CitySpace = ancestor as CitySpace # Access the authoritative city definition.
            if city.definition.get("position") is Vector2: # Keep an actual exterior destination when city-local facts include one.
                var destination: Vector2 = city.definition.position # Read the enclosing city's canonical world footprint.
                context["city_position"] = Vector3(destination.x, 0.0, destination.y) # Allow current-city directions to supply an icon without terrain.
            context["city_name"] = CityGeometry.city_name(city.definition.seed) # Match existing generated city naming.
            context["in_city"] = true # Describe the city as the current location.
            return context # Avoid applying exterior coordinates to city-local actors.
        ancestor = ancestor.get_parent() # Continue through composed actor parents.
    if npc.get_dialogue_terrain() != terrain or terrain == null: # Avoid exterior geography for caves and unrelated spaces.
        return context # Retain valid social facts without fabricated geography.
    var point: Vector2 = Vector2(npc.world_position.x, npc.world_position.z) # Use absolute coordinates so origin shifts cannot change facts.
    var city: Dictionary = SettlementSampler.for_terrain(terrain).known_nearby_city(point) # Read generated definitions without starting an expensive regional search.
    if not city.is_empty(): # Substitute geography only when a real city is known.
        var offset: Vector2 = (city.position as Vector2) - point # Resolve the city's relative position.
        context["city_position"] = Vector3(city.position.x, 0.0, city.position.y) # Retain the actual destination for player-requested map hints.
        context["city_name"] = CityGeometry.city_name(city.seed) # Reuse the exact city naming contract.
        context["city_direction"] = direction(offset) # Describe cardinal direction from the speaker.
        context["city_distance"] = "%.1f km" % (offset.length() / 1000.0) if offset.length() >= 1000.0 else "%d metres" % roundi(offset.length()) # Format truthful approximate travel distance.
    return context # Keep the snapshot bounded to one conversation.

static func dialogue_class_for_model(model_index: int) -> String: # Resolve authored class identity without changing relationship species contracts.
    if model_index < 0 or model_index >= Villager.SPECIES.size() or model_index >= Villager.MODEL_PATHS.size(): # Reject invalid model identifiers safely.
        return "human" # Preserve a harmless shared-dialogue fallback for malformed callers.
    var species: String = str(Villager.SPECIES[model_index]) # Start from the established visible species classification.
    if species == "human" and str(Villager.MODEL_PATHS[model_index]).get_file().get_basename() == "king": # Distinguish the royal human model for authored conversation only.
        return "king" # Route royal chatter without altering affection, hostility or relationship grouping.
    return species # Preserve ordinary human, orc, ghost, wizard, knight and shadow-person class identities.

static func dialogue_species_for_model(model_index: int) -> String: # Preserve the earlier API while class terminology replaces species terminology inside dialogue routing.
    return dialogue_class_for_model(model_index) # Keep older tests and callers source-compatible.

static func base_dialogue_species_for_model(model_index: int) -> String: # Resolve the identity seen by ordinary shared/peasant dialogue.
    return base_dialogue_species_for_class(dialogue_class_for_model(model_index)) # Derive the base from the same visible class mapping used for flavour.

static func base_dialogue_species_for_class(dialogue_class: String) -> String: # Normalize all currently conversational humanoid classes onto the human shared dialogue layer.
    return "human" if dialogue_class in HUMAN_BASE_DIALOGUE_CLASSES else dialogue_class # Keep unsupported future classes explicit instead of silently humanizing them.

static func direction(offset: Vector2) -> String: # Match world compass north to decreasing world Z.
    var directions: Array[String] = ["east", "southeast", "south", "southwest", "west", "northwest", "north", "northeast"] # Order direction labels around the horizontal plane.
    return directions[posmod(roundi(offset.angle() / (PI / 4.0)), directions.size())] # Select the nearest compass heading.
