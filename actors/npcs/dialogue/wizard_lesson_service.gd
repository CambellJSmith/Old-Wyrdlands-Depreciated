extends RefCounted # Own wizard teaching quotes and atomic paid spell learning outside the dialogue UI.
class_name WizardLessonService # Let peaceful wizard conversations sell permanent canonical spell knowledge.

const TOPIC_ID: String = "wizard_lesson" # Identify the wizard-only root conversation action without adding it to the shared casual graph.
const TOPIC_LABEL: String = "Could You Teach Me A Spell?" # Present a clear player-authored request only when a wizard can still teach something.
const CURRENCY_ID: StringName = &"coins" # Reuse the game's existing physical money stack.
const MINIMUM_PRICE: int = 20 # Keep even low-cost magic meaningfully more valuable than ordinary travelling goods.
const PRICE_MULTIPLIER: float = 2.0 # Scale lesson price with the spell's authored mana complexity.
const PRICE_STEP: int = 5 # Keep quoted prices readable and consistent with the existing small-coin economy.
const OPENINGS: Array[String] = [ # Vary teaching offers while preserving exact spell and price terms.
    "I can teach you {spell}. {description} My fee is {price} Coins.",
    "You have enough magical sense to learn {spell}. For {price} Coins, I will show you the method. {description}",
    "There is one spell I could teach you: {spell}. {description} The lesson costs {price} Coins.",
    "If you are willing to study rather than merely imitate, I can teach you {spell} for {price} Coins. {description}",
] # Finish the stable authored lesson introductions.
const SUCCESSES: Array[String] = [ # Confirm permanent learning without implying an inventory tome was created.
    "Good. Remember the structure, not merely the motion. You now know {spell}.",
    "There. Practise it carefully. You now know {spell}.",
    "That is the complete form. The rest is practice. You now know {spell}.",
    "Well learned. Keep your concentration steady and {spell} will answer you.",
] # Finish the stable completion lines.

static func can_offer(npc: Villager, caster: MagicCaster) -> bool: # Check availability without mutating the wizard's persistent quote.
    if not _is_wizard(npc) or caster == null: return false # Restrict this conversation action to real wizard-model speakers and a live player caster.
    var record: Dictionary = npc.get_social_record() # Reuse the NPC's existing persistent record across streaming and saves.
    if record.get("wizard_lesson_completed", false): return false # Allow at most one paid lesson from each individual wizard.
    return not _teachable_ids(npc, caster).is_empty() # Expose teaching only while this wizard personally knows a canonical spell the player does not.

static func prepare(npc: Villager, caster: MagicCaster) -> Dictionary: # Create or recover one stable per-wizard lesson quote.
    if not can_offer(npc, caster): return {} # Avoid quotes from completed, non-wizard or exhausted teachers.
    var record: Dictionary = npc.get_social_record() # Own the quote beside the wizard's other persistent social state.
    if record.has("wizard_lesson_offer"): # Preserve the same advertised spell across conversation retries.
        var existing: Dictionary = record.wizard_lesson_offer # Read the actual stored terms rather than rerolling presentation state.
        var existing_id: StringName = StringName(existing.get("spell_id", "")) # Resolve its canonical spell identity.
        if SpellCatalogue.get_spell(existing_id) != null and npc.magic != null and npc.magic.knows(existing_id) and not caster.knows(existing_id): return existing.duplicate(true) # Keep an unlearned valid lesson only while the teacher still knows it.
        record.erase("wizard_lesson_offer") # Replace an offer learned elsewhere or no longer supported by this teacher.
    var candidates: Array[StringName] = _teachable_ids(npc, caster) # Collect only real teacher-owned spells the player can actually gain.
    if candidates.is_empty(): return {} # Handle a final concurrent learning or actor-state change safely.
    var identity: String = str(record.get("npc_id", npc.name)) # Prefer the wizard's stable generated identity over instance lifetime.
    var rng: RandomNumberGenerator = RandomNumberGenerator.new() # Select varied teachers without depending on global random state.
    rng.seed = hash("wizard_lesson:%s" % identity) # Keep each wizard's initial specialty deterministic across reloads.
    var spell_id: StringName = candidates[rng.randi_range(0, candidates.size() - 1)] # Choose one genuinely teachable canonical spell.
    var spell: SpellDefinition = SpellCatalogue.get_spell(spell_id) # Resolve immutable authored spell rules for pricing.
    var quote: Dictionary = {"spell_id": spell_id, "price": price_for(spell), "variant": posmod(hash("wizard_lesson_text:%s" % identity), OPENINGS.size())} # Store only stable settlement terms and text variation.
    record["wizard_lesson_offer"] = quote.duplicate(true) # Persist the exact advertised lesson with this wizard.
    return quote # Return an isolated copy for rendering.

static func render(quote: Dictionary) -> Dictionary: # Expand one stored lesson into the existing consent menu contract.
    var spell: SpellDefinition = SpellCatalogue.get_spell(StringName(quote.get("spell_id", ""))) # Resolve only canonical spell metadata.
    if spell == null: return {} # Reject corrupted or obsolete stored lesson identities safely.
    var price: int = int(quote.get("price", 0)) # Preserve the exact stored price rather than recalculating presentation terms.
    var variant: int = posmod(int(quote.get("variant", 0)), OPENINGS.size()) # Keep the authored opening stable for this teacher.
    var terms: Dictionary = {"spell": spell.get_title(), "description": spell.get_description(), "price": price} # Supply only canonical spell and settlement facts.
    return {"opening": OPENINGS[variant].format(terms), "accept": "Learn %s For %d Coins" % [spell.get_title(), price], "decline": "Not Right Now", "success": SUCCESSES[posmod(variant, SUCCESSES.size())].format(terms), "spell_id": spell.get_id(), "price": price} # Reuse the native two-choice transaction UI.

