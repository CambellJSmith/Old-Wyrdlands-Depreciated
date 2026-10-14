extends RefCounted
class_name RoyalHouseholdSchedule
## Royal court and guard watches use the same saved world clock as households.

static func activity(hour: float, duty: String, slot: int) -> String:
    if duty == "siege": return "outside"
    hour = fposmod(hour, 24.0)
    if duty == "king":
        if hour >= 22.0 or hour < 6.0: return "sleep"
        if hour < 8.0 or (hour >= 12.0 and hour < 14.0) or (hour >= 18.0 and hour < 20.0): return "eat"
        return "audience" if hour < 18.0 else "work"
    if duty == "royal_guard" and slot == 1: # Night watch rests while the day guard holds the hall.
        if hour >= 18.0 or hour < 6.0: return "watch"
        if hour < 8.0 or hour >= 16.0: return "eat"
        return "sleep"
    if hour >= 22.0 or hour < 6.0: return "sleep"
    if duty == "royal_guard" and hour >= 6.0 and hour < 18.0: return "watch"
    if hour < 8.0 or (hour >= 12.0 and hour < 14.0) or (hour >= 18.0 and hour < 20.0): return "eat"
    return "outside" if hour < 18.0 else "relax"
