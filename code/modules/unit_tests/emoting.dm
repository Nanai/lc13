/datum/unit_test/emoting
	var/emotes_used = 0

/datum/unit_test/emoting/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	RegisterSignal(human, COMSIG_MOB_EMOTE, PROC_REF(on_emote_used))

	human.say("*shrug")
	TEST_ASSERT_EQUAL(emotes_used, 1, "Human did not shrug")

	human.say("*beep")
	TEST_ASSERT_EQUAL(emotes_used, 1, "Human beeped, when that should be restricted to silicons")

	human.setOxyLoss(human.maxHealth + 5)

	TEST_ASSERT(human.stat != CONSCIOUS, "Human is somehow conscious after receiving suffocation damage")

	human.say("*shrug")
	TEST_ASSERT_EQUAL(emotes_used, 1, "Human shrugged while unconscious")

	human.say("*deathgasp")
	TEST_ASSERT_EQUAL(emotes_used, 2, "Human could not deathgasp while unconscious")

/datum/unit_test/emoting/proc/on_emote_used()
	emotes_used += 1

/datum/unit_test/paradox_sickness/Run()
	var/mob/living/carbon/human/human = allocate(/mob/living/carbon/human)
	human.updatehealth()
	var/original_max_health = human.maxHealth
	var/list/original_buffs = list()
	for(var/attribute_name in human.attributes)
		var/datum/attribute/attribute = human.attributes[attribute_name]
		original_buffs[attribute_name] = attribute.level_buff
	var/datum/status_effect/paradox_sickness/sickness = human.apply_status_effect(/datum/status_effect/paradox_sickness)
	TEST_ASSERT(sickness, "Paradox Sickness should apply")
	TEST_ASSERT_EQUAL(sickness.duration, world.time + 6 MINUTES, "Sickness should last six minutes")
	TEST_ASSERT_EQUAL(timeleft(sickness.ease_timer), 1 MINUTES, "Sickness should ease after one minute")
	TEST_ASSERT(sickness.linked_alert && sickness.linked_alert.icon_state == "watch_copper", "The watch alert should appear on the HUD")
	TEST_ASSERT(findtext(sickness.linked_alert.desc, "50") && findtext(sickness.linked_alert.desc, "five more minutes"), "The HUD alert should explain both stages")
	TEST_ASSERT(human.maxHealth < original_max_health, "Sickness should immediately reduce maximum health")
	for(var/attribute_name in human.attributes)
		var/datum/attribute/attribute = human.attributes[attribute_name]
		TEST_ASSERT_EQUAL(attribute.level_buff, original_buffs[attribute_name] - 50, "Initial sickness should reduce every attribute by 50")
	human.remove_status_effect(/datum/status_effect/paradox_sickness)
	TEST_ASSERT_EQUAL(human.maxHealth, original_max_health, "Early removal should immediately restore maximum health")
	for(var/attribute_name in human.attributes)
		var/datum/attribute/attribute = human.attributes[attribute_name]
		TEST_ASSERT_EQUAL(attribute.level_buff, original_buffs[attribute_name], "Early removal should restore every attribute")
	sickness = human.apply_status_effect(/datum/status_effect/paradox_sickness)
	sickness.ease_sickness()
	TEST_ASSERT(findtext(sickness.linked_alert.desc, "10") && findtext(sickness.linked_alert.desc, "five-minute"), "The eased HUD alert should describe the remaining penalty")
	for(var/attribute_name in human.attributes)
		var/datum/attribute/attribute = human.attributes[attribute_name]
		TEST_ASSERT_EQUAL(attribute.level_buff, original_buffs[attribute_name] - 10, "Eased sickness should reduce every attribute by 10")
	human.remove_status_effect(/datum/status_effect/paradox_sickness)
	for(var/attribute_name in human.attributes)
		var/datum/attribute/attribute = human.attributes[attribute_name]
		TEST_ASSERT_EQUAL(attribute.level_buff, original_buffs[attribute_name], "Removing eased sickness should restore every attribute")

