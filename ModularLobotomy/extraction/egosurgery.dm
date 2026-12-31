//EO E.G.O. Upgrade tool
/obj/item/extraction/upgrade_tool
	name = "E.G.O. Interface Unit"
	desc = "A seemingly endless switchtool used to upgrade E.G.O. weapons, only usable by the extraction officer."
	icon = 'ModularLobotomy/_Lobotomyicons/teguitems.dmi'
	icon_state = "ego_surgery_empty"
	w_class = WEIGHT_CLASS_TINY
	var/energy = 0
	var/maximum_energy = 5
	var/target_item = null
	var/current_progress = 0
	var/operation_in_progress = FALSE
	var/random_sound_list = list( // Random surgery sound for every step
		'sound/items/jaws_pry.ogg',
		'sound/items/drill_use.ogg',
		'sound/items/welder.ogg',
		'sound/items/ratchet.ogg',
		'sound/items/zip.ogg',
		'sound/weapons/circsawhit.ogg',
		'sound/weapons/blade1.ogg',
		'sound/weapons/sear.ogg',
	)

/obj/item/extraction/upgrade_tool/Initialize()
	. = ..()
	RegisterSignal(SSdcs, COMSIG_GLOB_WORK_COMPLETED, PROC_REF(WorkCharge))
	RegisterSignal(SSdcs, COMSIG_GLOB_ORDEAL_END, PROC_REF(OrdealCharge))
	if(SSlobotomy_corp.next_ordeal_level > 2) // next_ordeal_level is 2 at roundstart
		maximum_energy = (5 + (5 * (SSlobotomy_corp.next_ordeal_level - 2))) // The math is weird on this - next_ordeal_level is the ordeal AFTER the one about to spawn, so 2 higher.

/obj/item/extraction/upgrade_tool/Destroy()
	UnregisterSignal(SSdcs, COMSIG_GLOB_WORK_COMPLETED)
	UnregisterSignal(SSdcs, COMSIG_GLOB_ORDEAL_END)
	return ..()

/obj/item/extraction/upgrade_tool/proc/WorkCharge()
	SIGNAL_HANDLER
	AdjustEnkephalin(0.25)

/obj/item/extraction/upgrade_tool/proc/OrdealCharge(datum/source, datum/ordeal/O = null)
	SIGNAL_HANDLER
	if(!istype(O))
		return
	maximum_energy = (5 + (5 * O.level))
	AdjustEnkephalin(floor(maximum_energy / 2))

/obj/item/extraction/upgrade_tool/proc/AdjustEnkephalin(addition)
	energy = clamp(energy + addition, 0, maximum_energy)
	update_icon()

/obj/item/extraction/upgrade_tool/examine(mob/user)
	. = ..()
	if(GetFacilityUpgradeValue(UPGRADE_EXTRACTION_1))
		. += span_notice("This tool is upgraded, increasing the damage multiplier limit to +20%.")
	. += span_notice("This tool's maximum charge increases as each ordeal is cleared.")
	. += "Currently storing [energy]/[maximum_energy] Negative Enkephalin."
	. += "This tool is recharged as agents complete work on abnormalities and defeat ordeals."
	if(energy < 5)
		. += "This tool requires a minimum of 5 NE to perform a successful modification."


