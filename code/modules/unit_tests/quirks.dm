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