/datum/unit_test/preservation_reconstruction/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent"
	watch.stored_agent_data = list("mind" = agent_mind)
	var/datum/attribute/fortitude/original_fortitude = original.attributes[FORTITUDE_ATTRIBUTE]
	original_fortitude.level = 83
	original_fortitude.level_limit = 150
	var/datum/ego_gifts/change/gift = new
	gift.fortitude_bonus = 7
	gift.locked = TRUE
	original.Apply_Gift(gift)
	gift.Refresh_Gift_Sprite(TRUE)
	watch.capture_agent(original)
	var/mob/living/carbon/human/restored = watch.reconstruct_agent(get_turf(original))
	TEST_ASSERT(restored, "A valid scan should reconstruct a body")
	var/datum/attribute/fortitude/restored_fortitude = restored.attributes[FORTITUDE_ATTRIBUTE]
	TEST_ASSERT_EQUAL(restored_fortitude.level, 83, "Reconstruction should preserve the base attribute")
	TEST_ASSERT_EQUAL(restored_fortitude.level_limit, 150, "Reconstruction should preserve the attribute limit")
	TEST_ASSERT_EQUAL(restored_fortitude.level_buff, 7, "The gift bonus should be applied exactly once")
	var/datum/ego_gifts/restored_gift = restored.ego_gift_list[gift.slot]
	TEST_ASSERT(istype(restored_gift, /datum/ego_gifts/change), "Reconstruction should preserve the gift")
	TEST_ASSERT(restored_gift.locked && !restored_gift.visible && restored_gift.owner == restored, "Reconstruction should preserve gift settings and ownership")
	qdel(restored)

/datum/unit_test/preservation_quirks/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent"
	agent_mind.transfer_to(original)
	var/datum/quirk/resistant/resistant = new(original, TRUE)
	var/datum/quirk/skilled/skilled = new(original, TRUE)
	var/datum/quirk/junkie/smoker/smoker = new(original, FALSE)
	smoker.reagent_instance = new /datum/reagent/drug/nicotine
	var/datum/quirk/phobia/phobia = new(original, FALSE)
	original.gain_trauma(new /datum/brain_trauma/mild/phobia("spiders"), TRAUMA_RESILIENCE_ABSOLUTE)
	var/datum/ego_gifts/blossoming/gift = new
	original.Apply_Gift(gift)
	var/expected_red_mod = original.physiology.red_mod
	watch.stored_agent_data = list("mind" = agent_mind)
	watch.capture_agent(original)
	qdel(resistant)
	qdel(skilled)
	qdel(smoker)
	qdel(phobia)

	var/mob/living/carbon/human/restored = watch.reconstruct_agent(get_turf(original))
	TEST_ASSERT(restored, "A backup with quirks should reconstruct")
	TEST_ASSERT(restored.has_quirk(/datum/quirk/resistant) && restored.has_quirk(/datum/quirk/skilled), "Reconstruction should retain quirk datums")
	TEST_ASSERT(abs(restored.physiology.red_mod - expected_red_mod) < 0.001, "Quirk resistance and gift effects should be restored in their original order")
	var/datum/attribute/fortitude/fortitude = restored.attributes[FORTITUDE_ATTRIBUTE]
	TEST_ASSERT_EQUAL(fortitude.level_buff, 5, "Prepared for Anything should restore its attribute bonus exactly once")
	var/datum/quirk/junkie/restored_smoker
	for(var/datum/quirk/junkie/possible_smoker as anything in restored.roundstart_quirks)
		restored_smoker = possible_smoker
	TEST_ASSERT(restored_smoker && istype(restored_smoker.reagent_instance, /datum/reagent/drug/nicotine), "Smoker should retain a working nicotine addiction")
	var/found_phobia = FALSE
	for(var/datum/brain_trauma/mild/phobia/restored_phobia in restored.get_traumas())
		if(restored_phobia.phobia_type == "spiders")
			found_phobia = TRUE
	TEST_ASSERT(found_phobia, "The original phobia should be restored")
	restored.cleanse_trait_datums()
	qdel(restored)

