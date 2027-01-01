// Bullets number defines
#define MANAGER_HP_BULLET 1
#define MANAGER_SP_BULLET 2
#define MANAGER_RED_BULLET 3
#define MANAGER_WHITE_BULLET 4
#define MANAGER_BLACK_BULLET 5
#define MANAGER_PALE_BULLET 6
#define MANAGER_YELLOW_BULLET 7
#define MANAGER_DUAL_BULLET 8
#define MANAGER_QUAD_BULLET 9
#define MANAGER_KILL_BULLET 10
GLOBAL_VAR_INIT(execution_enabled, FALSE)

/obj/machinery/computer/camera_advanced/manager
	name = "managerial camera console"
	desc = "A computer used for remotely handling a facility."
	icon_screen = "camera3"
	icon_keyboard = "generic_key"
	resistance_flags = INDESTRUCTIBLE
	var/datum/action/innate/cyclemanagerbullet/cycle
	var/datum/action/innate/firemanagerbullet/fire
	var/datum/action/innate/cyclecommand/cyclecommand
	var/datum/action/innate/managercommand/command
	var/datum/action/innate/manager_track/follow
	var/datum/action/innate/manager_camera_list/camera_list
	var/datum/manager_camera_menu/camera_menu
	var/datum/action/innate/manager_overview/overview_action
	var/datum/manager_camera_menu/overview/overview_menu
	var/ammo = 4
	var/bullet_type = 0
	var/command_type = 1
	var/command_delay = 0.5 SECONDS
	var/command_cooldown
	//Used for limiting the amount of commands that can exist.
	var/current_commands = 0
	var/max_commands = 10
	var/mob/living/tracking_target
	var/datum/movement_detector/tracking_detector
	var/tracking_camera_move = FALSE
	//Command Types sorted in order.
	var/list/command_types = list(
		/obj/effect/temp_visual/holo_command/command_move,
		/obj/effect/temp_visual/holo_command/command_warn,
		/obj/effect/temp_visual/holo_command/command_guard,
		/obj/effect/temp_visual/holo_command/command_heal,
		/obj/effect/temp_visual/holo_command/command_fight_a,
		/obj/effect/temp_visual/holo_command/command_fight_b,
	)

	///Costs for the bullets
	var/list/bullet_cost = list(1,1,1,1,1,1,1,1.75,3,1,)

	/// Used for radial menu; Type = list(name, desc, icon_state)
	/// List of bullets available for use are defined in lobotomy_corp subsystem
	var/list/bullet_types = alist(
		MANAGER_HP_BULLET = list(
			"name" = HP_BULLET,
			"desc" = "These bullets speed up the recovery of an employee.",
			"icon_state" = "green",
		),

		MANAGER_SP_BULLET = list(
			"name" = SP_BULLET,
			"desc" = "Bullets that inject an employee with diluted Enkephalin.",
			"icon_state" = "blue",
		),


		MANAGER_RED_BULLET = list(
			"name" = RED_BULLET,
			"desc" = "Attach a RED DAMAGE forcefield onto a employee.",
			"icon_state" = "red",
		),

		MANAGER_WHITE_BULLET = list(
			"name" = WHITE_BULLET,
			"desc" = "Attach a WHITE DAMAGE forcefield onto a employee.",
			"icon_state" = "white",
		),

		MANAGER_BLACK_BULLET = list(
			"name" = BLACK_BULLET,
			"desc" = "Attach a BLACK DAMAGE forcefield onto a employee.",
			"icon_state" = "black",
		),

		MANAGER_PALE_BULLET = list(
			"name" = PALE_BULLET,
			"desc" = "Attach a PALE DAMAGE forcefield onto a employee.",
			"icon_state" = "pale",
		),

		MANAGER_YELLOW_BULLET = list(
			"name" = YELLOW_BULLET,
			"desc" = "Overload a abnormalities Qliphoth Control to reduce their movement speed.",
			"icon_state" = "yellow",
		),

		MANAGER_DUAL_BULLET = list(
			"name" = DUAL_BULLET,
			"desc" = "These bullets speed up the recovery of an employee's HP and SP.",
			"icon_state" = "cyan",
		),

		MANAGER_QUAD_BULLET = list(
			"name" = QUAD_BULLET,
			"desc" = "Attach a durable forcefield that blocks all 4 damage types onto a employee.",
			"icon_state" = "rainbow",
		),

		MANAGER_KILL_BULLET = list(
			"name" = KILL_BULLET,
			"desc" = "These bullets disintegrate an employee, leaving only their items behind.",
			"icon_state" = "kill",
		),

	)

	/* Locked actions */
	// Unlocked by completing records core suppression
	var/datum/action/innate/swap_cells/swap

/obj/machinery/computer/camera_advanced/manager/Initialize(mapload)
	. = ..()
	GLOB.lobotomy_devices += src

	cycle = new
	fire = new
	cyclecommand = new
	command = new
	follow = new
	camera_list = new
	camera_menu = new(src)
	overview_action = new
	overview_menu = new(src)

	command_cooldown = world.time
	RegisterSignal(SSdcs, COMSIG_GLOB_MELTDOWN_START, PROC_REF(RechargeMeltdown))

/obj/machinery/computer/camera_advanced/manager/Destroy()
	if(current_user)
		current_user.unset_machine()
	QDEL_NULL(camera_menu)
	QDEL_NULL(camera_list)
	QDEL_NULL(overview_menu)
	QDEL_NULL(overview_action)
	GLOB.lobotomy_devices -= src
	return ..()

/obj/machinery/computer/camera_advanced/manager/examine(mob/user)
	. = ..()
	if(ammo)
		. += span_notice("It has [round(ammo)] bullets loaded.")

