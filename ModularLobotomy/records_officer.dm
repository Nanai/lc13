// Records Officer Agent Preservation Tool
// A handheld device that can store one agent's data and revive them once after death

/obj/item/agent_preservation_tool
	name = "agent preservation watch"
	desc = "A high-tech watch that can back up one agent and offer them revival after death. Each watch can revive the same person only once."
	icon = 'ModularLobotomy/_Lobotomyicons/teguitems.dmi'
	icon_state = "watch_copper"
	w_class = WEIGHT_CLASS_SMALL
	var/list/stored_agent_data = list()
	var/list/used_ckeys = list() // Track who has been revived
	var/scan_cooldown = 0
	var/scan_cooldown_time = 3 SECONDS
	var/is_loaded = FALSE

/obj/item/agent_preservation_tool/Destroy()
	clear_scan()
	return ..()

/obj/item/agent_preservation_tool/examine(mob/user)
	. = ..()
	if(is_loaded)
		. += span_notice("Device is loaded with agent data for: [stored_agent_data["real_name"]]")
		if(stored_agent_data["ckey"] in used_ckeys)
			. += span_warning("This agent has already been revived by this watch and cannot be revived by it again.")
	else
		. += span_notice("Device is empty. Use on a living agent to store their data.")

/obj/item/agent_preservation_tool/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	. = ..()
	if(!proximity_flag)
		return

	if(!ishuman(target))
		return

	// Check if user is Records Officer
	if(!ishuman(user))
		to_chat(user, span_warning("Only the Records Officer can use this device!"))
		return

	var/mob/living/carbon/human/user_human = user
	if(user_human.mind?.assigned_role != "Records Officer")
		to_chat(user, span_warning("Only the Records Officer can use this device!"))
		return

	var/mob/living/carbon/human/H = target

	if(!H.mind || !H.ckey || ckey(H.mind.key) != H.ckey || !H.dna)
		to_chat(user, span_warning("The agent must have an identifiable mind and biological data."))
		return
	if(!(H.mind.assigned_role in list("Agent", "Agent Intern", "Senior Agent", "Captain", "Agent Captain", "Department Captain", "Lieutenant", "Officer", "Clerk")))
		to_chat(user, span_warning("This device only works on L-Corp agents!"))
		return

	// Check if target is alive
	if(H.stat == DEAD)
		to_chat(user, span_warning("Cannot scan dead agents!"))
		return

	// Check cooldown
	if(world.time < scan_cooldown)
		to_chat(user, span_warning("Device is recharging... ([round((scan_cooldown - world.time)/10)] seconds remaining)"))
		return

	// Check if already loaded
	if(is_loaded)
		to_chat(user, span_warning("Device already contains agent data! Clear it first or use it to check status."))
		return

	// Scan the agent
	scan_agent(H, user)

/obj/item/agent_preservation_tool/proc/scan_agent(mob/living/carbon/human/H, mob/user)
	if(!H?.mind || !H.ckey || ckey(H.mind.key) != H.ckey || !H.dna || H.stat == DEAD || is_loaded)
		return FALSE

	to_chat(user, span_notice("Scanning [H.real_name]..."))
	playsound(src, 'sound/machines/beep.ogg', 50, TRUE)

	stored_agent_data = list("ref" = REF(H), "ckey" = H.ckey, "mind" = H.mind)
	capture_agent(H)
	RegisterSignal(H, COMSIG_LIVING_DEATH, PROC_REF(on_scanned_body_event))
	RegisterSignal(H, COMSIG_PARENT_QDELETING, PROC_REF(on_scanned_body_delete))
	RegisterSignal(H, COMSIG_LIVING_REVIVE, PROC_REF(on_scanned_body_revive))
	is_loaded = TRUE
	scan_cooldown = world.time + scan_cooldown_time

	to_chat(user, span_notice("Agent data stored successfully!"))
	to_chat(H, span_notice("Your biological data has been backed up to [user]'s preservation device."))

	// Visual effect
	H.visible_message(span_notice("[H] glows briefly as their data is scanned."))

	return TRUE

/obj/item/agent_preservation_tool/proc/on_scanned_body_event(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!stored_agent_data["death_snapshot"])
		capture_agent(source)
		if(source.stat == DEAD)
			stored_agent_data["death_snapshot"] = TRUE