/datum/unit_test/preservation_class/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/turf/destination = get_turf(original)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent"
	agent_mind.transfer_to(original)
	agent_mind.agent_class = "Healing"
	GLOB.classed_up |= original
	apply_agent_class_modifiers(original, agent_mind.agent_class)
	var/datum/action/cooldown/agent_healing/healing = new
	var/expected_next_use_time = world.time + 30 SECONDS
	healing.next_use_time = expected_next_use_time
	healing.bind_to_key("CtrlH")
	healing.Grant(original)
	var/datum/action/cooldown/agent_soothing/soothing = new
	agent_mind.AddBoundAction(soothing)
	watch.stored_agent_data = list("mind" = agent_mind)
	watch.capture_agent(original)
	GLOB.classed_up -= original
	qdel(soothing)
	qdel(original)

	var/previous_trait = SSmaptype.chosen_trait
	SSmaptype.chosen_trait = FACILITY_TRAIT_MOBA_AGENTS
	var/mob/living/carbon/human/restored = watch.reconstruct_agent(destination)
	SSmaptype.chosen_trait = previous_trait
	TEST_ASSERT(restored, "A classed agent should reconstruct")
	var/datum/attribute/justice/justice = restored.attributes[JUSTICE_ATTRIBUTE]
	TEST_ASSERT_EQUAL(justice.stat_bonus, -10, "The class penalty should be restored exactly once")
	TEST_ASSERT(restored in GLOB.classed_up, "The restored agent must not be able to choose another class")
	TEST_ASSERT(!(locate(/obj/item/class_chooser) in restored.contents), "A selected class should not receive another chooser")
	var/healing_count = 0
	var/soothing_count = 0
	for(var/datum/action/cooldown/action as anything in restored.actions)
		if(action.type == /datum/action/cooldown/agent_healing)
			healing_count++
			TEST_ASSERT_EQUAL(action.next_use_time, expected_next_use_time, "The healing cooldown should not reset")
			TEST_ASSERT_EQUAL(action.full_key, "CtrlH", "The action keybind should be restored")
		if(action.type == /datum/action/cooldown/agent_soothing)
			soothing_count++
			TEST_ASSERT(action in agent_mind.bound_action_list, "A destroyed mind-bound action should remain mind-bound")
	TEST_ASSERT_EQUAL(healing_count, 1, "The healing action should be restored once")
	TEST_ASSERT_EQUAL(soothing_count, 1, "The soothing action should be restored once")
	GLOB.classed_up -= restored
	qdel(restored)

/datum/unit_test/preservation_captain_actions/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent Captain"
	agent_mind.transfer_to(original)
	var/datum/action/cooldown/warbanner/captain/banner = new
	agent_mind.AddBoundAction(banner)
	var/datum/action/cooldown/dash/dash = new
	var/expected_next_use_time = world.time + 20 SECONDS
	dash.next_use_time = expected_next_use_time
	dash.Grant(original)
	watch.stored_agent_data = list("mind" = agent_mind)
	watch.capture_agent(original)
	var/previous_trait = SSmaptype.chosen_trait
	SSmaptype.chosen_trait = FACILITY_TRAIT_DARK_SOULS
	var/mob/living/carbon/human/restored = watch.reconstruct_agent(get_turf(original))
	SSmaptype.chosen_trait = previous_trait
	TEST_ASSERT(restored, "An Agent Captain should reconstruct")
	var/banner_count = 0
	var/dash_count = 0
	for(var/datum/action/cooldown/action as anything in restored.actions)
		if(action.type == /datum/action/cooldown/warbanner/captain)
			banner_count++
			TEST_ASSERT(action == banner, "An existing mind-bound action should be transferred rather than duplicated")
		if(action.type == /datum/action/cooldown/dash)
			dash_count++
			TEST_ASSERT_EQUAL(action.next_use_time, expected_next_use_time, "The outfit dash should retain the original cooldown")
	TEST_ASSERT_EQUAL(banner_count, 1, "The captain ability should be present once")
	TEST_ASSERT_EQUAL(dash_count, 1, "The outfit must not duplicate the original dash")
	qdel(restored)

