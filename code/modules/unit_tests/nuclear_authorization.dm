/datum/unit_test/nuclear_authorization_breach_filter/Run()
	var/mob/living/simple_animal/hostile/abnormality/abno = allocate(/mob/living/simple_animal/hostile/abnormality)
	abno.core_enabled = FALSE
	var/list/breaches = list(abno)
	TEST_ASSERT(!is_station_level(abno.z), "The test area must not be a station level")
	TEST_ASSERT(!SSbackground_music.has_aleph_breach(list(), breaches, TRUE), "Off-station breaches must not authorize a bomb")
	TEST_ASSERT_EQUAL(length(breaches), 1, "Filtering off-station breaches must not remove them from music tracking")
	TEST_ASSERT(SSbackground_music.has_aleph_breach(list(), breaches), "Music must still detect off-station breaches")
	abno.stat = DEAD
	TEST_ASSERT(!SSbackground_music.has_aleph_breach(list(), breaches, TRUE), "Dead abnormalities must not authorize a bomb")
	TEST_ASSERT_EQUAL(length(breaches), 0, "Dead abnormalities should be removed from tracking")

/datum/abnormality/nuclear_authorization_test
	threat_level = ALEPH_LEVEL

/datum/abnormality/nuclear_authorization_test/New()
	return

/datum/abnormality/nuclear_authorization_test/Destroy()
	if(current)
		current.datum_reference = null
	return ..()

/datum/unit_test/nuclear_authorization_eligibility/Run()
	var/mob/living/carbon/human/manager = allocate(/mob/living/carbon/human)
	var/datum/mind/manager_mind = new("nuclear_authorization_manager")
	manager.mind = manager_mind
	manager_mind.assigned_role = "Manager"
	var/obj/machinery/computer/abnormality_auxiliary/console = allocate(/obj/machinery/computer/abnormality_auxiliary, get_step(get_turf(manager), EAST))
	var/datum/abnormality/nuclear_authorization_test/abno = allocate(/datum/abnormality/nuclear_authorization_test)
	abno.current = allocate(/mob/living/simple_animal/hostile/abnormality)
	abno.current.core_enabled = FALSE
	abno.current.datum_reference = abno
	abno.current.status_flags &= ~GODMODE
	var/list/station_levels = SSmapping.levels_by_trait(ZTRAIT_STATION)
	TEST_ASSERT(length(station_levels), "The test requires a station level")
	TEST_ASSERT(!is_station_level(manager.z), "The Manager must be on a non-station level")
	var/turf/test_turf = get_turf(abno.current)
	var/turf/station_turf = locate(test_turf.x, test_turf.y, station_levels[1])
	abno.current.forceMove(station_turf)
	var/list/agents = list()
	var/list/minds = list()
	for(var/i in 1 to 6)
		var/mob/living/carbon/human/agent = allocate(/mob/living/carbon/human)
		var/datum/mind/agent_mind = new("nuclear_authorization_agent_[i]")
		agent.mind = agent_mind
		agent_mind.assigned_role = "Agent"
		agents += agent
		minds += agent_mind

	var/list/old_players = GLOB.player_list
	var/list/old_abnos = SSlobotomy_corp.all_abnormality_datums
	var/list/old_breaches = SSbackground_music.uncontained_breaches
	var/old_round_state = SSticker.current_state
	var/old_code = SSlobotomy_corp.nuclear_authorization_code
	GLOB.player_list = agents
	SSlobotomy_corp.all_abnormality_datums = list(abno)
	SSbackground_music.uncontained_breaches = list()
	SSticker.current_state = GAME_STATE_PLAYING
	SSlobotomy_corp.nuclear_authorization_code = null
	var/six_agents_allowed = console.can_request_nuclear_authorization(manager)
	var/mob/living/carbon/human/sixth = agents[6]
	sixth.stat = DEAD
	var/five_agents_allowed = console.can_request_nuclear_authorization(manager)
	abno.current.status_flags |= GODMODE
	var/contained_allowed = console.can_request_nuclear_authorization(manager)
	abno.current.status_flags &= ~GODMODE
	abno.current.stat = DEAD
	var/dead_abno_allowed = console.can_request_nuclear_authorization(manager)
	abno.current.stat = CONSCIOUS
	SSlobotomy_corp.nuclear_authorization_code = "12345"
	var/repeat_allowed = console.can_request_nuclear_authorization(manager)
	SSlobotomy_corp.nuclear_authorization_code = null
	manager_mind.assigned_role = "Agent"
	var/non_manager_allowed = console.can_request_nuclear_authorization(manager)
	GLOB.player_list = old_players
	SSlobotomy_corp.all_abnormality_datums = old_abnos
	SSbackground_music.uncontained_breaches = old_breaches
	SSticker.current_state = old_round_state
	SSlobotomy_corp.nuclear_authorization_code = old_code
	abno.current.forceMove(test_turf)
	manager.mind = null
	qdel(manager_mind)
	for(var/mob/living/carbon/human/agent as anything in agents)
		agent.mind = null
	QDEL_LIST(minds)
	TEST_ASSERT(!six_agents_allowed, "Six living agents must prevent authorization")
	TEST_ASSERT(five_agents_allowed, "A Manager off-station, five living agents, and a station ALEPH should allow authorization")
	TEST_ASSERT(!contained_allowed && !dead_abno_allowed, "Contained or dead ALEPHs must not allow authorization")
	TEST_ASSERT(!repeat_allowed && !non_manager_allowed, "Repeat requests and non-Managers must be rejected")