/obj/item/agent_preservation_tool/proc/on_scanned_body_revive()
	SIGNAL_HANDLER
	stored_agent_data["death_snapshot"] = FALSE

/obj/item/agent_preservation_tool/proc/on_scanned_body_delete(mob/living/carbon/human/source)
	SIGNAL_HANDLER
	if(!stored_agent_data["death_snapshot"])
		capture_agent(source)
		return
	var/list/previous_gifts = stored_agent_data["gifts"]
	if(length(source.ego_gift_list) < length(previous_gifts))
		return
	for(var/slot in source.ego_gift_list)
		var/datum/ego_gifts/gift = source.ego_gift_list[slot]
		if(QDELETED(gift))
			return
	capture_gifts(source)

/obj/item/agent_preservation_tool/proc/capture_agent(mob/living/carbon/human/agent)
	if(!agent.dna)
		return
	stored_agent_data["real_name"] = agent.real_name
	stored_agent_data["gender"] = agent.gender
	stored_agent_data["underwear"] = agent.underwear
	stored_agent_data["underwear_color"] = agent.underwear_color
	var/datum/dna/old_dna = stored_agent_data["dna"]
	qdel(old_dna)
	var/datum/dna/snapshot_dna = new
	QDEL_NULL(snapshot_dna.species)
	agent.dna.copy_dna(snapshot_dna)
	stored_agent_data["dna"] = snapshot_dna
	var/list/attributes = list()
	for(var/attribute_name in agent.attributes)
		var/datum/attribute/attribute = agent.attributes[attribute_name]
		attributes[attribute_name] = list(attribute.level, attribute.level_limit, attribute.level_lower_limit)
	stored_agent_data["attributes"] = attributes
	capture_gifts(agent)
	capture_agent_body_effects(agent, stored_agent_data)

/proc/capture_agent_body_effects(mob/living/carbon/human/agent, list/snapshot)
	snapshot["class_selected"] = (agent in GLOB.classed_up) || !!agent.mind?.agent_class
	var/list/class_actions = list()
	var/static/list/class_action_types = list(
		/datum/action/cooldown/hunkerdown_agent, /datum/action/cooldown/parry,
		/datum/action/cooldown/agent_healing, /datum/action/cooldown/agent_soothing,
		/datum/action/cooldown/agent_smokedash, /datum/action/cooldown/autoloader,
		/datum/action/cooldown/dash, /datum/action/cooldown/dash/agent,
		/datum/action/cooldown/blitz, /datum/action/cooldown/assault_agent,
		/datum/action/cooldown/charge, /datum/action/cooldown/warbanner/captain,
		/datum/action/cooldown/warcry/captain,
	)
	for(var/datum/action/cooldown/action as anything in agent.actions)
		if(!(action.type in class_action_types))
			continue
		class_actions += list(list(
			"type" = action.type,
			"action" = action,
			"bound" = agent.mind && (action in agent.mind.bound_action_list),
			"cooldown_time" = action.cooldown_time,
			"next_use_time" = action.next_use_time,
			"key" = action.full_key,
		))
	snapshot["class_actions"] = class_actions
	var/list/quirks = list()
	for(var/datum/quirk/quirk as anything in agent.roundstart_quirks)
		var/list/quirk_data = list("type" = quirk.type)
		if(istype(quirk, /datum/quirk/junkie))
			var/datum/quirk/junkie/junkie = quirk
			quirk_data["reagent_type"] = junkie.reagent_type
			quirk_data["next_process"] = junkie.next_process
		if(istype(quirk, /datum/quirk/prosthetic_limb))
			var/datum/quirk/prosthetic_limb/prosthetic = quirk
			quirk_data["limb_slot"] = prosthetic.limb_slot
			quirk_data["slot_string"] = prosthetic.slot_string
			var/obj/item/bodypart/limb = agent.get_bodypart(prosthetic.limb_slot)
			if(limb?.status == BODYPART_ROBOTIC)
				quirk_data["limb_type"] = limb.type
		if(istype(quirk, /datum/quirk/bald))
			var/datum/quirk/bald/bald = quirk
			quirk_data["old_hair"] = bald.old_hair
		if(istype(quirk, /datum/quirk/family_heirloom))
			var/datum/quirk/family_heirloom/heirloom = quirk
			quirk_data["heirloom"] = heirloom.heirloom
			quirk_data["where"] = heirloom.where
		if(istype(quirk, /datum/quirk/social_anxiety))
			var/datum/quirk/social_anxiety/anxiety = quirk
			quirk_data["dumb_thing"] = anxiety.dumb_thing
		if(istype(quirk, /datum/quirk/tongue_tied))
			quirk_data["has_tied_tongue"] = istype(agent.getorgan(/obj/item/organ/tongue), /obj/item/organ/tongue/tied)
		if(istype(quirk, /datum/quirk/phobia))
			for(var/datum/brain_trauma/mild/phobia/phobia in agent.get_traumas())
				quirk_data["phobia_type"] = phobia.phobia_type
				break
			if(!agent.getorganslot(ORGAN_SLOT_BRAIN) && !quirk_data["phobia_type"])
				var/list/previous_quirks = snapshot["quirks"]
				for(var/list/previous_quirk as anything in previous_quirks)
					if(previous_quirk["type"] == quirk.type)
						quirk_data["phobia_type"] = previous_quirk["phobia_type"]
						break
		quirks += list(quirk_data)
	snapshot["quirks"] = quirks

