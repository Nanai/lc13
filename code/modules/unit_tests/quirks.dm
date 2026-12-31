/datum/unit_test/quirk_rebalance/Run()
	var/mob/living/carbon/human/fighter = allocate(/mob/living/carbon/human)
	fighter.adjust_attribute_level(JUSTICE_ATTRIBUTE, 20)
	fighter.adjust_attribute_level(TEMPERANCE_ATTRIBUTE, 20)
	fighter.add_quirk(/datum/quirk/ready_for_a_fight, TRUE)
	TEST_ASSERT_EQUAL(get_stat_bonus(fighter, JUSTICE_ATTRIBUTE, FALSE), 5, "Ready for a Fight should increase Power")
	TEST_ASSERT_EQUAL(get_stat_bonus(fighter, TEMPERANCE_ATTRIBUTE, FALSE), -5, "Ready for a Fight should decrease Work")
	TEST_ASSERT_EQUAL(get_attribute_level(fighter, JUSTICE_ATTRIBUTE), 20, "Ready for a Fight should not change Justice")
	TEST_ASSERT_EQUAL(get_attribute_level(fighter, TEMPERANCE_ATTRIBUTE), 20, "Ready for a Fight should not change Temperance")
	TEST_ASSERT_EQUAL(get_modified_attribute_level(fighter, JUSTICE_ATTRIBUTE), 25, "Power should use the same modifier as warnings")
	TEST_ASSERT_EQUAL(get_modified_attribute_level(fighter, TEMPERANCE_ATTRIBUTE), 15, "Work should use the same modifier as warnings")

	var/mob/living/carbon/human/worker = allocate(/mob/living/carbon/human)
	worker.adjust_attribute_level(JUSTICE_ATTRIBUTE, 20)
	worker.adjust_attribute_level(TEMPERANCE_ATTRIBUTE, 20)
	worker.add_quirk(/datum/quirk/staying_in_my_lane, TRUE)
	TEST_ASSERT_EQUAL(get_stat_bonus(worker, JUSTICE_ATTRIBUTE, FALSE), -5, "Staying in my Lane should decrease Power")
	TEST_ASSERT_EQUAL(get_stat_bonus(worker, TEMPERANCE_ATTRIBUTE, FALSE), 5, "Staying in my Lane should increase Work")
	TEST_ASSERT_EQUAL(get_attribute_level(worker, JUSTICE_ATTRIBUTE), 20, "Staying in my Lane should not change Justice")
	TEST_ASSERT_EQUAL(get_attribute_level(worker, TEMPERANCE_ATTRIBUTE), 20, "Staying in my Lane should not change Temperance")
	TEST_ASSERT_EQUAL(get_modified_attribute_level(worker, JUSTICE_ATTRIBUTE), 15, "Power should use the same modifier as warnings")
	TEST_ASSERT_EQUAL(get_modified_attribute_level(worker, TEMPERANCE_ATTRIBUTE), 25, "Work should use the same modifier as warnings")

	var/mob/living/carbon/human/black_resistant = allocate(/mob/living/carbon/human)
	var/black_before = black_resistant.physiology.black_mod
	var/pale_before = black_resistant.physiology.pale_mod
	black_resistant.add_quirk(/datum/quirk/this_is_this, TRUE)
	TEST_ASSERT(abs(black_resistant.physiology.black_mod - (black_before - 0.05)) < 0.001, "This Is This should decrease BLACK damage")
	TEST_ASSERT(abs(black_resistant.physiology.pale_mod - (pale_before + 0.1)) < 0.001, "This Is This should increase PALE damage")

	var/mob/living/carbon/human/pale_resistant = allocate(/mob/living/carbon/human)
	black_before = pale_resistant.physiology.black_mod
	pale_before = pale_resistant.physiology.pale_mod
	pale_resistant.add_quirk(/datum/quirk/genki, TRUE)
	TEST_ASSERT(abs(pale_resistant.physiology.pale_mod - (pale_before - 0.05)) < 0.001, "Genki should decrease PALE damage")
	TEST_ASSERT(abs(pale_resistant.physiology.black_mod - (black_before + 0.1)) < 0.001, "Genki should increase BLACK damage")

	var/datum/preferences/prefs = new()
	prefs.all_quirks = list("Ageusia", "Deaf", "Brawler", "Nerd", "Ready for a Fight", "Staying in my Lane", "Damage Resistant", "Prepared for Anything", "Nearsighted")
	var/list/removed = prefs.validate_quirks()
	TEST_ASSERT_EQUAL(removed.Join("|"), "Ageusia|Deaf|Nerd|Staying in my Lane|Prepared for Anything|Damage Resistant", "Invalid, conflicting, and unaffordable quirks should be removed")
	TEST_ASSERT_EQUAL(prefs.all_quirks.Join("|"), "Brawler|Ready for a Fight|Nearsighted", "Valid quirks should be retained in their original order")
	TEST_ASSERT_EQUAL(prefs.GetQuirkBalance(), 1, "Remaining choices should be affordable")

	prefs.all_quirks = list("Nearsighted", "Prepared for Anything", "Light Drinker")
	removed = prefs.validate_quirks()
	TEST_ASSERT_EQUAL(length(removed), 0, "A balanced setup should be preserved")
	qdel(prefs)

