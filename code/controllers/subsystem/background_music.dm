SUBSYSTEM_DEF(background_music)
	name = "Background Music"
	flags = SS_BACKGROUND
	runlevels = RUNLEVEL_GAME
	wait = 2 SECONDS

	/// Highest facility abnormality risk encountered this round.
	var/highest_threat = ZAYIN_LEVEL
	/// Breaches without a facility datum, tracked by the breach signal.
	var/list/uncontained_breaches = list()
	var/current_track

/datum/controller/subsystem/background_music/Initialize(timeofday)
	RegisterSignal(SSdcs, COMSIG_GLOB_ABNORMALITY_SPAWN, PROC_REF(on_abnormality_spawn))
	RegisterSignal(SSdcs, COMSIG_GLOB_ABNORMALITY_BREACH, PROC_REF(on_abnormality_breach))
	return ..()

/datum/controller/subsystem/background_music/Recover()
	highest_threat = SSbackground_music.highest_threat
	uncontained_breaches = SSbackground_music.uncontained_breaches
	current_track = SSbackground_music.current_track

/datum/controller/subsystem/background_music/proc/on_abnormality_spawn(datum/source, datum/abnormality/abno)
	SIGNAL_HANDLER
	highest_threat = max(highest_threat, abno.threat_level)

/datum/controller/subsystem/background_music/proc/on_abnormality_breach(datum/source, breached)
	SIGNAL_HANDLER
	if(!istype(breached, /mob/living/simple_animal/hostile/abnormality))
		return
	var/mob/living/simple_animal/hostile/abnormality/abno = breached
	if(abno.threat_level == ALEPH_LEVEL && !abno.datum_reference && !(abno in SStestrange.test_range_living_threats))
		uncontained_breaches |= abno

/datum/controller/subsystem/background_music/fire(resumed)
	if(!SSticker.IsRoundInProgress())
		return

	for(var/datum/abnormality/abno in SSlobotomy_corp.all_abnormality_datums)
		highest_threat = max(highest_threat, abno.threat_level)
	current_track = select_track(highest_threat, GLOB.security_level, has_aleph_breach(SSlobotomy_corp.all_abnormality_datums, uncontained_breaches))
	for(var/client/player in GLOB.clients)
		sync_client(player)

/datum/controller/subsystem/background_music/proc/has_aleph_breach(list/facility_abnormalities, list/other_breaches, station_only = FALSE)
	var/aleph_breaching = FALSE
	for(var/datum/abnormality/abno in facility_abnormalities)
		if(abno.threat_level != ALEPH_LEVEL || QDELETED(abno.current) || abno.current.stat == DEAD)
			continue
		if(station_only)
			var/turf/abno_turf = get_turf(abno.current)
			if(!abno_turf || !is_station_level(abno_turf.z) || (abno.current in SStestrange.test_range_living_threats))
				continue
		if(abno.stupid)
			if(!(abno.current.status_flags & GODMODE))
				aleph_breaching = TRUE
		else if(!abno.current.IsContained())
			aleph_breaching = TRUE

	for(var/mob/living/simple_animal/hostile/abnormality/abno as anything in other_breaches.Copy())
		if(QDELETED(abno) || abno.stat == DEAD || (abno.datum_reference && abno.IsContained()))
			other_breaches -= abno
		else
			if(station_only)
				var/turf/abno_turf = get_turf(abno)
				if(!abno_turf || !is_station_level(abno_turf.z) || (abno in SStestrange.test_range_living_threats))
					continue
			aleph_breaching = TRUE

	return aleph_breaching

/datum/controller/subsystem/background_music/proc/select_track(threat, warning, aleph_breaching)
	if(aleph_breaching)
		return 'sound/music/11_Emergency3.ogg'
	switch(warning)
		if(SEC_LEVEL_BLUE)
			return 'sound/music/16_Story5.ogg'
		if(SEC_LEVEL_RED)
			return 'sound/music/09_Emergency1.ogg'
		if(SEC_LEVEL_DELTA)
			return 'sound/music/10_Emergency2.ogg'
	if(threat >= ALEPH_LEVEL)
		return 'sound/music/08_Neutral4.ogg'
	if(threat >= WAW_LEVEL)
		return 'sound/music/07_Neutral3.ogg'
	if(threat >= HE_LEVEL)
		return 'sound/music/06_Neutral2.ogg'
	return 'sound/music/05_Neutral1.ogg'

/datum/controller/subsystem/background_music/proc/sync_client(client/player)
	if(!player?.prefs)
		return
	var/should_play = SSticker.IsRoundInProgress() && !isnewplayer(player.mob) && !(player.prefs.toggles & DISABLE_BACKGROUND_MUSIC)
	var/track = should_play ? current_track : null
	if(player.background_music_track == track)
		return
	player.background_music_track = track
	SEND_SOUND(player, sound(track, repeat = TRUE, wait = FALSE, volume = player.prefs.get_background_music_volume(), channel = CHANNEL_BACKGROUND_MUSIC))

/datum/controller/subsystem/background_music/proc/update_client_volume(client/player)
	if(!player?.prefs || !player.background_music_track)
		return
	var/sound/update = sound(null, repeat = TRUE, channel = CHANNEL_BACKGROUND_MUSIC, volume = player.prefs.get_background_music_volume())
	update.status = SOUND_UPDATE
	SEND_SOUND(player, update)

/datum/controller/subsystem/background_music/proc/stop_all()
	current_track = null
	for(var/client/player in GLOB.clients)
		sync_client(player)
