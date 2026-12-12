/datum/unit_test/officer_upgrade_injector/Run()
	for(var/role in list("Records Officer", "Extraction Officer", "Disciplinary Officer", "Combat Research Agent"))
		var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human)
		var/datum/mind/user_mind = allocate(/datum/mind, "injector_test")
		user_mind.transfer_to(user)
		user_mind.assigned_role = role
		var/obj/item/trait_injector/officer_upgrade_injector/injector = allocate(/obj/item/trait_injector/officer_upgrade_injector)
		var/list/attributes_to_check = list(FORTITUDE_ATTRIBUTE, PRUDENCE_ATTRIBUTE, TEMPERANCE_ATTRIBUTE, JUSTICE_ATTRIBUTE)
		var/list/before = list()
		for(var/attribute in attributes_to_check)
			before[attribute] = get_attribute_level(user, attribute)

		injector.attack_self(user)
		var/eligible = role != "Combat Research Agent"
		TEST_ASSERT_EQUAL(QDELETED(injector), eligible, "[role] injector consumption")
		for(var/attribute in attributes_to_check)
			TEST_ASSERT_EQUAL(get_attribute_level(user, attribute), before[attribute] + (eligible ? 20 : 0), "[role] attribute change")
