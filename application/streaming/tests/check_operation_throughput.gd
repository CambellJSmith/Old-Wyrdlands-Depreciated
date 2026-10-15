extends SceneTree

func _initialize(): run.call_deferred()

func admit(scheduler: GenerationScheduler, owner: Node, frames: Array) -> void:
    if await scheduler.operation_checkpoint(owner):
        frames.append(Engine.get_process_frames())
        scheduler.record_operation(Time.get_ticks_usec())

func run() -> void:
    var scheduler := GenerationScheduler.new()
    root.add_child(scheduler)
    var owners: Array[Node] = []
    for index in range(4):
        var owner := Node.new()
        root.add_child(owner)
        owners.append(owner)
    await process_frame
    scheduler._deadline = Time.get_ticks_usec() + GenerationScheduler.FRAME_BUDGET_US
    var frame: int = Engine.get_process_frames()
    var admitted: Array = []
    for owner: Node in owners: admit(scheduler, owner, admitted)
    assert(admitted.size() == GenerationScheduler.OPERATIONS_PER_FRAME, "Cheap independent operations left budget unused")
    assert(admitted[0] == frame && admitted[1] == frame && admitted[2] == frame)
    var repeated: Array = []
    admit(scheduler, owners[0], repeated)
    assert(repeated.is_empty(), "One owner combined expensive stages")
    while admitted.size() < 4 or repeated.is_empty(): await process_frame
    assert(admitted[3] > frame && repeated[0] > frame, "Operation cap failed to defer excess work")
    # Exhausting the CPU slice must defer work even when operation slots remain.
    await process_frame
    scheduler._deadline = Time.get_ticks_usec() - 1
    var blocked: Array = []
    admit(scheduler, owners[1], blocked)
    assert(blocked.is_empty(), "Admission exceeded the shared CPU budget")
    while blocked.is_empty(): await process_frame
    for owner: Node in owners: owner.free()
    scheduler.free()
    print("PASS independent-operation throughput, per-owner staging, frame cap and exhausted-budget deferral")
    quit()
