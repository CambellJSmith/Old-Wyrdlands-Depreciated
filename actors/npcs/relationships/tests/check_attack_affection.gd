extends SceneTree

class Actor extends Node3D:
    var record: Dictionary
    var species: String = "human"
    var space: Object
    var player_affection: AffectionState = AffectionState.new()
    var combat: NpcCombat = null

    func configure(id: String, kind: String, world: Object) -> void:
        record = {"npc_id": id, "npc_affection": {}}
        species = kind
        space = world
        player_affection = AffectionState.new(AffectionState.starting_score(species))

    func _ready() -> void:
        add_to_group("npc")

    func get_social_record() -> Dictionary: return record
    func get_relationship_species() -> String: return species
    func get_default_affection() -> float: return AffectionState.starting_score(species)
    func get_social_space() -> Object: return space
    func get_affection() -> float: return player_affection.score
    func set_affection(value: float) -> void: player_affection.set_score(value)
    func change_affection(amount: float) -> void: player_affection.change_score(amount)

class PlayerSource extends Node3D:
    func _ready() -> void:
        add_to_group("player")

func _initialize() -> void:
    run.call_deferred()

func actor(id: String, species: String, space: Object, position: Vector3) -> Actor:
    var npc := Actor.new()
    npc.configure(id,species,space)
    npc.position = position
    root.add_child(npc)
    return npc

func player_source(position: Vector3) -> PlayerSource:
    var player := PlayerSource.new()
    player.position = position
    root.add_child(player)
    return player

func real_player(position: Vector3) -> FirstPersonPlayer:
    var player := FirstPersonPlayer.new()
    var vitals := PlayerVitals.new()
    vitals.name = "PlayerVitals"
    player.add_child(vitals)
    var collider := CollisionShape3D.new()
    collider.name = "CollisionShape3D"
    player.add_child(collider)
    var head := Node3D.new()
    head.name = "Head"
    player.add_child(head)
    var camera := Camera3D.new()
    camera.name = "Camera3D"
    head.add_child(camera)
    player.position = position
    root.add_child(player)
    return player

func link(from: Actor, to: Actor, score: float) -> void:
    assert(NpcRelationships.meet(from,to))
    assert(NpcRelationships.set_score(from,to,score))

func run() -> void:
    var world := Node.new()
    root.add_child(world)

    # NPC victim + NPC attacker: threshold, radius, exact-edge, victim loss, and source/victim exclusions.
    var victim := actor("attack:victim","human",world,Vector3.ZERO)
    var attacker := actor("attack:attacker","orc",world,Vector3(10,0,0))
    var affection_99 := actor("attack:99","human",world,Vector3(20,0,0))
    var affection_100 := actor("attack:100","human",world,Vector3(30,0,0))
    var affection_above := actor("attack:above","human",world,Vector3(40,0,0))
    var edge := actor("attack:edge","human",world,Vector3(50,0,0))
    var outside := actor("attack:outside","human",world,Vector3(45,0,0))
    link(affection_99,victim,99.0)
    link(affection_100,victim,100.0)
    link(affection_above,victim,140.0)
    link(edge,victim,100.0)
    link(outside,victim,100.0)
    outside.position = Vector3(50.01,0,0)
    NearbyActorIndex.invalidate()
    NpcRelationships.damage_received(victim,attacker,25.0)
    assert(NpcRelationships.get_score(victim,attacker) == 75.0) # Original NPC victim keeps the existing damage-based loss exactly once.
    assert(NpcRelationships.get_score(affection_99,attacker) == null) # 99 does not react.
    assert(NpcRelationships.get_score(affection_100,attacker) == 75.0) # Exactly 100 reacts inside the radius.
    assert(NpcRelationships.get_score(affection_above,attacker) == 75.0) # Above 100 reacts.
    assert(NpcRelationships.get_score(edge,attacker) == 75.0) # Exactly 50 metres is included.
    assert(NpcRelationships.get_score(outside,attacker) == null) # Beyond 50 metres does not react.
    assert(NpcRelationships.get_score(attacker,attacker) == null) # The attacker is never treated as an unrelated witness.

    # Player attacker: both the NPC victim and a qualifying observer lose the same amount toward the player.
    var player_attack_victim := actor("player-source:victim","human",world,Vector3(200,0,0))
    var player_attack_witness := actor("player-source:witness","human",world,Vector3(220,0,0))
    var player_attacker := player_source(Vector3(205,0,0))
    player_attack_victim.set_affection(100.0)
    player_attack_witness.set_affection(100.0)
    link(player_attack_witness,player_attack_victim,100.0)
    NearbyActorIndex.invalidate()
    NpcRelationships.damage_received(player_attack_victim,player_attacker,20.0)
    assert(player_attack_victim.get_affection() == 80.0) # NPC victim + player attacker keeps existing direct affection behavior.
    assert(player_attack_witness.get_affection() == 80.0) # Propagated player-directed loss matches the victim's damage-based loss.

    # Real player victim: use FirstPersonPlayer's receiver so propagation receives actual applied damage, not requested damage.
    var player_victim := real_player(Vector3(400,0,0))
    var npc_witness := actor("player-victim:witness","human",world,Vector3(410,0,0))
    var distant_attacker := actor("player-victim:attacker","orc",world,Vector3(480,0,0))
    npc_witness.set_affection(100.0)
    player_victim.get_health_state().set_health(10.0)
    var hit := EquipmentHit.new()
    hit.source = distant_attacker
    hit.damage = 25.0
    NearbyActorIndex.invalidate()
    player_victim.receive_equipment_hit(hit)
    assert(player_victim.get_health_state().get_health() == 0.0)
    assert(NpcRelationships.get_score(npc_witness,distant_attacker) == 90.0) # Only the 10 damage actually applied propagates, even with the attacker beyond 50m.

    # Witness changes are one hop only: an NPC who likes the witness but is outside the original victim radius is untouched.
    var chain_victim := actor("chain:victim","human",world,Vector3(600,0,0))
    var chain_attacker := actor("chain:attacker","orc",world,Vector3(630,0,0))
    var first_witness := actor("chain:first","human",world,Vector3(640,0,0))
    var second_witness := actor("chain:second","human",world,Vector3(680,0,0))
    link(first_witness,chain_victim,100.0)
    link(second_witness,first_witness,100.0)
    link(second_witness,chain_attacker,100.0)
    NearbyActorIndex.invalidate()
    NpcRelationships.damage_received(chain_victim,chain_attacker,25.0)
    assert(NpcRelationships.get_score(first_witness,chain_attacker) == 75.0)
    assert(NpcRelationships.get_score(second_witness,chain_attacker) == 100.0) # No recursive propagation through the first witness.

    for node in [victim,attacker,affection_99,affection_100,affection_above,edge,outside,player_attack_victim,player_attack_witness,player_attacker,player_victim,npc_witness,distant_attacker,chain_victim,chain_attacker,first_witness,second_witness,world]:
        node.queue_free()
    await process_frame
    print("PASS attack affection witnesses: 100 threshold, inclusive 50m radius, NPC/player victims and attackers, applied damage, one-hop propagation")
    quit()
