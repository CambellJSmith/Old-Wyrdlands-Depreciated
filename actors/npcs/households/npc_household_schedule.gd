extends RefCounted # Resolve household intentions directly from the saved world clock.
class_name NpcHouseholdSchedule # Keep daily routines deterministic and independent from frame counts.

static func activity(hour: float, seed_value: int, wizard: bool, duty: String = "", slot: int = 0, business: bool = false) -> String: # Choose a resident's current daily intention.
    if not duty.is_empty(): return RoyalHouseholdSchedule.activity(hour, duty, slot)
    if business and hour >= 8.0 and hour < 17.0: return "work"
    var offset: float = float(posmod(seed_value, 5)) * 0.1 # Stagger residents' sleep and breakfast times without another random stream.
    hour = fposmod(hour - offset, 24.0) # Resolve personal timing across midnight and explicit clock changes.
    if hour >= 22.0 or hour < 6.0: return "sleep" # Retire to the resident's own bed during the night.
    if hour < 8.0: return "eat" # Spend the morning breakfast period at home.
    if hour < 12.0: return "work" if wizard and hour >= 10.0 else "outside" # Let residents circulate outdoors while wizards return to study.
    if hour < 13.5: return "eat" # Return for a midday meal.
    if hour < 17.0: return "work" if wizard else "outside" # Preserve ordinary daytime street life and tower research.
    if hour < 19.0: return "cook" # Prepare supper before the evening meal.
    if hour < 20.0: return "eat" # Gather at the household's dining furniture.
    var choices: Array[String] = ["sit", "work", "tidy", "relax"] # Give evening home time varied domestic activities.
    return choices[posmod(floori(hour * 3.0) + seed_value, choices.size())] # Alternate small activities on the world clock rather than every frame.
