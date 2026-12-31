//EO Lock -- Making it a subtype saves on copypaste
/obj/item/extraction/key/lock
	name = "Qliphoth Locking Mechanism"
	desc = "Use on a fully understood abnormality's work console to prevent its Qliphoth Counter from decreasing."
	icon = 'ModularLobotomy/_Lobotomyicons/teguitems.dmi'
	icon_state = "lock"
	passed_variable = EXTRACTION_LOCK
	howtouse = "The lock protects one fully understood abnormality's Qliphoth Counter from decreasing. Requesting work removes it, even if the abnormality refuses. It cannot prevent breaches that bypass the counter."
	itemname = "Lock"

/obj/item/extraction/key/lock/update_icon()
	if(!archived_console)
		icon_state = "lock"
		return
	icon_state = "lock_active"
