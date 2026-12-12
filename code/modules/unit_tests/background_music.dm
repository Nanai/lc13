/datum/unit_test/background_music/Run()
	var/datum/controller/subsystem/background_music/music = SSbackground_music
	TEST_ASSERT_EQUAL(music.select_track(ZAYIN_LEVEL, SEC_LEVEL_GREEN, FALSE), 'sound/music/05_Neutral1.ogg', "The round should begin with the first neutral track")
	TEST_ASSERT_EQUAL(music.select_track(HE_LEVEL, SEC_LEVEL_GREEN, FALSE), 'sound/music/06_Neutral2.ogg', "HE should select the second neutral track")
	TEST_ASSERT_EQUAL(music.select_track(WAW_LEVEL, SEC_LEVEL_GREEN, FALSE), 'sound/music/07_Neutral3.ogg', "WAW should select the third neutral track")
	TEST_ASSERT_EQUAL(music.select_track(ALEPH_LEVEL, SEC_LEVEL_GREEN, FALSE), 'sound/music/08_Neutral4.ogg', "ALEPH should select the fourth neutral track")
	TEST_ASSERT_EQUAL(music.select_track(ALEPH_LEVEL, SEC_LEVEL_BLUE, FALSE), 'sound/music/16_Story5.ogg', "First warning should override neutral music")
	TEST_ASSERT_EQUAL(music.select_track(ALEPH_LEVEL, SEC_LEVEL_RED, FALSE), 'sound/music/09_Emergency1.ogg', "Second warning should override neutral music")
	TEST_ASSERT_EQUAL(music.select_track(ALEPH_LEVEL, SEC_LEVEL_DELTA, FALSE), 'sound/music/10_Emergency2.ogg', "Third warning should override neutral music")
	for(var/warning in list(SEC_LEVEL_GREEN, SEC_LEVEL_BLUE, SEC_LEVEL_RED, SEC_LEVEL_DELTA))
		TEST_ASSERT_EQUAL(music.select_track(ALEPH_LEVEL, warning, TRUE), 'sound/music/11_Emergency3.ogg', "An ALEPH breach should override every warning")
	TEST_ASSERT_EQUAL(music.select_track(WAW_LEVEL, SEC_LEVEL_BLUE, FALSE), 'sound/music/16_Story5.ogg', "After suppression, the current warning should resume")
	TEST_ASSERT_EQUAL(music.select_track(WAW_LEVEL, SEC_LEVEL_GREEN, FALSE), 'sound/music/07_Neutral3.ogg', "Clearing the warning should resume the appropriate neutral track")

/datum/unit_test/background_music_volume/Run()
	var/datum/preferences/prefs = new()
	TEST_ASSERT_EQUAL(prefs.get_background_music_volume(), 10, "Default volume should preserve the original background music level")
	prefs.background_music_volume = 50
	TEST_ASSERT_EQUAL(prefs.get_background_music_volume(), 5, "Volume should scale the normal level")
	prefs.background_music_volume = 1
	TEST_ASSERT(abs(prefs.get_background_music_volume() - 0.1) < 0.001, "The minimum setting should scale below normal")
	qdel(prefs)

/datum/unit_test/background_music_breaches/Run()
	var/datum/controller/subsystem/background_music/music = SSbackground_music
	var/datum/abnormality/background_music_test/first = allocate(/datum/abnormality/background_music_test)
	var/datum/abnormality/background_music_test/second = allocate(/datum/abnormality/background_music_test)
	first.current = allocate(/mob/living/simple_animal/hostile/abnormality)
	second.current = allocate(/mob/living/simple_animal/hostile/abnormality)
	first.current.datum_reference = first
	second.current.datum_reference = second
	first.current.core_enabled = FALSE
	second.current.core_enabled = FALSE
	first.current.status_flags |= GODMODE
	second.current.status_flags |= GODMODE
	var/list/abnormalities = list(first, second)
	var/list/other_breaches = list()
	TEST_ASSERT(!music.has_aleph_breach(abnormalities, other_breaches), "Contained ALEPHs should not trigger breach music")
	first.current.status_flags &= ~GODMODE
	second.current.status_flags &= ~GODMODE
	TEST_ASSERT(music.has_aleph_breach(abnormalities, other_breaches), "Breaching ALEPHs should trigger breach music")
	first.current.stat = DEAD
	TEST_ASSERT(music.has_aleph_breach(abnormalities, other_breaches), "Suppressing one ALEPH should not end music while another is breaching")
	second.current.status_flags |= GODMODE
	TEST_ASSERT(!music.has_aleph_breach(abnormalities, other_breaches), "Music should return to warning or neutral after the last ALEPH is subdued")
	var/mob/living/simple_animal/hostile/abnormality/roaming = allocate(/mob/living/simple_animal/hostile/abnormality)
	roaming.core_enabled = FALSE
	other_breaches += roaming
	TEST_ASSERT(music.has_aleph_breach(abnormalities, other_breaches), "A signaled breach without a facility datum should count")
	roaming.stat = DEAD
	TEST_ASSERT(!music.has_aleph_breach(abnormalities, other_breaches), "A subdued breach without a datum should no longer count")
	TEST_ASSERT_EQUAL(length(other_breaches), 0, "Subdued breaches should be removed from tracking")

/datum/abnormality/background_music_test
	threat_level = ALEPH_LEVEL

/datum/abnormality/background_music_test/New()
	return

/datum/abnormality/background_music_test/Destroy()
	if(current)
		current.datum_reference = null
	return ..()