/datum/unit_test/preservation_intelligence_class/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent"
	agent_mind.transfer_to(original)
	agent_mind.agent_class = "Intelligence"
	apply_agent_class_modifiers(original, agent_mind.agent_class)
	watch.stored_agent_data = list("mind" = agent_mind)
	watch.capture_agent(original)
	var/mob/living/carbon/human/restored = watch.reconstruct_agent(get_turf(original))
	TEST_ASSERT(restored, "An Intelligence agent should reconstruct")
	var/datum/attribute/justice/justice = restored.attributes[JUSTICE_ATTRIBUTE]
	var/datum/atom_hud/medsensor = GLOB.huds[DATA_HUD_MEDICAL_ADVANCED]
	TEST_ASSERT_EQUAL(justice.stat_bonus, -20, "The Intelligence penalty should be restored")
	TEST_ASSERT(medsensor.hudusers[restored], "The Intelligence health HUD should be restored")
	GLOB.classed_up -= restored
	qdel(restored)

/datum/unit_test/preservation_wing_gifts/Run()
	for(var/left_hidden in list(FALSE, TRUE))
		for(var/right_hidden in list(FALSE, TRUE))
			var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
			var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
			var/datum/mind/agent_mind = allocate(/datum/mind)
			agent_mind.assigned_role = "Agent"
			var/datum/ego_gifts/paradise/paradise = new
			original.Apply_Gift(paradise)
			if(left_hidden)
				paradise.Refresh_Gift_Sprite(TRUE)
			var/datum/ego_gifts/twilight/twilight = new
			original.Apply_Gift(twilight)
			if(right_hidden)
				twilight.Refresh_Gift_Sprite(TRUE)
			var/datum/ego_gifts/empty/empty = original.ego_gift_list[HAT]
			empty.locked = TRUE
			var/datum/ego_gifts/acupuncture/acupuncture = new
			acupuncture.is_equipped = FALSE
			original.Apply_Gift(acupuncture)
			var/datum/attribute/fortitude/original_fortitude = original.attributes[FORTITUDE_ATTRIBUTE]
			watch.stored_agent_data = list("mind" = agent_mind)
			watch.capture_agent(original)
			var/mob/living/carbon/human/restored = watch.reconstruct_agent(get_turf(original))
			TEST_ASSERT(restored, "An agent with paired wings should reconstruct")
			var/datum/ego_gifts/restored_paradise = restored.ego_gift_list[LEFTBACK]
			var/datum/ego_gifts/restored_twilight = restored.ego_gift_list[RIGHTBACK]
			var/datum/ego_gifts/acupuncture/restored_acupuncture = restored.ego_gift_list[BROOCH]
			var/datum/attribute/fortitude/restored_fortitude = restored.attributes[FORTITUDE_ATTRIBUTE]
			TEST_ASSERT_EQUAL(restored_paradise.visible, !left_hidden, "The left wing should retain its visibility")
			TEST_ASSERT_EQUAL(restored_twilight.visible, !right_hidden, "The right wing should retain its visibility")
			TEST_ASSERT_EQUAL(restored_fortitude.level_buff, original_fortitude.level_buff, "Wing bonuses should apply exactly once")
			TEST_ASSERT(restored.ego_gift_list[HAT]:locked, "An empty slot should retain its lock")
			TEST_ASSERT(!restored_acupuncture.is_equipped, "Gift-specific state should be restored before initialization")
			COMPILE_OVERLAYS(restored)
			var/left_count = 0
			var/right_count = 0
			for(var/image/overlay as anything in restored.overlays)
				if(overlay.icon_state == "paradiselost_x")
					left_count++
				if(overlay.icon_state == "twilight_x")
					right_count++
			TEST_ASSERT_EQUAL(left_count, !left_hidden, "The left paired overlay should match its visibility")
			TEST_ASSERT_EQUAL(right_count, !right_hidden, "The right paired overlay should match its visibility")
			if(!right_hidden)
				restored_twilight.Refresh_Gift_Sprite(TRUE)
				COMPILE_OVERLAYS(restored)
				for(var/image/overlay as anything in restored.overlays)
					TEST_ASSERT(overlay.icon_state != "twilight_x", "Hiding the visible wing must remove its paired overlay")
			qdel(restored)

