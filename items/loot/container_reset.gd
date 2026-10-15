extends RefCounted
class_name ContainerReset

const UNOPENED_HOURS: float = 24.0
const VISIT_KEY: String = "container_last_visit_hours"

static func refresh(record: Dictionary, seed_value: int, now: float, opened: bool = false) -> bool:
    if not is_finite(now) or now < 0.0: return false
    var previous: Variant = record.get(VISIT_KEY)
    if not (previous is int or previous is float) or not is_finite(float(previous)) or float(previous) < 0.0 or float(previous) > now:
        record[VISIT_KEY] = now # Older containers receive a full day before their first reset.
        return false
    if opened:
        visit(record, now)
        return false
    if now - float(previous) + 1e-9 < UNOPENED_HOURS: return false # Allow floating-point roundoff at the exact boundary.
    var storage: LootStorage = record.inventory
    var initial: LootStorage = LootSession.create_inventory(seed_value)
    storage.stacks = initial.stacks
    storage.revision += 1 # Preserve the shared storage object while invalidating cached rows.
    record[VISIT_KEY] = now
    return true

static func visit(record: Dictionary, now: float) -> void:
    if is_finite(now) and now >= 0.0: record[VISIT_KEY] = now