static func accept(npc: Villager, caster: MagicCaster, inventory: PlayerInventory) -> Dictionary: # Charge exact coins and grant permanent spell knowledge once.
    if not _is_wizard(npc) or caster == null or inventory == null: return {"success": false, "message": "The Lesson Is Not Available Right Now."} # Reject missing participants before touching money or magic.
    var record: Dictionary = npc.get_social_record() # Resolve the authoritative per-wizard quote and completion state.
    if record.get("wizard_lesson_completed", false) or not record.has("wizard_lesson_offer"): return {"success": false, "message": "This Wizard Has No Further Lesson To Offer."} # Prevent duplicate purchases from stale controls.
    var quote: Dictionary = record.wizard_lesson_offer # Use stored terms rather than rendered UI values.
    var spell_id: StringName = StringName(quote.get("spell_id", "")) # Resolve the promised canonical ability.
    var spell: SpellDefinition = SpellCatalogue.get_spell(spell_id) # Revalidate catalogue support at settlement time.
    var price: int = int(quote.get("price", 0)) # Charge exactly the amount shown when the quote was prepared.
    if spell == null or price <= 0 or npc.magic == null or not npc.magic.knows(spell_id): # Require the teacher to still own the promised knowledge before charging.
        record.erase("wizard_lesson_offer") # Release invalid teaching terms rather than presenting them repeatedly.
        return {"success": false, "refresh": true, "message": "I Need To Offer You A Different Lesson."} # Let the controller replace invalid terms without touching player value.
    if caster.knows(spell_id): # Avoid charging for knowledge acquired from a tome or another wizard meanwhile.
        record.erase("wizard_lesson_offer") # Let this wizard immediately prepare a different unlearned spell.
        return {"success": false, "refresh": true, "message": "You Already Know %s. Let Me Think Of Another Lesson." % spell.get_title()} # Tell the controller to replace stale advertised terms without charging anything.
    var coins: InventoryStack = RadiantOfferService.find_item(inventory, CURRENCY_ID) # Read the player's actual physical currency stack.
    if coins == null or coins.get_quantity() < price: return {"success": false, "message": "You Need %d Coins For This Lesson." % price} # Keep the quote pending when payment is insufficient.
    var removed: int = inventory.remove_item(CURRENCY_ID, price) # Withdraw the full advertised fee before granting irreversible knowledge.
    if removed != price: # Roll back any unexpected partial inventory mutation.
        if removed > 0: inventory.try_add_item(CURRENCY_ID, coins.get_display_name(), coins.get_unit_weight(), removed, coins.get_category()) # Restore exactly what this attempt removed.
        return {"success": false, "message": "The Payment Could Not Be Completed."} # Leave spell ownership untouched after a failed charge.
    if not caster.learn(spell_id): # Grant through the same canonical persistent ability API used by tomes and authored NPC learning.
        inventory.try_add_item(CURRENCY_ID, coins.get_display_name(), coins.get_unit_weight(), price, coins.get_category()) # Refund the complete fee if learning unexpectedly fails.
        return {"success": false, "message": "The Lesson Could Not Be Completed."} # Preserve atomic player value on failure.
    var wizard_inventory: LootStorage = record.inventory # Give the teacher the paid coins through its existing persistent inventory when possible.
    wizard_inventory.try_add_item(CURRENCY_ID, coins.get_display_name(), coins.get_unit_weight(), price, coins.get_category()) # Keep the economy transfer visible in ordinary wizard loot without risking learned-state rollback.
    record["wizard_lesson_completed"] = true # Make this individual teacher's successful lesson one-time and persistent.
    record.erase("wizard_lesson_offer") # Release stale quote terms after successful settlement.
    npc.change_affection(3.0) # Reward a completed peaceful teaching interaction through the existing social system.
    return {"success": true, "message": "You Learned %s." % spell.get_title(), "spell_id": spell_id, "price": price} # Report the exact irreversible outcome.

static func price_for(spell: SpellDefinition) -> int: # Derive a stable readable lesson fee from existing authored spell complexity.
    if spell == null: return 0 # Reject unsupported definitions before arithmetic.
    var raw: float = maxf(float(MINIMUM_PRICE), spell.get_cost() * PRICE_MULTIPLIER) # Make higher-cost magic generally more expensive to learn.
    return maxi(MINIMUM_PRICE, ceili(raw / float(PRICE_STEP)) * PRICE_STEP) # Round upward to a small-coin step so displayed prices remain clean.

static func _teachable_ids(npc: Villager, caster: MagicCaster) -> Array[StringName]: # Derive lessons from the teacher's actual persistent magic ownership.
    var result: Array[StringName] = [] # Return a caller-owned stable list without exposing the caster's internal dictionary.
    if not _is_wizard(npc) or npc.magic == null or caster == null: return result # Reject incomplete actor composition safely.
    for id: StringName in npc.magic.get_known(): # Preserve canonical ordering from the teacher's real known-spell API.
        if SpellCatalogue.get_spell(id) != null and not caster.knows(id): result.append(id) # Teach only supported teacher-owned magic the player lacks.
    return result # Keep selection bounded to real wizard knowledge.

static func _is_wizard(npc: Villager) -> bool: # Identify the visible teacher class without changing human relationship grouping.
    return is_instance_valid(npc) and DialogueContext.dialogue_class_for_model(npc.model_index) == "wizard" # Reuse dialogue's established model identity contract.