/datum/unit_test/preservation_gifts_after_death/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	watch.stored_agent_data = list("ref" = REF(original))
	watch.capture_agent(original)
	watch.RegisterSignal(original, COMSIG_LIVING_DEATH, TYPE_PROC_REF(/obj/item/agent_preservation_tool, on_scanned_body_event))
	watch.RegisterSignal(original, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/obj/item/agent_preservation_tool, on_scanned_body_delete))
	original.death()
	var/datum/ego_gifts/change/gift = new
	gift.locked = TRUE
	original.Apply_Gift(gift)
	qdel(original)
	var/list/gifts = watch.stored_agent_data["gifts"]
	var/found_gift = FALSE
	for(var/list/gift_data as anything in gifts)
		if(gift_data["type"] == /datum/ego_gifts/change)
			found_gift = gift_data["locked"]
	TEST_ASSERT(found_gift, "The last intact gift state should be captured before the corpse is deleted")

/datum/unit_test/preservation_death_snapshot/Run()
	var/obj/item/agent_preservation_tool/watch = allocate(/obj/item/agent_preservation_tool)
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	watch.stored_agent_data = list("ref" = REF(original))
	watch.capture_agent(original)
	watch.RegisterSignal(original, COMSIG_LIVING_DEATH, TYPE_PROC_REF(/obj/item/agent_preservation_tool, on_scanned_body_event))
	watch.RegisterSignal(original, COMSIG_PARENT_QDELETING, TYPE_PROC_REF(/obj/item/agent_preservation_tool, on_scanned_body_delete))
	var/datum/attribute/fortitude/attribute = original.attributes[FORTITUDE_ATTRIBUTE]
	attribute.level = 93
	original.adjustBruteLoss(original.maxHealth * 3)
	if(original.stat != DEAD)
		original.death()
	var/list/stored_attributes = watch.stored_agent_data["attributes"]
	var/list/stored_fortitude = stored_attributes[FORTITUDE_ATTRIBUTE]
	TEST_ASSERT_EQUAL(stored_fortitude[1], 93, "The death snapshot should include progress made after scanning")
	TEST_ASSERT(!original.can_be_revived(), "The corpse should initially be too damaged to revive")
	TEST_ASSERT(original.revive(full_heal = TRUE), "Full healing should allow an otherwise recoverable corpse to be revived")