/obj/machinery/computer/camera_advanced/manager/GrantActions(mob/living/carbon/user) //sephirah console breaks off from this branch so any edits you want on both must be done manually.
	..()

	//List abilities here:
	if(cycle)
		cycle.target = src
		cycle.Grant(user)
		actions += cycle

	if(fire)
		fire.target = src
		fire.Grant(user)
		actions += fire

	if(cyclecommand)
		cyclecommand.target = src
		cyclecommand.Grant(user)
		actions += cyclecommand

	if(command)
		command.target = src
		command.Grant(user)
		actions += command

	if(follow)
		follow.target = src
		follow.Grant(user)
		actions += follow

	if(camera_list)
		camera_list.target = src
		camera_list.Grant(user)
		actions += camera_list

	if(overview_action)
		overview_action.target = src
		overview_action.Grant(user)
		actions += overview_action

	if(swap)
		swap.target = src
		swap.Grant(user)
		swap.selected_abno = null
		actions += swap

	RegisterSignal(user, COMSIG_MOB_CTRL_CLICKED, PROC_REF(OnHotkeyClick)) //wanted to use shift click but shift click only allowed applying the effects to my player.
	RegisterSignal(user, COMSIG_XENO_TURF_CLICK_ALT, PROC_REF(OnAltClick))
	RegisterSignal(user, COMSIG_MOB_SHIFTCLICKON, PROC_REF(ManagerExaminate))
	RegisterSignal(user, COMSIG_MOB_CTRLSHIFTCLICKON, PROC_REF(OnCtrlShiftClick))

/obj/machinery/computer/camera_advanced/manager/attackby(obj/item/O, mob/user, params)
	if(istype(O, /obj/item/managerbullet) && ammo <= GetFacilityUpgradeValue(UPGRADE_BULLET_COUNT))
		ammo++
		to_chat(user, span_notice("You load [O] in to the [src]. It now has [ammo] bullets stored."))
		playsound(get_turf(src), 'sound/weapons/kenetic_reload.ogg', 10, 0, 3)
		qdel(O)
		return
	..()

/obj/machinery/computer/camera_advanced/manager/remove_eye_control(mob/living/user)
	stop_tracking()
	if(camera_menu)
		SStgui.close_uis(camera_menu)
	if(overview_menu)
		SStgui.close_uis(overview_menu)
	UnregisterSignal(user, list(COMSIG_MOB_CTRL_CLICKED, COMSIG_XENO_TURF_CLICK_ALT, COMSIG_MOB_SHIFTCLICKON, COMSIG_MOB_CTRLSHIFTCLICKON))
	..()

/obj/machinery/computer/camera_advanced/manager/proc/OnHotkeyClick(datum/source, atom/clicked_atom) //system control for hotkeys
	SIGNAL_HANDLER

	// No target :(
	if(!isliving(clicked_atom))
		return

	// No bullets :(
	if(ammo < bullet_cost[bullet_type])
		playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
		to_chat(source, span_warning("AMMO RESERVE EMPTY."))
		return

	// AOE bullets
	if(SSlobotomy_corp.manager_bullet_area > -1)
		var/success = FALSE
		for(var/mob/living/L in range(SSlobotomy_corp.manager_bullet_area, clicked_atom))
			if(ishuman(L))
				ClickedEmployee(source, L)
				success = TRUE
			if(ishostile(L))
				ClickedAbno(source, L)
				success = TRUE
		if(success)
			ammo -= bullet_cost[bullet_type]
			to_chat(source, span_warning("<b>[ammo]</b> bullets remaining."))
		return

	// Non-AOE
	if(ishuman(clicked_atom) && ClickedEmployee(source, clicked_atom))
		ammo -= bullet_cost[bullet_type]
		to_chat(source, span_warning("<b>[ammo]</b> bullets remaining."))
		return
	if(ishostile(clicked_atom) && ClickedAbno(source, clicked_atom))
		ammo -= bullet_cost[bullet_type]
		to_chat(source, span_warning("<b>[ammo]</b> bullets remaining."))
		return

/obj/machinery/computer/camera_advanced/manager/proc/ClickedEmployee(mob/living/owner, mob/living/carbon/human/H) //contains carbon copy code of fire action
	if(!istype(H))
		to_chat(owner, span_warning("NO VALID TARGET."))
		return FALSE

	switch(bullet_type)
		if(MANAGER_HP_BULLET)
			if(H.health >= H.maxHealth)
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET'S BODY DOESN'T NEED HEALING."))
				return FALSE
			H.adjustBruteLoss(-GetFacilityUpgradeValue(UPGRADE_BULLET_HEAL)*H.maxHealth)
		if(MANAGER_SP_BULLET)
			if(H.sanity_lost)
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET'S MIND IS TOO UNSTABLE."))
				return FALSE
			if(H.sanityhealth >= H.maxSanity)
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET'S MIND DOESN'T NEED HEALING."))
				return FALSE
			H.adjustSanityLoss(-GetFacilityUpgradeValue(UPGRADE_BULLET_HEAL)*H.maxSanity)
		if(MANAGER_DUAL_BULLET)
			if(H.sanity_lost)
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET'S MIND IS TOO UNSTABLE."))
				return FALSE
			if((H.health >= H.maxHealth) && (H.sanityhealth >= H.maxSanity))
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET'S BODY DOESN'T NEED HEALING."))
				return FALSE
			H.adjustBruteLoss(-GetFacilityUpgradeValue(UPGRADE_BULLET_HEAL)*H.maxHealth)
			H.adjustSanityLoss(-GetFacilityUpgradeValue(UPGRADE_BULLET_HEAL)*H.maxSanity)
		if(MANAGER_RED_BULLET)
			if (H.has_status_effect(/datum/status_effect/interventionshield))
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET HAS THE SAME SHIELD TYPE ALREADY."))
				return FALSE
			H.apply_status_effect(/datum/status_effect/interventionshield)
		if(MANAGER_WHITE_BULLET)
			if (H.has_status_effect(/datum/status_effect/interventionshield/white))
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET HAS THE SAME SHIELD TYPE ALREADY."))
				return FALSE
			H.apply_status_effect(/datum/status_effect/interventionshield/white)
		if(MANAGER_BLACK_BULLET)
			if (H.has_status_effect(/datum/status_effect/interventionshield/black))
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET HAS THE SAME SHIELD TYPE ALREADY."))
				return FALSE
			H.apply_status_effect(/datum/status_effect/interventionshield/black)
		if(MANAGER_PALE_BULLET)
			if (H.has_status_effect(/datum/status_effect/interventionshield/pale))
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET HAS THE SAME SHIELD TYPE ALREADY."))
				return FALSE
			H.apply_status_effect(/datum/status_effect/interventionshield/pale)
		if(MANAGER_QUAD_BULLET)
			if (H.has_status_effect(/datum/status_effect/interventionshield/quad))
				playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
				to_chat(owner, span_warning("ERROR: TARGET HAS THE SAME SHIELD TYPE ALREADY."))
				return FALSE
			H.apply_status_effect(/datum/status_effect/interventionshield/quad)
		if(MANAGER_YELLOW_BULLET)
			if(!owner.faction_check_mob(H))
				if (H.has_status_effect(/datum/status_effect/qliphothoverload))
					playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
					to_chat(owner, span_warning("ERROR: TARGET IS CURRENTLY EFFECTED."))
					return FALSE
				H.apply_status_effect(/datum/status_effect/qliphothoverload)
				if (GetFacilityUpgradeValue(UPGRADE_YELLOW_BULLET))
					H.apply_status_effect(/datum/status_effect/qliphothshred)
			else
				to_chat(owner, span_warning("WELFARE SAFETY SYSTEM ERROR: TARGET SHARES CORPORATE FACTION."))
				return FALSE
		if(MANAGER_KILL_BULLET)
			if(Execute(owner, H))
				return TRUE
			return FALSE
		else
			to_chat(owner, span_warning("ERROR: BULLET INITIALIZATION FAILURE."))
			return FALSE
	playsound(get_turf(src), 'ModularLobotomy/_Lobotomysounds/weapons/guns/manager_bullet_fire.ogg', 10, 0, 3)
	playsound(get_turf(H), 'ModularLobotomy/_Lobotomysounds/weapons/guns/manager_bullet_fire.ogg', 10, 0, 3)
	return TRUE