/obj/machinery/computer/abnormality_auxiliary/nuclear_authorization_test

/obj/machinery/computer/abnormality_auxiliary/nuclear_authorization_test/can_request_nuclear_authorization(mob/user)
	return !SSlobotomy_corp.nuclear_authorization_code

/datum/unit_test/nuclear_authorization_no_space/Run()
	var/turf/center = locate(round((run_loc_floor_bottom_left.x + run_loc_floor_top_right.x) / 2), round((run_loc_floor_bottom_left.y + run_loc_floor_top_right.y) / 2), run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, center)
	var/obj/machinery/computer/abnormality_auxiliary/console = allocate(/obj/machinery/computer/abnormality_auxiliary/nuclear_authorization_test, get_step(center, EAST))
	for(var/turf/open/floor/floor in view(3, user))
		var/obj/structure/blocker = allocate(/obj/structure, floor)
		blocker.density = TRUE
	var/old_code = SSlobotomy_corp.nuclear_authorization_code
	SSlobotomy_corp.nuclear_authorization_code = null
	var/request_succeeded = console.request_nuclear_authorization(user)
	var/code_after_request = SSlobotomy_corp.nuclear_authorization_code
	var/obj/item/disk/nuclear/disk = locate(/obj/item/disk/nuclear) in get_turf(console)
	SSlobotomy_corp.nuclear_authorization_code = old_code
	TEST_ASSERT(!request_succeeded && !code_after_request && !disk, "A request without clear space must not consume authorization or print a disk")

/datum/unit_test/nuclear_authorization_issuance/Run()
	var/turf/center = locate(round((run_loc_floor_bottom_left.x + run_loc_floor_top_right.x) / 2), round((run_loc_floor_bottom_left.y + run_loc_floor_top_right.y) / 2), run_loc_floor_bottom_left.z)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human, center)
	var/obj/machinery/computer/abnormality_auxiliary/console = allocate(/obj/machinery/computer/abnormality_auxiliary/nuclear_authorization_test, get_step(center, EAST))
	var/old_code = SSlobotomy_corp.nuclear_authorization_code
	SSlobotomy_corp.nuclear_authorization_code = null
	var/first_request = console.request_nuclear_authorization(user)
	var/issued_code = SSlobotomy_corp.nuclear_authorization_code
	var/obj/machinery/nuclearbomb/bomb = locate(/obj/machinery/nuclearbomb) in range(3, user)
	var/obj/item/disk/nuclear/disk = locate(/obj/item/disk/nuclear) in get_turf(console)
	var/bomb_code = bomb?.r_code
	var/disk_is_real = disk && !disk.fake
	var/second_request = console.request_nuclear_authorization(user)
	SSlobotomy_corp.nuclear_authorization_code = old_code
	qdel(bomb)
	qdel(disk)
	TEST_ASSERT(first_request, "The first eligible request should succeed")
	TEST_ASSERT(length(issued_code) == 5 && issued_code == bomb_code, "The console must retain the bomb's five-digit code")
	TEST_ASSERT(disk_is_real, "The console must print a real authentication disk")
	TEST_ASSERT(!second_request, "A second request must not issue another bomb")