/datum/unit_test/torso_fabricator_body_effects/Run()
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent"
	agent_mind.transfer_to(original)
	agent_mind.agent_class = "Healing"
	GLOB.classed_up |= original
	apply_agent_class_modifiers(original, "Healing")
	var/datum/action/cooldown/agent_healing/healing = new
	healing.next_use_time = world.time + 5 MINUTES
	healing.Grant(original)
	var/expected_cooldown = healing.next_use_time
	new /datum/quirk/resistant(original, TRUE)
	new /datum/quirk/skilled(original, TRUE)
	new /datum/quirk/phobia(original, FALSE)
	original.gain_trauma(new /datum/brain_trauma/mild/phobia("spiders"), TRAUMA_RESILIENCE_ABSOLUTE)
	var/datum/attribute/fortitude/fortitude = original.attributes[FORTITUDE_ATTRIBUTE]
	fortitude.level_limit = 150
	fortitude.level = 145
	var/obj/item/bodypart/head/head = original.get_bodypart(BODY_ZONE_HEAD)
	head.drop_limb()
	var/obj/machinery/body_fabricator/fabricator = allocate(/obj/machinery/body_fabricator)
	TEST_ASSERT(fabricator.SlottedHead(head), "The severed head should be accepted")
	GLOB.classed_up -= original
	qdel(original)
	fabricator.ConstructTorso(1)
	var/mob/living/carbon/human/restored = agent_mind.current
	TEST_ASSERT(ishuman(restored), "The brain should receive a new human body")
	TEST_ASSERT(restored.has_quirk(/datum/quirk/resistant) && restored.has_quirk(/datum/quirk/skilled), "The new body should retain its quirks")
	TEST_ASSERT(abs(restored.physiology.red_mod - 0.95) < 0.001, "Resistance should be restored once")
	var/datum/attribute/fortitude/restored_fortitude = restored.attributes[FORTITUDE_ATTRIBUTE]
	var/datum/attribute/justice/restored_justice = restored.attributes[JUSTICE_ATTRIBUTE]
	TEST_ASSERT_EQUAL(restored_fortitude.level, 145, "Base attributes above the default cap should survive")
	TEST_ASSERT_EQUAL(restored_fortitude.level_limit, 150, "The original attribute limit should survive")
	TEST_ASSERT_EQUAL(restored_fortitude.level_buff, 5, "Prepared for Anything should apply once")
	TEST_ASSERT_EQUAL(restored_justice.stat_bonus, -10, "The class modifier should apply once")
	TEST_ASSERT(restored in GLOB.classed_up, "The selected class should remain selected")
	var/healing_count = 0
	for(var/datum/action/cooldown/agent_healing/action as anything in restored.actions)
		healing_count++
		TEST_ASSERT_EQUAL(action.next_use_time, expected_cooldown, "Class action cooldown should survive")
	TEST_ASSERT_EQUAL(healing_count, 1, "The class action should be restored once")
	var/phobia_count = 0
	for(var/datum/brain_trauma/mild/phobia/phobia in restored.get_traumas())
		if(phobia.phobia_type == "spiders")
			phobia_count++
	TEST_ASSERT_EQUAL(phobia_count, 1, "The brain's existing phobia must not be duplicated")
	for(var/zone in list(BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG))
		TEST_ASSERT(!restored.get_bodypart(zone), "The fabricator should still produce a limbless torso")
	GLOB.classed_up -= restored
	qdel(restored)

/datum/unit_test/torso_fabricator_department/Run()
	var/mob/living/carbon/human/original = allocate(/mob/living/carbon/human)
	var/datum/mind/agent_mind = allocate(/datum/mind)
	agent_mind.assigned_role = "Agent"
	agent_mind.transfer_to(original)
	var/obj/item/organ/brain/brain = original.getorganslot(ORGAN_SLOT_BRAIN)
	brain.facility_department = "Welfare"
	apply_agent_department_trait(original, brain.facility_department)
	new /datum/quirk/resistant(original, TRUE)
	var/expected_red_mod = original.physiology.red_mod
	var/obj/machinery/body_fabricator/fabricator = allocate(/obj/machinery/body_fabricator)
	for(var/iteration in 1 to 2)
		brain.Remove(original)
		TEST_ASSERT(fabricator.SlottedBrain(brain), "The removed brain should be accepted")
		qdel(original)
		fabricator.ConstructTorso(1)
		original = agent_mind.current
		TEST_ASSERT(ishuman(original), "The brain should receive a new human body")
		TEST_ASSERT(original.has_quirk(/datum/quirk/resistant), "The quirk should survive repeated reconstructions")
		TEST_ASSERT(abs(original.physiology.red_mod - expected_red_mod) < 0.001, "Department and quirk resistance should apply once in the original order")
		brain = original.getorganslot(ORGAN_SLOT_BRAIN)
	qdel(original)

