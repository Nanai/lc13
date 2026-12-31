GLOBAL_LIST_EMPTY(classed_up)

/proc/apply_agent_class_modifiers(mob/living/carbon/human/user, agent_class)
	switch(agent_class)
		if("Defensive")
			user.adjust_attribute_bonus(TEMPERANCE_ATTRIBUTE, -10)
		if("Healing")
			user.adjust_attribute_bonus(JUSTICE_ATTRIBUTE, -10)
		if("Ranged")
			ADD_TRAIT(user, TRAIT_WEAK_MELEE, JOB_TRAIT)
			ADD_TRAIT(user, TRAIT_BETTER_GUNS, JOB_TRAIT)
		if("Skirmisher")
			user.adjust_attribute_bonus(FORTITUDE_ATTRIBUTE, -25)
			user.adjust_attribute_bonus(PRUDENCE_ATTRIBUTE, -25)
		if("Artificer")
			user.adjust_attribute_bonus(JUSTICE_ATTRIBUTE, -5)
		if("Intelligence")
			user.adjust_attribute_bonus(JUSTICE_ATTRIBUTE, -20)
			var/datum/atom_hud/medsensor = GLOB.huds[DATA_HUD_MEDICAL_ADVANCED]
			medsensor.add_hud_to(user)
		if("Officer")
			user.adjust_attribute_bonus(FORTITUDE_ATTRIBUTE, -10)
			user.adjust_attribute_bonus(PRUDENCE_ATTRIBUTE, -10)

/obj/item/class_chooser
	name = "L-Corp agent class chooser accelerator"
	desc = "A device used to choose your agent class."
	icon = 'icons/obj/device.dmi'
	icon_state = "nanite_comm_remote"

/obj/item/class_chooser/Initialize()
	. = ..()
	//YOu got 60 seconds to pick one, liberal
	QDEL_IN(src, 60 SECONDS)	//You MUST pick within 60 seconds

/obj/item/class_chooser/attack_self(mob/living/carbon/human/user)
	//Let you pick your agent class
	var/list/can_class = list(
		//Only Agents specifically and Dept Captains get this.
		//Might be good for Interns to not have this option - Endermage, I think it would be good to let interns use it, as it would be pretty confusing on why everyone else is getting these cool skills.
		//Captains belong to the "Command" Class
			"Agent",
			"Department Captain",
			)

	if(!(user?.mind?.assigned_role in can_class))
		return ..()

	if(user in GLOB.classed_up)
		to_chat(user, span_notice("You already have a class."))
		return

	GLOB.classed_up |= user
	var/datum/mind/selecting_mind = user.mind

	var/list/classes = list(	//Classes that are JRPG Classes
			"Defensive",
			"Healing",
			"Ranged",
			"Skirmisher",
			)

	var/list/rare = list(	//Classes that are "Weird Shit"
			"Artificer",
			"Intelligence",
			"Officer"
			)

	var/list/available_classes = list(
			"Standard",
			//"Random",			Currently bugged
			)

	for(var/i in 1 to 2)		//You should only get to pick 1-3 of these.
		available_classes += pick_n_take(classes)
	available_classes += pick_n_take(rare)	//One rare class

	qdel(src)//Delete it here so you can't re-roll your class.

	var/choice = input(user, "Which Agent class will you choose?", "Select a class") as null|anything in available_classes
	if(user.mind != selecting_mind || selecting_mind.current != user)
		return
	if(!choice || !user.canUseTopic(get_turf(user), BE_CLOSE, FALSE, NO_TK))
		selecting_mind.agent_class = "Standard"
		to_chat(user, span_notice("You decide to choose the 'Standard' class."))
		return

	classes-= "Random"
	if(choice == "Random")
		choice = pick(classes)

	selecting_mind.agent_class = choice
	apply_agent_class_modifiers(user, choice)
	switch(choice)


	//Standard Classes
		if("Defensive")
			to_chat(user, span_greenannounce("You have chosen the Defensive Agent class. In exchange for -10 Work rate and speed, you get 2 Defensive skills."))
			var/datum/action/G = new /datum/action/cooldown/hunkerdown_agent
			G.Grant(user)
			G = new /datum/action/cooldown/parry
			G.Grant(user)

		if("Healing")
			to_chat(user, span_greenannounce("You have chosen the Healing Agent class. In exchange for -10 melee damage and movement speed, you get 2 Healing skills."))
			var/datum/action/G = new /datum/action/cooldown/agent_healing
			G.Grant(user)
			G = new /datum/action/cooldown/agent_soothing
			G.Grant(user)

		if("Ranged")
			to_chat(user, span_greenannounce("You have chosen the Ranged Agent class. In exchange for 20% slower melee, you get a movement skill, a gun skill, and all guns scale justice 50%."))
			var/datum/action/G = new /datum/action/cooldown/agent_smokedash
			G.Grant(user)
			G = new /datum/action/cooldown/autoloader
			G.Grant(user)

		if("Skirmisher")
			to_chat(user, span_greenannounce("You have chosen the Skirmisher Agent class. In exchange for 25 lower HP and SP, you get 3 skills to increase movement speed."))
			var/datum/action/G = new /datum/action/cooldown/dash/agent
			G.Grant(user)
			G = new /datum/action/cooldown/blitz
			G.Grant(user)
			G = new /datum/action/cooldown/assault_agent
			G.Grant(user)



	//Weird shit
		if("Artificer")
			to_chat(user, span_greenannounce("You have chosen the Artificer Agent class. In exchange for -5 attack damage and movespeed, you get the ability to recharge all tools on your person."))
			var/datum/action/G = new /datum/action/cooldown/charge
			G.Grant(user)

		if("Intelligence")
			to_chat(user, span_greenannounce("You have chosen the Intelligence Agent class. In exchange for -20 attack damage and movespeed, you get the ability to see all Health bars."))
		if("Officer")
			to_chat(user, span_greenannounce("You have chosen the Officer Agent class. In exchange for -10 HP/SP, you get the ability to give agents around you major buffs."))
			var/datum/action/G = new /datum/action/cooldown/warbanner/captain
			G.Grant(user)

			G = new /datum/action/cooldown/warcry/captain
			G.Grant(user)


	return ..()