/obj/machinery/computer/camera_advanced/manager/proc/Execute(mob/living/owner, mob/living/carbon/human/H)
	set waitfor = FALSE
	if(!GLOB.execution_enabled) //Failsafe in case admins turn off the bullets due to a rampaging manager
		to_chat(owner, span_warning("ERROR: BULLET INITIALIZATION FAILURE - AUTHORIZATION HAS BEEN REVOKED."))
		return FALSE
	if(owner.mind.assigned_role != "Manager") //You aren't the manager!
		to_chat(owner, span_warning("ERROR: BULLET INITIALIZATION FAILURE - ONLY AUTHORIZED TO THE MANAGER."))
		return FALSE
	if(H.mind)
		if(H.mind.assigned_role == "Sephirah" || H.mind.assigned_role == "Main Office Representative") //Too important to execute
			to_chat(owner, span_warning("ERROR: BULLET INITIALIZATION FAILURE - TARGET ENTITY EXCEEDS USER AUTHORITY."))
			return FALSE
	if(SSmaptype.maptype == "skeld")
		to_chat(owner, span_warning("ERROR: BULLET INITIALIZATION FAILURE - MALFUNCTION IN EXECUTION BULLET ACTIVATION."))
		return FALSE
	switch(tgui_alert(owner,"Really kill [H]? Admins will be notified of this action and you will be responsible for the consequences.","Execution bullet ready to fire",list("Yes", "No"), 3 SECONDS))
		if("Yes")
			log_admin("[key_name(owner)] has fired an execution bullet at player [key_name(H)] who was playing as [H].")
			playsound(get_turf(src), 'ModularLobotomy/_Lobotomysounds/weapons/guns/manager_bullet_fire.ogg', 10, 0, 3)
			playsound(get_turf(H), 'ModularLobotomy/_Lobotomysounds/weapons/guns/manager_bullet_fire.ogg', 10, 0, 3)
			H.unequip_everything()
			new /obj/effect/temp_visual/execute_bullet(get_turf(H))
			QDEL_IN(H, 1)
			return TRUE
		if("No")
			to_chat(owner, span_nicegreen("You decide to allow [H] to live another day..."))
			return FALSE
	return FALSE //prevents bullet loss on indecisiveness

/obj/machinery/computer/camera_advanced/manager/proc/ClickedAbno(mob/living/owner, mob/living/simple_animal/hostile/H)
	if(!istype(H))
		to_chat(owner, span_warning("NO VALID TARGET."))
		return FALSE

	if(bullet_type == MANAGER_YELLOW_BULLET)
		if (H.has_status_effect(/datum/status_effect/qliphothoverload))
			playsound(get_turf(src), 'sound/weapons/empty.ogg', 10, 0, 3)
			to_chat(owner, span_warning("ERROR: TARGET IS CURRENTLY EFFECTED."))
			return FALSE
		H.apply_status_effect(/datum/status_effect/qliphothoverload)
		if (GetFacilityUpgradeValue(UPGRADE_YELLOW_BULLET))
			H.apply_status_effect(/datum/status_effect/qliphothshred)
		playsound(get_turf(src), 'ModularLobotomy/_Lobotomysounds/weapons/guns/manager_bullet_fire.ogg', 10, 0, 3)
		playsound(get_turf(H), 'ModularLobotomy/_Lobotomysounds/weapons/guns/manager_bullet_fire.ogg', 10, 0, 3)
		return TRUE

	to_chat(owner, span_warning("ERROR: BULLET INITIALIZATION FAILURE."))
	return FALSE