/datum/unit_test/comfort_sanity/Run()
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human)
	recipient.adjustSanityLoss(20)
	var/initial_loss = recipient.getSanityLoss()
	var/expected_healing = recipient.maxSanity * 0.05

	recipient.help_shake_act(recipient)
	TEST_ASSERT_EQUAL(recipient.getSanityLoss(), initial_loss, "Self-comfort should not restore sanity")
	first.zone_selected = BODY_ZONE_HEAD
	recipient.help_shake_act(first)
	TEST_ASSERT(abs(recipient.getSanityLoss() - (initial_loss - expected_healing)) < 0.001, "A headpat should restore five percent of maximum sanity")
	TEST_ASSERT_EQUAL(recipient.comfort_sanity_cooldown, world.time + 10 MINUTES, "Comfort should start a ten-minute cooldown")
	var/loss_after_pat = recipient.getSanityLoss()

	second.zone_selected = BODY_ZONE_CHEST
	recipient.help_shake_act(second)
	TEST_ASSERT_EQUAL(recipient.getSanityLoss(), loss_after_pat, "A hug from another person must share the recipient's cooldown")

	recipient.comfort_sanity_cooldown = world.time - 1
	recipient.sanity_lost = TRUE
	recipient.help_shake_act(second)
	recipient.sanity_lost = FALSE
	TEST_ASSERT_EQUAL(recipient.getSanityLoss(), loss_after_pat, "Comfort must not restore sanity during a panic")
	ADD_TRAIT(recipient, TRAIT_SANITY_HEALING_BLOCKED, "comfort_test")
	recipient.help_shake_act(second)
	REMOVE_TRAIT(recipient, TRAIT_SANITY_HEALING_BLOCKED, "comfort_test")
	TEST_ASSERT_EQUAL(recipient.getSanityLoss(), loss_after_pat, "Comfort must respect blocked sanity healing")
	recipient.help_shake_act(second)
	TEST_ASSERT(abs(recipient.getSanityLoss() - (loss_after_pat - expected_healing)) < 0.001, "A hug should restore sanity after the cooldown expires")