/obj/item/extraction/upgrade_tool/pre_attack(atom/A, mob/living/user, params)
	. = ..()
	if(!tool_checks(user))
		return FALSE // You can't do any special interactions
	if(operation_in_progress)
		to_chat(user, span_warning("Finish the current modification step first."))
		return TRUE
	if(target_item)
		if(A != target_item)
			to_chat(user, span_notice("You stop operating on [target_item], losing your progress. Spent NE is not refunded."))
			target_item = null
			current_progress = 0
			update_icon()
			return

		if(energy < 1)
			to_chat(user, span_warning("The [src] is out of energy!"))
			return FALSE
		if(current_progress < 4)
			ToolAttempt(user)
			operation_in_progress = TRUE
			var/completed = do_after(user, 50, A)
			operation_in_progress = FALSE
			if(!completed)
				ToolFailure(user)
				return
			ToolProgress(user)
			return

		else // they got it
			ToolAttempt(user)
			operation_in_progress = TRUE
			var/completed = do_after(user, 50, A)
			operation_in_progress = FALSE
			if(!completed)
				ToolFailure(user)
				return
			ToolComplete(user)
			return
	if(current_progress)
		current_progress = 0
		update_icon()
	if(energy < 1)
		to_chat(user, span_warning("The [src] is out of energy!"))
		return FALSE
	var/multiplier_cap = GetMultiplierCap()
	if(is_ego_melee_weapon(A))
		var/obj/item/ego_weapon/theweapon = A
		if(theweapon.force_multiplier >= multiplier_cap)
			to_chat(user, span_warning("You can't modify this any further!"))
			return
		target_item = theweapon
		ToolPrepare(user)

	else if(is_ego_weapon(A))
		var/obj/item/ego_weapon/ranged/thegun = A
		if(thegun.force_multiplier >= multiplier_cap)
			to_chat(user, span_warning("You can't modify this any further!"))
			return
		target_item = thegun
		ToolPrepare(user)

	return FALSE

/obj/item/extraction/upgrade_tool/proc/GetMultiplierCap()
	return GetFacilityUpgradeValue(UPGRADE_EXTRACTION_1) ? 1.2 : 1.1

/obj/item/extraction/upgrade_tool/proc/ToolPrepare(mob/user)
	if(!target_item)
		return
	to_chat(user, span_warning("You prepare [target_item] for modification!"))
	playsound(get_turf(user), 'sound/weapons/bladeslice.ogg', 50, TRUE)
	operation_in_progress = TRUE
	var/completed = do_after(user, 50, target_item)
	operation_in_progress = FALSE
	if(!completed)
		ToolFailure(user)
		return
	ToolProgress(user)

/obj/item/extraction/upgrade_tool/proc/ToolAttempt(mob/user)
	if(!target_item)
		return
	to_chat(user, span_warning("You continue to attempt to modify [target_item]!"))
	playsound(get_turf(user), "[pick(random_sound_list)]", 50, TRUE) // I should probably give each sound custom text but its funnier to leave it to the player's imagination

/obj/item/extraction/upgrade_tool/proc/ToolProgress(mob/user)
	if(!target_item)
		return
	to_chat(user, span_warning("You successfully proceed through the modification process!"))
	current_progress += 1
	AdjustEnkephalin(-1)

/obj/item/extraction/upgrade_tool/proc/ToolFailure(mob/user)
	to_chat(user, span_warning("You botch the improvement, losing NE and all progress!"))
	current_progress = 0
	target_item = null
	AdjustEnkephalin(-1)

/obj/item/extraction/upgrade_tool/proc/ToolComplete(user)
	if(!target_item)
		return
	var/obj/item/ego_weapon/weapon = target_item
	var/old_multiplier = weapon.force_multiplier
	var/new_multiplier = min(old_multiplier + 0.05, GetMultiplierCap())
	var/difference = new_multiplier - old_multiplier
	if(difference <= 0)
		to_chat(user, span_warning("[weapon] cannot be improved any further."))
		target_item = null
		current_progress = 0
		update_icon()
		return
	weapon.force_multiplier = new_multiplier
	weapon.extraction_damage_bonus += difference
	if(is_ego_melee_weapon(target_item))
		to_chat(user, span_notice("You improve [weapon]. Its melee damage multiplier is now [round(weapon.force_multiplier * 100, 0.1)]%."))
	else
		to_chat(user, span_notice("You improve [weapon]. Its Extraction projectile damage bonus is now +[round(weapon.extraction_damage_bonus * 100, 0.1)]%."))
	target_item = null
	current_progress = 0
	AdjustEnkephalin(-1)
	playsound(get_turf(user), 'sound/machines/ding.ogg', 50, TRUE)

/obj/item/extraction/upgrade_tool/update_icon()
	if(energy >= (5 - current_progress)) //Able to complete at least one procedure
		icon_state = "ego_surgery"
		return

	icon_state = "ego_surgery_empty"