/obj/machinery/computer/camera_advanced/manager/proc/ManagerExaminate(mob/living/user, atom/clicked_atom)
	user.examinate(clicked_atom) //maybe put more info on the agent/abno they examine if we want to be fancy later

	if(ishuman(clicked_atom))
		var/mob/living/carbon/human/H = clicked_atom

		if (user.mind.assigned_role == "Manager" && GetFacilityUpgradeValue(UPGRADE_ARCHITECT_2))
			to_chat(user, span_notice("Agent health [H.health]."))
			to_chat(user, span_notice("Agent sanity [H.sanityhealth]."))
		to_chat(user, span_notice("Agent level [get_user_level(H)]."))
		to_chat(user, span_notice("Fortitude level [get_attribute_level(H, FORTITUDE_ATTRIBUTE)]."))
		to_chat(user, span_notice("Prudence level [get_attribute_level(H, PRUDENCE_ATTRIBUTE)]."))
		to_chat(user, span_notice("Temperance level [get_attribute_level(H, TEMPERANCE_ATTRIBUTE)]."))
		to_chat(user, span_notice("Justice level [get_attribute_level(H, JUSTICE_ATTRIBUTE)]."))
		return

	if(istype(clicked_atom, /mob/living/simple_animal))
		var/mob/living/simple_animal/monster = clicked_atom
		if (user.mind.assigned_role == "Manager" && GetFacilityUpgradeValue(UPGRADE_ARCHITECT_2))
			var/message = "[clicked_atom]'s current health is : [monster.health] \n[clicked_atom]'s resistances are :"

			var/list/damage_types = list(RED_DAMAGE, WHITE_DAMAGE, BLACK_DAMAGE, PALE_DAMAGE)
			for(var/i in damage_types)
				var/damage_type = i
				if(GLOB.damage_type_shuffler?.is_enabled)
					damage_type = GLOB.damage_type_shuffler.mapping_defense[i]
				var/resistance = monster.damage_coeff.getCoeff(damage_type)
				message += "\n[capitalize(i)]: [resistance]x"

			to_chat(user, span_notice(message))
			return
		var/message = "[clicked_atom]'s resistances are :"

		var/list/damage_types = list(RED_DAMAGE, WHITE_DAMAGE, BLACK_DAMAGE, PALE_DAMAGE)
		for(var/i in damage_types)
			var/damage_type = i
			if(GLOB.damage_type_shuffler?.is_enabled)
				damage_type = GLOB.damage_type_shuffler.mapping_defense[i]
			var/resistance = SimpleResistanceToText(monster.damage_coeff.getCoeff(damage_type))
			message += "\n[capitalize(i)]: [resistance]"

		to_chat(user, span_notice(message))

/obj/machinery/computer/camera_advanced/manager/proc/OnAltClick(mob/living/user, turf/open/T)
	var/mob/living/C = user
	if(command_cooldown <= world.time)
		for(var/obj/effect/temp_visual/holo_command/V in T)
			qdel(V)
			return
		if(current_commands >= max_commands)
			to_chat(C, span_warning("COMMAND CAPACITY REACHED."))
			return
		playsound(get_turf(src), 'sound/machines/terminal_success.ogg', 8, 3, 3)
		playsound(get_turf(T), 'sound/machines/terminal_success.ogg', 8, 3, 3)
		if(command_type > 0 && command_type <= 6)
			var/thing_to_spawn = command_types[command_type]
			var/thing_spawned = new thing_to_spawn(get_turf(T))
			current_commands++
			RegisterSignal(thing_spawned, COMSIG_PARENT_QDELETING, PROC_REF(ReduceCommandAmount))
		else
			to_chat(C, span_warning("ERROR: Calibration Faliure."))
		CommandTimer()

/obj/machinery/computer/camera_advanced/manager/proc/OnCtrlShiftClick(mob/living/user, atom/target)
	if(!istype(swap))
		return
	swap.Activate(target)

//Used in the tracking of existing commands.
/obj/machinery/computer/camera_advanced/manager/proc/ReduceCommandAmount()
	SIGNAL_HANDLER
	current_commands--

//Numerical Procs that alter variables
/obj/machinery/computer/camera_advanced/manager/proc/CommandTimer()
	command_cooldown = world.time + command_delay
	return

/obj/machinery/computer/camera_advanced/manager/proc/AlterCommandType(amount)
	command_type = command_type + amount
	return

/obj/machinery/computer/camera_advanced/manager/proc/RechargeMeltdown()
	playsound(get_turf(src), 'sound/weapons/kenetic_reload.ogg', 10, 0, 3)
	ammo = GetFacilityUpgradeValue(UPGRADE_BULLET_COUNT)

//Employee Tracking Code: Butchered AI Tracking

/*--------------------------------------------\
|Employee Tracking Code: Butchered AI Tracking|
\--------------------------------------------*/
//Shows a list of creatures that can be tracked.
/obj/machinery/computer/camera_advanced/manager/proc/TrackableCreatures()
	var/list/humans = list()
	var/list/others = list()
	var/list/names = list()
	if(!current_user || current_user.stat == DEAD)
		return list()

	for(var/i in GLOB.mob_living_list)
		var/mob/living/L = i
		if(L.stat == DEAD)
			continue
		if(!can_follow(L))
			continue

		var/base_name = L.name
		var/name = base_name
		var/name_number = 1
		while(name in names)
			name = "[base_name] ([++name_number])"
		names[name] = TRUE

		if(ishuman(L))
			humans[name] = L
		else
			others[name] = L

	return sortList(humans) + sortList(others)

/obj/machinery/computer/camera_advanced/manager/proc/can_follow(mob/living/target)
	if(QDELETED(target) || !current_user || current_user.stat == DEAD || !eyeobj || \
		eyeobj.eye_user != current_user || current_user.remote_control != eyeobj)
		return FALSE
	var/turf/target_turf = get_turf(target)
	if(!target_turf || (length(z_lock) && !(target_turf.z in z_lock)))
		return FALSE
	return target.can_track(current_user)

//Proc for following a target.
/obj/machinery/computer/camera_advanced/manager/proc/MobTracking(mob/living/target)
	if(!istype(target))
		to_chat(current_user, span_warning("ERROR: Invalid Tracking Target."))
		return FALSE

	if(!can_follow(target))
		to_chat(current_user, span_warning("Target is not near any active cameras."))
		return FALSE

	stop_tracking()
	tracking_target = target
	tracking_detector = new(target, CALLBACK(src, PROC_REF(update_tracking)))
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(tracked_target_deleted))
	RegisterSignal(eyeobj, COMSIG_MOVABLE_MOVED, PROC_REF(tracking_eye_moved))
	update_tracking()
	to_chat(current_user, span_notice("Now tracking [target.get_visible_name()] on camera."))
	return TRUE

