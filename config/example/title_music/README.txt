Lobby music is selected from sound/music/04_OpTheme2.ogg, 12_Story1.ogg,
and 13_Story2.ogg. The pool is defined in code/controllers/subsystem/ticker.dm;
files in this configuration folder are not used for lobby music.

Players can toggle in-round background music and set its volume from 1% to
100% in Preferences > Sound. 100% is the default low background volume.
Its tracks and priority rules are defined in
code/controllers/subsystem/background_music.dm.

The game uses compressed Ogg Vorbis tracks; the original WAV files are retained
in sound/music. Large sound files increase the resource bundle and client download size.
If an incremental build retains old sound resources, rebuild with a fresh
lobotomy-corp13.rsc to remove them from the bundle.