/obj/item/agent_preservation_tool/proc/capture_gifts(mob/living/carbon/human/agent)
	var/list/gifts = list()
	for(var/slot in agent.ego_gift_list)
		var/datum/ego_gifts/gift = agent.ego_gift_list[slot]
		if(!gift)
			continue
		var/list/gift_data = list("type" = gift.type, "slot" = gift.slot, "locked" = gift.locked, "visible" = gift.visible, "reference" = gift.datum_reference)
		for(var/field in list("name", "desc", "icon", "icon_state", "layer", "fortitude_bonus", "prudence_bonus", "temperance_bonus", "justice_bonus", "instinct_mod", "insight_mod", "attachment_mod", "repression_mod"))
			gift_data[field] = gift.vars[field]
		if(istype(gift, /datum/ego_gifts/acupuncture))
			var/datum/ego_gifts/acupuncture/acupuncture = gift
			gift_data["is_equipped"] = acupuncture.is_equipped
		gifts += list(gift_data)
	stored_agent_data["gifts"] = gifts

/obj/item/agent_preservation_tool/proc/clear_scan()
	var/mob/living/carbon/human/original = locate(stored_agent_data["ref"])
	if(original)
		UnregisterSignal(original, list(COMSIG_LIVING_DEATH, COMSIG_LIVING_REVIVE, COMSIG_PARENT_QDELETING))
	var/datum/dna/snapshot_dna = stored_agent_data["dna"]
	qdel(snapshot_dna)
	stored_agent_data = list()
	is_loaded = FALSE

/obj/item/agent_preservation_tool/attack_self(mob/user)
	. = ..()

	// Check if user is Records Officer
	if(!ishuman(user))
		to_chat(user, span_warning("Only the Records Officer can use this device!"))
		return

	var/mob/living/carbon/human/user_human = user
	if(user_human.mind?.assigned_role != "Records Officer")
		to_chat(user, span_warning("Only the Records Officer can use this device!"))
		return

	if(!is_loaded)
		to_chat(user, span_warning("No agent data stored. Use on a living agent to scan them."))
		return

	// Check agent status
	var/agent_name = stored_agent_data["real_name"]
	var/agent_ckey = stored_agent_data["ckey"]
	var/mob/living/carbon/human/original = locate(stored_agent_data["ref"])

	var/dat = "<b>Agent Preservation Device</b><br>"
	dat += "<hr>"
	dat += "<b>Stored Agent:</b> [agent_name]<br>"
	dat += "<b>Status:</b> "

	if(original && !QDELETED(original) && original.stat != DEAD)
		dat += "<span style='color:green'>ALIVE</span><br>"
		dat += "<i>Agent is still alive. Revival not available.</i><br>"
	else
		dat += "<span style='color:red'>DECEASED</span><br>"
		if(agent_ckey in used_ckeys)
			dat += "<span style='color:orange'><b>This agent has already been revived by this watch.</b></span><br>"
			dat += "<i>This watch cannot revive the same person twice.</i><br>"
		else
			dat += "<a href='byond://?src=[REF(src)];revive=1'>INITIATE REVIVAL PROTOCOL</a><br>"
			dat += "<i>Paradox Sickness: -50 to all attributes for one minute, then -10 for five minutes.</i><br>"

	dat += "<hr>"
	dat += "<a href='byond://?src=[REF(src)];clear=1'>Clear Stored Data</a><br>"

	var/datum/browser/popup = new(user, "preservation_device", "Agent Preservation Device", 400, 300)
	popup.set_content(dat)
	popup.open()