/datum/unit_test/smoker_sanity_recovery/Run()
	var/mob/living/carbon/human/smoker = allocate(/mob/living/carbon/human)
	var/datum/mind/smoker_mind = allocate(/datum/mind, "smoker_quirk_test")
	smoker_mind.transfer_to(smoker)
	smoker.add_quirk(/datum/quirk/junkie/smoker, TRUE)
	var/datum/quirk/junkie/smoker/quirk = locate() in smoker.roundstart_quirks
	TEST_ASSERT(quirk, "The Smoker quirk should be available")
	var/datum/preferences/prefs = new()
	prefs.all_quirks = list("Smoker")
	var/quirk_balance = prefs.GetQuirkBalance()
	qdel(prefs)
	TEST_ASSERT_EQUAL(quirk_balance, 0, "Smoker should be a neutral quirk")

	smoker.adjustSanityLoss(20)
	var/starting_loss = smoker.getSanityLoss()
	var/obj/item/clothing/mask/cigarette/cigarette = allocate(/obj/item/clothing/mask/cigarette)
	TEST_ASSERT(smoker.equip_to_slot_or_del(cigarette, ITEM_SLOT_MASK), "The smoker should be able to wear the cigarette")
	quirk.process(10)
	TEST_ASSERT_EQUAL(smoker.getSanityLoss(), starting_loss, "An unlit cigarette must not restore sanity")

	cigarette.lit = TRUE
	quirk.process(10)
	TEST_ASSERT(abs(smoker.getSanityLoss() - (starting_loss - 1)) < 0.001, "A lit cigarette should restore one sanity over ten seconds")
	var/loss_after_smoking = smoker.getSanityLoss()
	cigarette.reagents.clear_reagents()
	quirk.process(10)
	TEST_ASSERT_EQUAL(smoker.getSanityLoss(), loss_after_smoking, "An exhausted cigarette must not restore sanity")
	cigarette.reagents.add_reagent(/datum/reagent/drug/nicotine, 1)
	smoker.sanity_lost = TRUE
	quirk.process(10)
	smoker.sanity_lost = FALSE
	TEST_ASSERT_EQUAL(smoker.getSanityLoss(), loss_after_smoking, "Smoking must not recover a panicked agent")
	qdel(quirk)

/datum/unit_test/quirk_startup_persistence/Run()
	var/datum/preferences/saved = new()
	var/test_path = "data/quirk_test_[GUID()].sav"
	TEST_ASSERT(!fexists(test_path), "The temporary test save must not already exist")
	saved.path = test_path
	saved.all_quirks = list("Nearsighted", "Light Drinker", "Prepared for Anything", "Brawler")
	var/save_succeeded = saved.save_character()

	var/datum/preferences/loaded = new()
	loaded.path = test_path
	var/datum/preferences/reloaded = new()
	reloaded.path = test_path
	var/list/original_quirks = SSquirks.quirks
	var/list/original_points = SSquirks.quirk_points
	var/list/original_blacklist = SSquirks.quirk_blacklist
	var/list/original_hardcore = SSquirks.hardcore_quirks
	var/original_initialized = SSquirks.initialized
	SSquirks.quirks = list()
	SSquirks.quirk_points = list()
	SSquirks.quirk_blacklist = list()
	SSquirks.hardcore_quirks = list()
	SSquirks.initialized = FALSE
	spawn(1)
		SSquirks.quirks = original_quirks
		SSquirks.quirk_points = original_points
		SSquirks.quirk_blacklist = original_blacklist
		SSquirks.hardcore_quirks = original_hardcore
		SSquirks.initialized = TRUE
	var/load_succeeded = loaded.load_character()
	var/initialized_on_load = SSquirks.initialized
	var/list/loaded_quirks = loaded.all_quirks.Copy()
	SSquirks.quirks = original_quirks
	SSquirks.quirk_points = original_points
	SSquirks.quirk_blacklist = original_blacklist
	SSquirks.hardcore_quirks = original_hardcore
	SSquirks.initialized = original_initialized
	var/reload_succeeded = reloaded.load_character()
	var/list/reloaded_quirks = reloaded.all_quirks.Copy()
	qdel(saved)
	qdel(loaded)
	qdel(reloaded)
	fdel(test_path)

	TEST_ASSERT(save_succeeded && load_succeeded && reload_succeeded, "Character preferences should save and load")
	TEST_ASSERT(initialized_on_load, "Character loading should wait for quirk initialization")
	TEST_ASSERT_EQUAL(loaded_quirks.Join("|"), "Nearsighted|Light Drinker|Prepared for Anything|Brawler", "Valid saved quirks should survive early startup")
	TEST_ASSERT_EQUAL(reloaded_quirks.Join("|"), loaded_quirks.Join("|"), "Early startup should not overwrite saved quirks")
