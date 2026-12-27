class_name Sons
extends RefCounted
## Musica e efeitos sonoros do jogo.

var m: Jogo
const MUSIC_DB := {"menu": -1.0, "rooftop": 0.0, "pier": -1.0, "workshop": 1.0, "market": 0.0, "dungeon": 0.0, "belfry": -1.0, "vitoria": 1.0}


func _init(jogo: Jogo) -> void:
	m = jogo


func _setup_audio() -> void:
	m.aj.prepara_audio()
	m.vozes = Vozes.new(m)
	m.add_child(m.vozes)
	var names := ["hit_light", "hit_heavy", "block", "slash", "jump", "magic", "beam", "boom", "meter_full", "menu_move", "menu_ok", "system", "ko", "shadow", "gong", "slash_hit", "wall", "burst", "perfect", "miau", "rugido", "choque",
		"desperta", "desperta_fim", "contra", "impacto", "rola", "voz_round1", "voz_round2", "voz_round3", "voz_lute", "voz_ko", "voz_perfeito", "voz_despertar", "voz_tempo", "voz_final"]
	for m in Roster.MODS.values():
		names.append_array(m.SONS)
	m.golpe_som = SonsGolpe.new(m)
	names.append_array(SonsGolpe.nomes())
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			m.sfx_streams[n] = load(path)
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		m.add_child(p)
		m.sfx_players.append(p)
	m.music = AudioStreamPlayer.new()
	m.music.bus = "Musica"
	m.add_child(m.music)


## Troca a musica com uma passagem curta; a mesma musica continua de onde estava.
func play_music(n: String) -> void:
	if n == m.music_name:
		return
	m.music_name = n
	var old := m.music
	if old.playing:
		var tw := old.create_tween()
		tw.tween_property(old, "volume_db", -60.0, 0.5 * m.base_speed)
		tw.tween_callback(old.queue_free)
	else:
		old.queue_free()
	m.music = AudioStreamPlayer.new()
	m.music.bus = "Musica"
	m.add_child(m.music)
	var path := "res://assets/audio/mus_%s.wav" % n
	if n == "" or not ResourceLoader.exists(path):
		return
	var st: AudioStreamWAV = load(path)
	if n != "vitoria":
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
	m.music.stream = st
	_music_vol()
	m.music.play()


func _music_vol() -> void:
	if "--semmusica" in OS.get_cmdline_user_args():  # gravar so com os efeitos
		m.music.volume_db = -80.0
		return
	m.music.volume_db = -9.0 + float(MUSIC_DB.get(m.music_name, 0.0))  # o volume do jogador fica no canal Musica


func sfx(n: String, db := 0.0, pitch_var := 0.08, pitch := 1.0) -> void:
	if not m.sfx_streams.has(n):
		return
	var livre: AudioStreamPlayer = null
	for p in m.sfx_players:
		if not p.playing:
			livre = p
			break
		if livre == null or p.get_playback_position() > livre.get_playback_position():
			livre = p  # todos ocupados: o som mais antigo da lugar ao novo
	livre.stream = m.sfx_streams[n]
	livre.bus = "Interface" if n in ["menu_move", "menu_ok", "system"] else "Vozes" if n.begins_with("voz_") else "Efeitos"
	livre.volume_db = db - 4.0
	livre.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	livre.play()