/obj/item/agent_preservation_tool/Topic(href, href_list)
	if(..())
		return

	// Check if user is Records Officer
	if(!ishuman(usr))
		to_chat(usr, span_warning("Only the Records Officer can use this device!"))
		return

	var/mob/living/carbon/human/user_human = usr
	if(user_human.mind?.assigned_role != "Records Officer")
		to_chat(usr, span_warning("Only the Records Officer can use this device!"))
		return

	if(href_list["revive"])
		if(!is_loaded)
			return

		var/agent_ckey = stored_agent_data["ckey"]
		if(agent_ckey in used_ckeys)
			to_chat(usr, span_warning("This agent has already been revived by this watch!"))
			return
		var/mob/living/carbon/human/original = locate(stored_agent_data["ref"])
		if(original && !QDELETED(original) && original.stat != DEAD)
			to_chat(usr, span_warning("The agent is still alive."))
			return

		// Find ghost
		var/list/offered_scan = stored_agent_data
		var/mob/dead/observer/ghost = find_agent_ghost()
		if(!ghost)
			to_chat(usr, span_warning("Cannot find agent's spirit. They may have respawned elsewhere or disconnected."))
			return

		to_chat(usr, span_notice("Waiting for the agent to accept the revival offer."))
		var/response = alert(ghost, "Do you want to be revived by the Agent Preservation Device? Paradox Sickness reduces all attributes by 50 for one minute, then by 10 for five minutes. If your body must be reconstructed, equipment, some learned abilities and other modifiers may be lost.", "Revival Offer", "Yes", "No")
		if(response == "Yes")
			revive_agent(usr, ghost, offered_scan)
		else
			to_chat(usr, span_warning("The agent declined or did not respond to the revival offer."))

	if(href_list["clear"])
		clear_scan()
		to_chat(usr, span_notice("Agent data cleared."))

	updateUsrDialog()

/obj/item/agent_preservation_tool/proc/find_agent_ghost()
	var/datum/mind/agent_mind = stored_agent_data["mind"]
	for(var/mob/dead/observer/ghost in GLOB.dead_mob_list)
		if(ghost.client && ghost.can_reenter_corpse && ghost.ckey == stored_agent_data["ckey"] && ghost.mind == agent_mind)
			return ghost
	return null

