/obj/item/extraction/equipment_monitor
	name = "E.G.O. equipment monitor"
	desc = "A portable monitor that tracks the E.G.O. carried by living employees with active suit sensors."
	icon = 'icons/obj/device.dmi'
	icon_state = "equipmentmonitor"
	inhand_icon_state = "electronic"
	lefthand_file = 'icons/mob/inhands/misc/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/misc/devices_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	var/list/cached_data
	var/next_refresh = 0
	var/static/list/icon_cache = list()

/obj/item/extraction/equipment_monitor/tool_checks(mob/user)
	return TRUE

/obj/item/extraction/equipment_monitor/tool_action(mob/user)
	ui_interact(user)

/obj/item/extraction/equipment_monitor/ui_state(mob/user)
	return GLOB.inventory_state

/obj/item/extraction/equipment_monitor/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "ExtractionEquipmentMonitor", name)
		ui.open()
	ui.set_autoupdate(TRUE)

/obj/item/extraction/equipment_monitor/ui_data(mob/user)
	if(!cached_data || world.time >= next_refresh)
		cached_data = BuildMonitorData()
		next_refresh = world.time + 2 SECONDS
	return cached_data

/obj/item/extraction/equipment_monitor/proc/CanMonitor(mob/living/carbon/human/employee)
	if(!istype(employee) || employee.stat == DEAD || !(employee in GLOB.player_list))
		return FALSE
	var/obj/item/clothing/under/uniform = employee.w_uniform
	return uniform && uniform.has_sensor > 0 && uniform.sensor_mode >= SENSOR_LIVING

// Do not descend into another mob that happens to be inside the employee.
/obj/item/extraction/equipment_monitor/proc/CollectGear(mob/living/carbon/human/employee)
	var/list/pending = list(employee)
	var/list/armor = list()
	var/list/weapons = list()
	for(var/i = 1, i <= length(pending), i++)
		var/atom/container = pending[i]
		for(var/atom/movable/content in container.contents)
			if(ismob(content))
				continue
			pending += content
			if(istype(content, /obj/item/clothing/suit/armor/ego_gear))
				armor += content
			else if(istype(content, /obj/item/ego_weapon))
				weapons += content
	return armor + weapons

/obj/item/extraction/equipment_monitor/proc/GetIconKey(obj/item/item, list/icons)
	var/key = "[item.icon]|[item.icon_state]"
	if(!icon_cache[key])
		var/icon/item_icon = icon(item.icon, item.icon_state, SOUTH, 1)
		icon_cache[key] = icon2base64(item_icon)
		qdel(item_icon)
	icons[key] = icon_cache[key]
	return key

/obj/item/extraction/equipment_monitor/proc/GetGearData(obj/item/item, list/icons)
	var/list/data = list(
		"ref" = REF(item),
		"name" = item.name,
		"icon" = GetIconKey(item, icons),
		"description" = item.desc,
	)
	if(istype(item, /obj/item/clothing/suit/armor/ego_gear))
		var/obj/item/clothing/suit/armor/ego_gear/suit = item
		data["category"] = "Armor"
		data["slowdown"] = suit.slowdown
		data["effects"] = suit.GetMonitorEffects()
		var/list/ratings = list()
		for(var/damage_type in list(RED_DAMAGE, WHITE_DAMAGE, BLACK_DAMAGE, PALE_DAMAGE))
			var/rating_type = damage_type
			if(GLOB.damage_type_shuffler?.is_enabled)
				rating_type = GLOB.damage_type_shuffler.mapping_defense[damage_type]
			var/protection_class = armor_to_protection_class(suit.armor.getRating(rating_type))
			ratings[damage_type] = isnull(protection_class) ? "0" : protection_class
		data["ratings"] = ratings
		if(istype(suit, /obj/item/clothing/suit/armor/ego_gear/realization))
			var/obj/item/clothing/suit/armor/ego_gear/realization/realized = suit
			if(realized.realized_ability)
				data["ability_name"] = realized.realized_ability.name
				data["ability_desc"] = realized.realized_ability.desc
			if(realized.assimilation_ability)
				data["assimilation_name"] = realized.assimilation_ability.name
				data["assimilation_desc"] = realized.assimilation_ability.desc
	else if(istype(item, /obj/item/ego_weapon))
		var/obj/item/ego_weapon/weapon = item
		data["category"] = "Weapon"
		data["special"] = weapon.special
		data["melee_damage"] = weapon.force * weapon.force_multiplier
		data["melee_type"] = GetDamageType(weapon.damtype)
		data["attack_speed"] = weapon.attack_speed
		if(istype(weapon, /obj/item/ego_weapon/ranged))
			var/obj/item/ego_weapon/ranged/gun = weapon
			var/obj/projectile/projectile_type = gun.alternate_selected ? gun.alternate_projectile_path : gun.projectile_path
			data["ranged"] = TRUE
			if(ispath(projectile_type, /obj/projectile))
				data["projectile_damage"] = initial(projectile_type.damage) * gun.GetProjectileDamageMultiplier()
				data["projectile_type"] = GetDamageType(initial(projectile_type.damage_type))
				data["pellets"] = gun.alternate_selected ? gun.alternate_pellets : gun.pellets
			data["fire_delay"] = gun.fire_delay
			data["autofire"] = gun.autofire
			data["fire_mode"] = gun.alternate_selected ? gun.alternate_fire_name : "Standard"
	return data

/obj/item/extraction/equipment_monitor/proc/GetDamageType(damage_type)
	if(GLOB.damage_type_shuffler?.is_enabled && IsColorDamageType(damage_type))
		return GLOB.damage_type_shuffler.mapping_offense[damage_type]
	return damage_type

/obj/item/extraction/equipment_monitor/proc/BuildMonitorData()
	var/list/employees = list()
	var/list/icons = list()
	for(var/mob/living/carbon/human/employee in GLOB.player_list)
		if(!CanMonitor(employee))
			continue
		var/list/gear = list()
		for(var/obj/item/item in CollectGear(employee))
			gear += list(GetGearData(item, icons))
		employees += list(list(
			"ref" = REF(employee),
			"name" = employee.name,
			"unconscious" = employee.stat == UNCONSCIOUS,
			"attributes" = list(
				"fortitude" = get_attribute_level(employee, FORTITUDE_ATTRIBUTE),
				"prudence" = get_attribute_level(employee, PRUDENCE_ATTRIBUTE),
				"temperance" = get_attribute_level(employee, TEMPERANCE_ATTRIBUTE),
				"justice" = get_attribute_level(employee, JUSTICE_ATTRIBUTE),
			),
			"gear" = gear,
		))
	return list("employees" = employees, "icons" = icons)