/obj/machinery/computer/camera_advanced/manager/proc/update_tracking()
	if(!can_follow(tracking_target))
		if(current_user)
			to_chat(current_user, span_warning("Target is no longer available for camera tracking."))
		stop_tracking()
		return
	tracking_camera_move = TRUE
	eyeobj.setLoc(get_turf(tracking_target))
	tracking_camera_move = FALSE

/obj/machinery/computer/camera_advanced/manager/proc/tracking_eye_moved()
	SIGNAL_HANDLER
	if(!tracking_camera_move)
		stop_tracking()

/obj/machinery/computer/camera_advanced/manager/proc/tracked_target_deleted()
	SIGNAL_HANDLER
	stop_tracking()

/obj/machinery/computer/camera_advanced/manager/proc/stop_tracking()
	if(tracking_target)
		UnregisterSignal(tracking_target, COMSIG_PARENT_QDELETING)
	if(eyeobj)
		UnregisterSignal(eyeobj, COMSIG_MOVABLE_MOVED)
	QDEL_NULL(tracking_detector)
	tracking_target = null

/datum/manager_camera_menu
	var/obj/machinery/computer/camera_advanced/manager/console

/datum/manager_camera_menu/New(obj/machinery/computer/camera_advanced/manager/new_console)
	. = ..()
	console = new_console

/datum/manager_camera_menu/Destroy()
	SStgui.close_uis(src)
	console = null
	return ..()

/datum/manager_camera_menu/proc/is_active(mob/user)
	return !QDELETED(console) && !QDELETED(user) && user.stat == CONSCIOUS && \
		console.current_user == user && console.eyeobj && console.eyeobj.eye_user == user && \
		user.remote_control == console.eyeobj

/datum/manager_camera_menu/ui_state(mob/user)
	return GLOB.always_state

/datum/manager_camera_menu/ui_status(mob/user, datum/ui_state/state)
	return is_active(user) ? UI_INTERACTIVE : UI_CLOSE