/obj/item/agent_preservation_tool/proc/revive_agent(mob/user, mob/dead/observer/ghost, list/offered_scan)
	if(QDELETED(src) || !is_loaded || offered_scan != stored_agent_data || find_agent_ghost() != ghost)
		to_chat(user, span_warning("The agent's scan or spirit is no longer available."))
		to_chat(ghost, span_warning("The revival offer is no longer valid."))
		return FALSE
	var/agent_ckey = stored_agent_data["ckey"]
	var/datum/mind/agent_mind = stored_agent_data["mind"]
	var/mob/living/carbon/human/original = locate(stored_agent_data["ref"])
	if(!ishuman(user) || user.mind?.assigned_role != "Records Officer" || agent_ckey in used_ckeys || QDELETED(agent_mind) || ckey(agent_mind.key) != agent_ckey || (original && !QDELETED(original) && original.stat != DEAD) || (agent_mind.current && !QDELETED(agent_mind.current) && agent_mind.current.stat != DEAD) || agent_mind.current?.key || original?.key || (original?.mind && original.mind != agent_mind))
		to_chat(user, span_warning("The agent is no longer eligible for revival."))
		to_chat(ghost, span_warning("Your revival could not be completed."))
		return FALSE
	if(agent_mind.current && !QDELETED(agent_mind.current) && agent_mind.current != original && !istype(agent_mind.current, /mob/living/brain))
		to_chat(user, span_warning("The agent is no longer eligible for revival."))
		to_chat(ghost, span_warning("Your revival could not be completed."))
		return FALSE
	var/turf/destination = get_turf(src)
	if(!destination)
		to_chat(user, span_warning("The watch cannot find a location for the agent."))
		to_chat(ghost, span_warning("The watch could not find a location to revive you."))
		return FALSE

	var/mob/living/carbon/human/body
	if(original && !QDELETED(original) && original.mind == agent_mind && agent_mind.current == original && original.revive(full_heal = TRUE))
		body = original
		if(body.buckled)
			body.buckled.unbuckle_mob(body, force = TRUE)
		body.forceMove(destination)
	if(!body)
		body = reconstruct_agent(destination, ghost)
		if(!body)
			to_chat(user, span_warning("The agent's backup could not be reconstructed."))
			to_chat(ghost, span_warning("Your backup could not be reconstructed."))
			return FALSE
		to_chat(user, span_warning("The body was reconstructed from its last backup. Equipment, some learned abilities and other modifiers may not be restored."))
	if(body == original)
		body.adjustSanityLoss(-body.maxSanity, TRUE)
		if(!body.client)
			ghost.reenter_corpse()
	body.remove_status_effect(/datum/status_effect/paradox_sickness)
	body.apply_status_effect(/datum/status_effect/paradox_sickness)
	used_ckeys += agent_ckey
	clear_scan()
	body.visible_message(span_notice("[body] materializes in a flash of light!"))
	to_chat(body, span_userdanger("You have been revived by an Agent Preservation Device!"))
	to_chat(body, span_warning("Paradox Sickness reduces all four attributes by 50 for one minute, then by 10 for five minutes. Hover over the watch alert for details."))
	to_chat(user, span_notice("Revival successful! Device memory cleared."))
	playsound(destination, 'sound/effects/hokma_meltdown.ogg', 50, TRUE)
	return TRUE

/obj/item/agent_preservation_tool/proc/reconstruct_agent(turf/destination, mob/dead/observer/ghost)
	var/datum/dna/snapshot_dna = stored_agent_data["dna"]
	var/list/stored_attributes = stored_agent_data["attributes"]
	var/datum/mind/agent_mind = stored_agent_data["mind"]
	var/list/quirks = stored_agent_data["quirks"]
	if(!snapshot_dna || !islist(stored_attributes) || QDELETED(agent_mind))
		return null
	for(var/list/quirk_data as anything in quirks)
		var/quirk_type = quirk_data["type"]
		if(!ispath(quirk_type, /datum/quirk) || (ispath(quirk_type, /datum/quirk/junkie) && !ispath(quirk_data["reagent_type"], /datum/reagent)))
			stack_trace("Invalid quirk backup for [stored_agent_data["real_name"]]: [quirk_type]")
			return null
	var/mob/living/carbon/human/body = new(destination)
	body.real_name = stored_agent_data["real_name"]
	body.gender = stored_agent_data["gender"]
	snapshot_dna.transfer_identity(body)
	body.underwear = stored_agent_data["underwear"]
	body.underwear_color = stored_agent_data["underwear_color"]
	for(var/attribute_name in stored_attributes)
		var/datum/attribute/attribute = body.attributes[attribute_name]
		var/list/values = stored_attributes[attribute_name]
		if(!attribute || !islist(values))
			continue
		attribute.level = values[1]
		attribute.level_limit = values[2]
		attribute.level_lower_limit = values[3]
		attribute.on_update(body)
	body.updateappearance()
	if(ghost)
		ghost.client.view_size.setDefault(getScreenSize(ghost.client.prefs.widescreenpref))
		SStgui.on_transfer(ghost, body)
	agent_mind.transfer_to(body, !!ghost)
	for(var/list/quirk_data as anything in quirks)
		restore_agent_quirk(body, quirk_data)
	var/list/gifts = stored_agent_data["gifts"]
	for(var/list/gift_data as anything in gifts)
		var/gift_type = gift_data["type"]
		var/datum/ego_gifts/gift = new gift_type
		for(var/field in list("name", "desc", "icon", "icon_state", "layer", "fortitude_bonus", "prudence_bonus", "temperance_bonus", "justice_bonus", "instinct_mod", "insight_mod", "attachment_mod", "repression_mod"))
			gift.vars[field] = gift_data[field]
		gift.slot = gift_data["slot"]
		gift.locked = gift_data["locked"]
		gift.datum_reference = gift_data["reference"]
		if(istype(gift, /datum/ego_gifts/acupuncture))
			var/datum/ego_gifts/acupuncture/acupuncture = gift
			acupuncture.is_equipped = gift_data["is_equipped"]
		body.Apply_Gift(gift)
		if(!gift_data["visible"])
			gift.Refresh_Gift_Sprite(TRUE)
	switch(agent_mind.assigned_role)
		if("Agent Intern")
			body.equipOutfit(/datum/outfit/job/agent/intern)
		if("Clerk")
			body.equipOutfit(/datum/outfit/job/staff)
		if("Captain", "Agent Captain")
			body.equipOutfit(/datum/outfit/job/agent/captain)
		else
			body.equipOutfit(/datum/outfit/job/agent)
	if(stored_agent_data["class_selected"])
		GLOB.classed_up |= body
		for(var/obj/item/class_chooser/chooser in body.contents)
			qdel(chooser)
	if(agent_mind.agent_class)
		apply_agent_class_modifiers(body, agent_mind.agent_class)
	restore_agent_class_actions(body, agent_mind, stored_agent_data["class_actions"])
	body.updatehealth()
	return body

