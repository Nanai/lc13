/datum/suppression/discipline
	name = DISCIPLINARY_CORE_SUPPRESSION
	desc = "Third Warning cannot be declared. Abnormalities will breach as Dawn, Noon and Dusk ordeals begin. \
			After Dawn, every meltdown also breaches a TETH abnormality. \
			After Noon, that breach may be a HE abnormality instead."
	reward_text = "Justice limits of all positions will be raised by 70. \
			The PE cost of all E.G.O. will be halved. \
			The manager console will regenerate a bullet every 60 seconds."
	run_text = "The core suppression of Disciplinary department has begun. \n\
			Third Warning is unavailable. \n\
			Abnormalities will begin breaching containment."
	/// Threat levels that can breach on a meltdown; Grows as ordeals begin
	var/list/meltdown_breach_levels = list()
	/// Abnormality picked to breach on the current meltdown, so that it is not also picked to melt down
	var/datum/abnormality/breach_target

/datum/suppression/discipline/Run(run_white = FALSE, silent = FALSE)
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_ORDEAL_START, PROC_REF(OnOrdealStart))
	RegisterSignal(SSdcs, COMSIG_GLOB_MELTDOWN_START, PROC_REF(OnQlipMeltdown))
	if(GLOB.security_level == SEC_LEVEL_DELTA)
		set_security_level(SEC_LEVEL_RED)

/datum/suppression/discipline/End(silent = FALSE)
	UnregisterSignal(SSdcs, list(COMSIG_GLOB_ORDEAL_START, COMSIG_GLOB_MELTDOWN_START))
	breach_target = null

	SSlobotomy_corp.justice_limit_bonus += 70
	for(var/mob/living/carbon/human/H in GLOB.human_list)
		if(!H.ckey)
			continue
		var/datum/attribute/justice = H.attributes[JUSTICE_ATTRIBUTE]
		if(!istype(justice))
			continue
		justice.level_limit += 70
		to_chat(H, span_notice("You feel new potential for justice unlock within you!"))

	SSlobotomy_corp.ego_cost_multiplier *= 0.5
	addtimer(CALLBACK(SSlobotomy_corp, TYPE_PROC_REF(/datum/controller/subsystem/lobotomy_corp, RegenerateManagerBullets)), 60 SECONDS, TIMER_LOOP | TIMER_UNIQUE)

	// Award achievement for completing Gebura's core suppression
	for(var/mob/living/carbon/human/H in GLOB.player_list)
		if(H.stat != DEAD)
			H.client?.give_award(/datum/award/achievement/lc13/suppress_gebura, H)
	return ..()

/datum/suppression/discipline/proc/OnOrdealStart(datum/source, datum/ordeal/ordeal)
	SIGNAL_HANDLER
	switch(ordeal.level)
		if(1)
			meltdown_breach_levels |= TETH_LEVEL
			BreachRandomAbnormality(list(TETH_LEVEL))
		if(2)
			meltdown_breach_levels |= list(TETH_LEVEL, HE_LEVEL)
			BreachRandomAbnormality(list(HE_LEVEL))
		if(3)
			BreachRandomAbnormality(list(WAW_LEVEL))

/// Sent before the meltdown abnormalities are picked. Ordeals replace the meltdown, and are handled above
/datum/suppression/discipline/proc/OnQlipMeltdown(datum/source, ordeal = FALSE)
	SIGNAL_HANDLER
	breach_target = null
	if(ordeal || !length(meltdown_breach_levels))
		return
	breach_target = BreachRandomAbnormality(meltdown_breach_levels)

/// Breaches a random contained abnormality of one of the threat levels. Returns its datum, or null if there are none
/datum/suppression/discipline/proc/BreachRandomAbnormality(list/threat_levels)
	var/list/candidates = list()
	for(var/datum/abnormality/abno in SSlobotomy_corp.all_abnormality_datums)
		var/mob/living/simple_animal/hostile/abnormality/current = abno.current
		if(!(abno.threat_level in threat_levels) || !istype(current))
			continue
		if(!current.can_breach || !current.IsContained() || abno.working)
			continue
		// Extraction lock keeps the counter from being lowered
		if(abno.console?.meltdown || abno.console?.work_bonus == EXTRACTION_LOCK)
			continue
		candidates += abno
	if(!length(candidates))
		return null

	var/datum/abnormality/chosen = pick(candidates)
	if(chosen.qliphoth_meter_max)
		INVOKE_ASYNC(chosen, TYPE_PROC_REF(/datum/abnormality, qliphoth_change), -chosen.qliphoth_meter_max)
	else
		INVOKE_ASYNC(chosen.current, TYPE_PROC_REF(/mob/living/simple_animal/hostile/abnormality, BreachEffect))
	return chosen

/datum/controller/subsystem/lobotomy_corp/proc/RegenerateManagerBullets()
	var/max_ammo = GetFacilityUpgradeValue(UPGRADE_BULLET_COUNT)
	for(var/obj/machinery/computer/camera_advanced/manager/console in GLOB.lobotomy_devices)
		if(istype(console, /obj/machinery/computer/camera_advanced/manager/sephirah) || istype(console, /obj/machinery/computer/camera_advanced/manager/representative))
			continue
		if(console.ammo < max_ammo)
			console.ammo = min(console.ammo + 1, max_ammo)