/datum/manager_camera_menu/ui_interact(mob/user, datum/tgui/ui)
	if(!is_active(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "Orbit")
		ui.open()

/datum/manager_camera_menu/proc/can_list(mob/living/target, mob/user)
	if(!istype(target) || QDELETED(target) || !isturf(target.loc))
		return FALSE
	if(target.client?.holder?.fakekey || target.alpha == 0 || target.invisibility > SEE_INVISIBLE_LIVING)
		return FALSE
	if(!target.mind && !target.ckey && !isbot(target) && !ismegafauna(target) && !isabnormalitymob(target))
		return FALSE
	if(SEND_SIGNAL(target, COMSIG_LIVING_CAN_TRACK, list(user)) & COMPONENT_CANT_TRACK)
		return FALSE
	var/turf/target_turf = target.loc
	if(length(console.z_lock) && !(target_turf.z in console.z_lock))
		return FALSE
	if(GetCoreSuppression(/datum/suppression/information))
		return FALSE
	return GLOB.cameranet.checkTurfVis(target_turf)

/datum/manager_camera_menu/ui_data(mob/user)
	var/list/data = list(
		"manager_mode" = TRUE,
		"abnormalities" = list(),
		"alive" = list(),
		"dead" = list(),
		"npcs" = list(),
		"testrange" = list(),
	)
	if(!is_active(user))
		return data

	var/show_containment = !!GetFacilityUpgradeValue(UPGRADE_ARCHITECT_1)
	data["show_containment"] = show_containment
	var/list/testrange_mobs = SStestrange.test_range_living_threats + SStestrange.test_range_agents
	var/list/used_names = list()
	for(var/mob/living/target as anything in GLOB.mob_living_list)
		if(!can_list(target, user))
			continue
		var/base_name = target.get_visible_name()
		var/display_name = base_name
		var/name_number = 1
		while(display_name in used_names)
			display_name = "[base_name] ([++name_number])"
		used_names[display_name] = TRUE
		var/list/entry = list("name" = display_name, "ref" = REF(target))
		if(isabnormalitymob(target))
			var/mob/living/simple_animal/hostile/abnormality/abno = target
			entry["is_abnormality"] = TRUE
			if(show_containment)
				entry["is_contained"] = abno.IsContained()
		var/category
		if(target in testrange_mobs)
			category = "testrange"
		else if(isabnormalitymob(target))
			var/mob/living/simple_animal/hostile/abnormality/abno = target
			if(abno.can_spawn)
				category = "abnormalities"
			else
				category = "npcs"
		else if(target.stat == DEAD)
			category = "dead"
		else if(!target.mind)
			category = "npcs"
		else
			category = "alive"
		var/list/category_entries = data[category]
		category_entries += list(entry)
	return data

/datum/manager_camera_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(. || !is_active(usr))
		return
	switch(action)
		if("refresh")
			SStgui.update_uis(src)
			return TRUE
		if("orbit")
			var/mob/living/target = locate(params["ref"])
			focus_target(usr, target)
			return TRUE

/datum/manager_camera_menu/proc/focus_target(mob/user, mob/living/target)
	if(!is_active(user) || !(target in GLOB.mob_living_list) || !can_list(target, user))
		to_chat(user, span_warning("That target is no longer visible on camera."))
		return FALSE
	if(console.can_follow(target))
		return console.MobTracking(target)
	console.stop_tracking()
	console.eyeobj.setLoc(get_turf(target))
	to_chat(user, span_notice("Camera moved to [target.get_visible_name()]. This target cannot be followed."))
	return TRUE

/datum/action/innate/manager_camera_list
	name = "Camera Directory"
	desc = "View camera-visible personnel and abnormalities and track them where possible."
	icon_icon = 'icons/mob/actions/actions_silicon.dmi'
	button_icon_state = "camera_jump"

/datum/action/innate/manager_camera_list/Activate()
	var/obj/machinery/computer/camera_advanced/manager/console = target
	if(!istype(console) || !console.camera_menu?.is_active(owner))
		return
	console.camera_menu.ui_interact(owner)

/datum/manager_camera_menu/overview/ui_interact(mob/user, datum/tgui/ui)
	if(!is_active(user))
		return
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ManagerOverview")
		ui.open()

/// The console may be outside camera coverage even when its cell is visible.
/datum/manager_camera_menu/overview/proc/camera_turf(datum/abnormality/abno)
	for(var/atom/location as anything in list(abno.console, abno.camera))
		if(QDELETED(location))
			continue
		var/turf/destination = get_turf(location)
		if(!destination || (length(console.z_lock) && !(destination.z in console.z_lock)))
			continue
		if(GLOB.cameranet.checkTurfVis(destination))
			return destination

/datum/manager_camera_menu/overview/ui_data(mob/user)
	var/list/data = list("meltdowns" = list())
	if(!is_active(user))
		return data

	data["available_pe"] = SSlobotomy_corp.available_box
	data["quota_progress"] = SSlobotomy_corp.available_box + SSlobotomy_corp.goal_boxes
	data["quota_goal"] = SSlobotomy_corp.box_goal
	data["quota_reached"] = SSlobotomy_corp.goal_reached
	data["qliphoth_meter"] = SSlobotomy_corp.qliphoth_meter
	data["qliphoth_max"] = SSlobotomy_corp.qliphoth_max
	if(SSlobotomy_corp.next_ordeal && SSlobotomy_corp.qliphoth_state + 1 >= SSlobotomy_corp.next_ordeal_time)
		data["next_ordeal"] = SSlobotomy_corp.next_ordeal.name
		var/ordeal_level = SSlobotomy_corp.next_ordeal.level
		if(!SSlobotomy_corp.BlitzActive() && ordeal_level > 0 && ordeal_level <= length(SSlobotomy_corp.ordeal_timelock))
			data["ordeal_timelocked"] = SSlobotomy_corp.ordeal_timelock[ordeal_level] > ROUNDTIME

	if(!SSabnormality_queue.rooms_start)
		data["extraction_status"] = "Unavailable"
	else if(!length(GLOB.abnormality_room_spawners))
		data["extraction_status"] = "No empty containment cells"
	else if(!ispath(SSabnormality_queue.queued_abnormality))
		data["extraction_status"] = "Awaiting selection"
	else if(SSabnormality_queue.next_abno_spawn == INFINITY)
		data["extraction_status"] = "Preparing"
	else
		data["extraction_status"] = "Scheduled"
		data["extraction_seconds"] = max(0, ceil((SSabnormality_queue.next_abno_spawn - world.time) / 10))

	var/list/meltdowns = data["meltdowns"]
	for(var/datum/abnormality/abno as anything in SSlobotomy_corp.all_abnormality_datums)
		var/obj/machinery/computer/abnormality/work_console = abno.console
		if(QDELETED(work_console) || !work_console.meltdown || work_console.datum_reference != abno)
			continue
		var/list/entry = list(
			"id" = REF(work_console),
			"name" = abno.current ? abno.GetName() : "Unknown abnormality",
			"paused" = !!(work_console.machine_stat & (NOPOWER | BROKEN)) || !(work_console.datum_flags & DF_ISPROCESSING),
		)
		if(!entry["paused"])
			entry["seconds"] = max(0, ceil(work_console.meltdown_time * SSmachines.wait / 10))
		if(camera_turf(abno))
			entry["ref"] = REF(abno)
		meltdowns += list(entry)
	return data

/datum/manager_camera_menu/overview/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	if(action != "jump")
		return
	. = ..()
	if(. || !is_active(usr))
		return
	var/datum/abnormality/abno = locate(params["ref"])
	jump_to_meltdown(usr, abno)
	return TRUE

/datum/manager_camera_menu/overview/proc/jump_to_meltdown(mob/user, datum/abnormality/abno)
	if(!is_active(user))
		return FALSE
	if(!(abno in SSlobotomy_corp.all_abnormality_datums) || QDELETED(abno.console) || \
		!abno.console.meltdown || abno.console.datum_reference != abno)
		to_chat(user, span_warning("That meltdown is no longer active."))
		return FALSE
	var/turf/destination = camera_turf(abno)
	if(!destination)
		to_chat(user, span_warning("That containment cell is no longer visible on camera."))
		return FALSE
	if(console.eyeobj.orbiting)
		console.eyeobj.orbiting.end_orbit(console.eyeobj)
	console.stop_tracking()
	console.eyeobj.setLoc(destination)
	return TRUE

/datum/action/innate/manager_overview
	name = "Facility Overview"
	desc = "View facility progress, extraction status, and active meltdowns."
	icon_icon = 'icons/obj/ordeal_monitor.dmi'
	button_icon_state = "ordeal_monitor"

/datum/action/innate/manager_overview/Activate()
	var/obj/machinery/computer/camera_advanced/manager/console = target
	if(!istype(console) || !console.overview_menu?.is_active(owner))
		return
	var/datum/tgui/open_ui = SStgui.get_open_ui(owner, console.overview_menu)
	if(open_ui)
		open_ui.close()
		return
	console.overview_menu.ui_interact(owner)

	/*----------\
	|Action Code|
	\----------*/
/datum/action/innate/cyclemanagerbullet
	name = "HP-N bullet"
	desc = "These bullets speed up the recovery of an employee."
	icon_icon = 'icons/obj/manager_bullets.dmi'
	button_icon_state = "green"

/datum/action/innate/cyclemanagerbullet/Activate()
	var/list/bullets = list()
	var/list/display_bullets = list()
	var/obj/machinery/computer/camera_advanced/manager/console = target
	for(var/i = 1 to console.bullet_types.len)
		// Missing upgrade!
		if(!GetFacilityUpgradeValue(console.bullet_types[i]["name"]))
			continue
		bullets[console.bullet_types[i]["name"]] = i
		var/image/bullet_image = image(icon = 'icons/obj/manager_bullets.dmi', icon_state = console.bullet_types[i]["icon_state"])
		display_bullets += list(console.bullet_types[i]["name"] = bullet_image)
	var/chosen_bullet = show_radial_menu(owner, owner.remote_control, display_bullets, radius = 38, require_near = FALSE)
	chosen_bullet = bullets[chosen_bullet]
	if(QDELETED(src) || QDELETED(target) || QDELETED(owner) || !chosen_bullet)
		return FALSE

	to_chat(owner, span_notice("[console.bullet_types[chosen_bullet]["name"]] bullet selected."))
	name = "[console.bullet_types[chosen_bullet]["name"]] bullet"
	desc = console.bullet_types[chosen_bullet]["desc"]
	button_icon_state = console.bullet_types[chosen_bullet]["icon_state"]
	console.bullet_type = chosen_bullet
	UpdateButtonIcon()
	playsound(get_turf(target), 'sound/weapons/kenetic_reload.ogg', 15, TRUE)

/datum/action/innate/firemanagerbullet
	name = "Fire Initialized Bullet"
	desc = "Hotkey = Ctrl + Click"
	icon_icon = 'icons/mob/actions/actions_spells.dmi'
	button_icon_state = "projectile"

/datum/action/innate/firemanagerbullet/Activate()
	if(!target || !isliving(owner))
		return
	var/mob/living/carbon/human/C = owner
	var/turf/T = get_turf(C.remote_control)
	var/obj/machinery/computer/camera_advanced/manager/X = target
	var/list/valid_targets = list()
	for(var/mob/living/L in T)
		if(L.stat == DEAD)
			continue
		if(!ishuman(L) && !ishostile(L))
			continue
		valid_targets += L
	if(!LAZYLEN(valid_targets))
		to_chat(C, span_warning("No valid targets found!"))
		return FALSE
	return X.OnHotkeyClick(C, pick(valid_targets))

/datum/action/innate/cyclecommand
	name = "Cycle Command"
	desc = "Welfare apologizes for any complications with the technology."
	icon_icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	button_icon_state = "Move_here_wagie"
	var/button_icon1 = "Move_here_wagie"
	var/button_icon2 = "Watch_out_wagie"
	var/button_icon3 = "Guard_this_wagie"
	var/button_icon4 = "Heal_this_wagie"
	var/button_icon5 = "Fight_this_wagie1"
	var/button_icon6 = "Fight_this_wagie2"

/datum/action/innate/cyclecommand/Activate()
	var/obj/machinery/computer/camera_advanced/manager/X = target
	switch(X.command_type)
		if(0) //if 0 change to 1
			to_chat(owner, span_notice("MOVE IMAGE INITIALIZED."))
			button_icon_state = button_icon1
			X.AlterCommandType(1)
		if(1)
			to_chat(owner, span_notice("WARN IMAGE INITIALIZED."))
			button_icon_state = button_icon2
			X.AlterCommandType(1)
		if(2)
			to_chat(owner, span_notice("GAURD IMAGE INITIALIZED."))
			button_icon_state = button_icon3
			X.AlterCommandType(1)
		if(3)
			to_chat(owner, span_notice("HEAL IMAGE INITIALIZED."))
			button_icon_state = button_icon4
			X.AlterCommandType(1)
		if(4)
			to_chat(owner, span_notice("FIGHT_LIGHT IMAGE INITIALIZED."))
			button_icon_state = button_icon5
			X.AlterCommandType(1)
		if(5)
			to_chat(owner, span_notice("FIGHT_HEAVY IMAGE INITIALIZED."))
			button_icon_state = button_icon6
			X.AlterCommandType(1)
		else
			X.AlterCommandType(-5)
			to_chat(owner, span_notice("MOVE IMAGE INITIALIZED."))
			button_icon_state = button_icon1
	UpdateButtonIcon()

/datum/action/innate/managercommand
	name = "Deploy Command"
	desc = "Hotkey = Alt + Click"
	icon_icon = 'icons/mob/actions/actions_items.dmi'
	button_icon_state = "deploy_box"

/datum/action/innate/managercommand/Activate()
	if(!target || !isliving(owner))
		return
	var/mob/living/C = owner
	var/mob/camera/ai_eye/remote/xenobio/E = C.remote_control
	var/obj/machinery/computer/camera_advanced/manager/X = E.origin
	var/cooldown = X.command_cooldown
	if(cooldown <= world.time)
		X.OnAltClick(C, get_turf(E))

//////////////
// Unlockables
//////////////

// Records core reward
/datum/action/innate/swap_cells
	name = "Swap Abnormality Cells"
	desc = "Hotkey = Ctrl + Shift + Click"
	icon_icon = 'icons/mob/actions/actions_items.dmi'
	button_icon_state = "vortex_ff_off"
	/// Currently selected abnormality; Next activation will do the swap
	var/datum/abnormality/selected_abno = null

/datum/action/innate/swap_cells/Activate(mob/living/simple_animal/hostile/abnormality/A = null)
	if(isnull(A))
		A = locate() in get_turf(owner.remote_control)

	if(!istype(A) || !istype(A.datum_reference) || !A.IsContained())
		to_chat(owner, span_warning("The target must be an abnormality within your containment zone!"))
		return

	if(!selected_abno)
		selected_abno = A.datum_reference
		to_chat(owner, span_notice("[A.datum_reference.name] selected as first argument for a cell swap. Activate on a second abnormality to perform."))
		return

	if(!selected_abno.SwapPlaceWith(A.datum_reference))
		to_chat(owner, span_danger("Cell swap failed! Both arguments have been reset."))
		selected_abno = null
		return
	to_chat(owner, span_notice("Cell swap between <b>[selected_abno.name] and [A.datum_reference.name]</b> was successful! Arguments reset."))
	selected_abno = null
	playsound(get_turf(target), 'sound/machines/terminal_success.ogg', 10, TRUE)

// Temp Effects

/obj/effect/temp_visual/commandMove
	icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	icon_state = "Move_here_wagie"
	duration = 150 		//15 Seconds

/obj/effect/temp_visual/commandWarn
	icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	icon_state = "Watch_out_wagie"
	duration = 150

/obj/effect/temp_visual/commandGaurd
	icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	icon_state = "Guard_this_wagie"
	duration = 150

/obj/effect/temp_visual/commandHeal
	icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	icon_state = "Heal_this_wagie"
	duration = 150

/obj/effect/temp_visual/commandFightA
	icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	icon_state = "Fight_this_wagie1"
	duration = 150

/obj/effect/temp_visual/commandFightB
	icon = 'ModularLobotomy/_Lobotomyicons/lc13icons.dmi'
	icon_state = "Fight_this_wagie2"
	duration = 150

/turf/open/AltClick(mob/user)
	SEND_SIGNAL(user, COMSIG_XENO_TURF_CLICK_ALT, src)
	..()

#undef HP_BULLET
#undef SP_BULLET
#undef RED_BULLET
#undef WHITE_BULLET
#undef BLACK_BULLET
#undef PALE_BULLET
#undef YELLOW_BULLET

//Manager Camera Tracking Code
/datum/action/innate/manager_track
	name = "Follow Creature"
	desc = "Track a creature."
	icon_icon = 'icons/mob/actions/actions_items.dmi'
	button_icon_state = "meson"

/datum/action/innate/manager_track/Activate()
	var/obj/machinery/computer/camera_advanced/manager/console = target
	if(!istype(console) || !console.camera_menu?.is_active(owner))
		return
	var/list/targets = console.TrackableCreatures()
	if(!length(targets))
		to_chat(owner, span_warning("There are no creatures available to follow."))
		return
	var/target_name = input(owner, "Choose who you want to track", "Tracking") as null|anything in targets
	if(target_name && console.camera_menu?.is_active(owner))
		console.MobTracking(targets[target_name])

//TODO:
// Due to the sephirah console being a weaker form of manager console
// it would of been smarter to make manager a subtype of manager that had only the command
// feature. But due to that requiring mappers to replace the manager console with a new manager console
// it was safer to make this downgraded form.

/obj/machinery/computer/camera_advanced/manager/sephirah //crude and lazy but i think it may work.
	name = "sephirah camera console"
	icon_screen = "camera2"
	ammo = 0

/obj/machinery/computer/camera_advanced/manager/sephirah/Initialize(mapload)
	. = ..()
	UnregisterSignal(SSdcs, COMSIG_GLOB_MELTDOWN_START) //unsure if this is the most effective way of doing it.

/obj/machinery/computer/camera_advanced/manager/sephirah/GrantActions(mob/living/carbon/user)
	if(off_action)
		off_action.target = user
		off_action.Grant(user)
		actions += off_action

	if(jump_action)
		jump_action.target = user
		jump_action.Grant(user)
		actions += jump_action
	//replaces proc from camera_advance origin.

	if(cyclecommand)
		cyclecommand.target = src
		cyclecommand.Grant(user)
		actions += cyclecommand

	if(command)
		command.target = src
		command.Grant(user)
		actions += command

	if(follow)
		follow.target = src
		follow.Grant(user)
		actions += follow

	RegisterSignal(user, COMSIG_XENO_TURF_CLICK_ALT, PROC_REF(OnAltClick))
	RegisterSignal(user, COMSIG_MOB_SHIFTCLICKON, PROC_REF(ManagerExaminate))

/obj/machinery/computer/camera_advanced/manager/sephirah/ClickedEmployee()
	return

/obj/machinery/computer/camera_advanced/manager/sephirah/RechargeMeltdown()
	return

#undef MANAGER_HP_BULLET
#undef MANAGER_SP_BULLET
#undef MANAGER_RED_BULLET
#undef MANAGER_WHITE_BULLET
#undef MANAGER_BLACK_BULLET
#undef MANAGER_PALE_BULLET
#undef MANAGER_YELLOW_BULLET
#undef MANAGER_DUAL_BULLET
#undef MANAGER_QUAD_BULLET
#undef MANAGER_KILL_BULLET

/obj/machinery/computer/camera_advanced/manager/representative
	name = "representative camera console"
	desc = "A computer used for remotely monitoring a facility."
	icon_screen = "camera1"
	icon_keyboard = "security_key"
	light_color = COLOR_SOFT_RED
	ammo = 0

/obj/machinery/computer/camera_advanced/manager/representative/Initialize(mapload)
	. = ..()
	UnregisterSignal(SSdcs, COMSIG_GLOB_MELTDOWN_START) //unsure if this is the most effective way of doing it.

/obj/machinery/computer/camera_advanced/manager/representative/GrantActions(mob/living/carbon/user)
	if(off_action)
		off_action.target = user
		off_action.Grant(user)
		actions += off_action

	if(jump_action)
		jump_action.target = user
		jump_action.Grant(user)
		actions += jump_action
	//replaces proc from camera_advance origin.

	if(cyclecommand)
		cyclecommand.target = src
		cyclecommand.Grant(user)
		actions += cyclecommand

	if(command)
		command.target = src
		command.Grant(user)
		actions += command

	if(follow)
		follow.target = src
		follow.Grant(user)
		actions += follow

	RegisterSignal(user, COMSIG_XENO_TURF_CLICK_ALT, PROC_REF(OnAltClick))
	RegisterSignal(user, COMSIG_MOB_SHIFTCLICKON, PROC_REF(RepExaminate))

/obj/machinery/computer/camera_advanced/manager/representative/ClickedEmployee()
	return

/obj/machinery/computer/camera_advanced/manager/representative/RechargeMeltdown()
	return

/obj/machinery/computer/camera_advanced/manager/representative/proc/RepExaminate(mob/living/user, atom/clicked_atom)
	user.examinate(clicked_atom) //maybe put more info on the agent/abno they examine if we want to be fancy later