/proc/restore_agent_class_actions(mob/living/carbon/human/body, datum/mind/agent_mind, list/class_actions)
	var/list/available_actions = body.actions ? body.actions.Copy() : list()
	for(var/datum/action/bound_action as anything in agent_mind.bound_action_list)
		available_actions -= bound_action
	for(var/list/action_data as anything in class_actions)
		var/datum/action/cooldown/action
		if(action_data["bound"])
			var/datum/action/cooldown/old_action = action_data["action"]
			if(!QDELETED(old_action) && (old_action in agent_mind.bound_action_list))
				continue
			agent_mind.bound_action_list -= old_action
		else
			for(var/datum/action/cooldown/candidate as anything in available_actions)
				if(candidate.type == action_data["type"])
					action = candidate
					available_actions -= candidate
					break
		if(!action)
			var/action_type = action_data["type"]
			action = new action_type
		action.cooldown_time = action_data["cooldown_time"]
		action.next_use_time = action_data["next_use_time"]
		action.bind_to_key(action_data["key"])
		if(action_data["bound"])
			agent_mind.AddBoundAction(action)
		else
			action.Grant(body)

/proc/restore_agent_quirk(mob/living/carbon/human/body, list/quirk_data, restore_limb = TRUE)
	var/quirk_type = quirk_data["type"]
	var/datum/quirk/quirk = new quirk_type(body, FALSE, TRUE)
	// These spawn hooks only apply lasting effects; they do not issue starting equipment.
	var/static/list/body_effect_quirks = list(
		/datum/quirk/resistant, /datum/quirk/skilled, /datum/quirk/light_step, /datum/quirk/night_vision,
		/datum/quirk/minor_red, /datum/quirk/major_red, /datum/quirk/fatal_red,
		/datum/quirk/minor_white, /datum/quirk/major_white, /datum/quirk/fatal_white,
		/datum/quirk/minor_black, /datum/quirk/major_black, /datum/quirk/fatal_black,
		/datum/quirk/minor_pale, /datum/quirk/major_pale, /datum/quirk/fatal_pale,
		/datum/quirk/nerd, /datum/quirk/brawler, /datum/quirk/this_is_this, /datum/quirk/genki,
		/datum/quirk/ready_for_a_fight, /datum/quirk/staying_in_my_lane,
	)
	if(quirk_type in body_effect_quirks)
		quirk.on_spawn()
	if(istype(quirk, /datum/quirk/junkie))
		var/datum/quirk/junkie/junkie = quirk
		junkie.reagent_type = quirk_data["reagent_type"]
		junkie.reagent_instance = new junkie.reagent_type()
		junkie.next_process = quirk_data["next_process"]
	if(istype(quirk, /datum/quirk/prosthetic_limb))
		var/datum/quirk/prosthetic_limb/prosthetic = quirk
		prosthetic.limb_slot = quirk_data["limb_slot"]
		prosthetic.slot_string = quirk_data["slot_string"]
		var/limb_type = quirk_data["limb_type"]
		if(restore_limb && ispath(limb_type, /obj/item/bodypart) && prosthetic.limb_slot)
			var/obj/item/bodypart/old_limb = body.get_bodypart(prosthetic.limb_slot)
			var/obj/item/bodypart/new_limb = new limb_type(body)
			new_limb.replace_limb(body)
			qdel(old_limb)
			body.regenerate_icons()
	if(istype(quirk, /datum/quirk/bald))
		var/datum/quirk/bald/bald = quirk
		bald.old_hair = quirk_data["old_hair"]
	if(istype(quirk, /datum/quirk/family_heirloom))
		var/datum/quirk/family_heirloom/heirloom = quirk
		heirloom.heirloom = quirk_data["heirloom"]
		heirloom.where = quirk_data["where"]
	if(istype(quirk, /datum/quirk/social_anxiety))
		var/datum/quirk/social_anxiety/anxiety = quirk
		anxiety.dumb_thing = quirk_data["dumb_thing"]
	if(istype(quirk, /datum/quirk/tongue_tied) && quirk_data["has_tied_tongue"])
		var/datum/quirk/tongue_tied/tongue_tied = quirk
		tongue_tied.restore_tongue(body)
	if(istype(quirk, /datum/quirk/phobia) && quirk_data["phobia_type"])
		var/found_phobia = FALSE
		for(var/datum/brain_trauma/mild/phobia/phobia in body.get_traumas())
			if(phobia.phobia_type == quirk_data["phobia_type"])
				found_phobia = TRUE
				break
		if(!found_phobia)
			body.gain_trauma(new /datum/brain_trauma/mild/phobia(quirk_data["phobia_type"]), TRAUMA_RESILIENCE_ABSOLUTE)
	if(istype(quirk, /datum/quirk/fan_clown) || istype(quirk, /datum/quirk/fan_mime))
		var/datum/atom_hud/fan = GLOB.huds[DATA_HUD_FAN]
		fan.add_hud_to(body)