/datum/unit_test/hug_panic_rescue/Run()
	var/player_ckey = ckey("comfort_rescue_[GUID()]")
	var/other_ckey = ckey("comfort_rescue_other_[GUID()]")
	var/mob/living/carbon/human/recipient = allocate(/mob/living/carbon/human)
	var/mob/living/carbon/human/comforter = allocate(/mob/living/carbon/human)
	var/datum/mind/recipient_mind = allocate(/datum/mind, player_ckey)
	recipient_mind.transfer_to(recipient)
	recipient.adjustSanityLoss(recipient.maxSanity)
	TEST_ASSERT(recipient.sanity_lost, "The recipient should be panicking")

	recipient.comfort_sanity_cooldown = world.time + 10 MINUTES
	comforter.zone_selected = BODY_ZONE_HEAD
	recipient.help_shake_act(comforter)
	var/headpat_left_panic = recipient.sanity_lost
	comforter.zone_selected = BODY_ZONE_CHEST
	ADD_TRAIT(recipient, TRAIT_SANITY_HEALING_BLOCKED, "comfort_test")
	recipient.help_shake_act(comforter)
	REMOVE_TRAIT(recipient, TRAIT_SANITY_HEALING_BLOCKED, "comfort_test")
	var/blocked_left_panic = recipient.sanity_lost && !(player_ckey in GLOB.comfort_panic_rescued)
	recipient.help_shake_act(comforter)
	var/first_rescued = !recipient.sanity_lost && recipient.getSanityLoss() == 0 && !recipient.ai_controller && !recipient.has_status_effect(/datum/status_effect/panicked_type)
	var/first_used = (player_ckey in GLOB.comfort_panic_rescued)

	recipient.adjustSanityLoss(recipient.maxSanity)
	recipient.help_shake_act(comforter)
	var/repeat_left_panic = recipient.sanity_lost
	var/mob/living/carbon/human/replacement = allocate(/mob/living/carbon/human)
	recipient_mind.transfer_to(replacement)
	replacement.adjustSanityLoss(replacement.maxSanity)
	replacement.help_shake_act(comforter)
	var/replacement_left_panic = replacement.sanity_lost

	var/mob/living/carbon/human/other = allocate(/mob/living/carbon/human)
	var/datum/mind/other_mind = allocate(/datum/mind, other_ckey)
	other_mind.transfer_to(other)
	other.adjustSanityLoss(other.maxSanity)
	other.help_shake_act(comforter)
	var/other_rescued = !other.sanity_lost && other.getSanityLoss() == 0
	GLOB.comfort_panic_rescued -= player_ckey
	GLOB.comfort_panic_rescued -= other_ckey

	TEST_ASSERT(headpat_left_panic, "A headpat must not rescue a panicking employee")
	TEST_ASSERT(blocked_left_panic, "Blocked sanity healing must not consume the panic rescue")
	TEST_ASSERT(first_rescued && first_used, "A hug should fully recover panic and record the player's use despite the comfort cooldown")
	TEST_ASSERT(repeat_left_panic && replacement_left_panic, "The same player must not receive another panic rescue, even in a new body")
	TEST_ASSERT(other_rescued, "Each player should have their own panic rescue")

/datum/unit_test/abnormality_friendly_petting
	var/last_message
	var/last_simple_response

/datum/unit_test/abnormality_friendly_petting/Run()
	var/mob/living/carbon/human/petter = allocate(/mob/living/carbon/human)
	petter.a_intent = INTENT_HELP
	var/mob/living/simple_animal/hostile/abnormality/pygmalion/bride = allocate(/mob/living/simple_animal/hostile/abnormality/pygmalion)
	var/mob/living/simple_animal/hostile/abnormality/hatred_queen/queen = allocate(/mob/living/simple_animal/hostile/abnormality/hatred_queen)
	RegisterSignal(bride, COMSIG_MOB_SHOW_MESSAGE, PROC_REF(capture_help))
	RegisterSignal(queen, COMSIG_MOB_SHOW_MESSAGE, PROC_REF(capture_help))

	bride.attack_hand(petter)
	TEST_ASSERT(findtext(last_message, "pets you") && last_simple_response == "pet", "Friendly Pygmalion should be petted")
	bride.faction = list("hostile")
	bride.attack_hand(petter)
	TEST_ASSERT(findtext(last_message, "pokes you") && last_simple_response == "poke", "Hostile Pygmalion should retain the poke response")
	bride.faction = list("neutral")
	bride.attack_hand(petter)
	TEST_ASSERT(findtext(last_message, "pets you") && last_simple_response == "pet", "Pygmalion should be petted again when friendly")

	queen.attack_hand(petter)
	TEST_ASSERT(findtext(last_message, "pets you") && last_simple_response == "pet", "Friendly Queen of Hatred should be petted")
	queen.friendly = FALSE
	queen.attack_hand(petter)
	TEST_ASSERT(findtext(last_message, "pokes you") && last_simple_response == "poke", "Hostile Queen of Hatred should retain the poke response")
	queen.friendly = TRUE
	queen.attack_hand(petter)
	TEST_ASSERT(findtext(last_message, "pets you") && last_simple_response == "pet", "Queen of Hatred should be petted again when friendly")

/datum/unit_test/abnormality_friendly_petting/proc/capture_help(mob/living/simple_animal/source, message)
	SIGNAL_HANDLER
	last_message = message
	last_simple_response = source.response_help_simple