/datum/status_effect/paradox_sickness
	id = "paradox_sickness"
	duration = 6 MINUTES
	tick_interval = -1
	on_remove_on_mob_delete = TRUE
	alert_type = /atom/movable/screen/alert/status_effect/paradox_sickness
	var/penalty = 50
	var/ease_timer

/datum/status_effect/paradox_sickness/on_apply()
	if(!ishuman(owner))
		return FALSE
	var/mob/living/carbon/human/human = owner
	human.adjust_all_attribute_buffs(-penalty)
	human.updatehealth()
	ease_timer = addtimer(CALLBACK(src, PROC_REF(ease_sickness)), 1 MINUTES, TIMER_STOPPABLE)
	return TRUE

/datum/status_effect/paradox_sickness/proc/ease_sickness()
	var/mob/living/carbon/human/human = owner
	if(!istype(human) || penalty != 50)
		return
	human.adjust_all_attribute_buffs(40)
	human.updatehealth()
	penalty = 10
	if(linked_alert)
		linked_alert.desc = "All four attributes are reduced by 10 during the five-minute recovery phase, then return to normal."
	to_chat(human, span_notice("Your Paradox Sickness begins to fade."))

/datum/status_effect/paradox_sickness/on_remove()
	deltimer(ease_timer)
	if(ishuman(owner))
		var/mob/living/carbon/human/human = owner
		human.adjust_all_attribute_buffs(penalty)
		if(!QDELETED(human))
			human.updatehealth()
			to_chat(human, span_nicegreen("Your Paradox Sickness has ended."))

/atom/movable/screen/alert/status_effect/paradox_sickness
	name = "Paradox Sickness"
	desc = "All four attributes are reduced by 50 for one minute, then by 10 for five more minutes."
	icon = 'ModularLobotomy/_Lobotomyicons/teguitems.dmi'
	icon_state = "watch_copper"
