extends SceneTree
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	await process_frame
	var session:Node=root.get_node("Session")
	assert(session!=null and not session.legacy_audit and not session.level_audit)
	var write:bool=OS.get_cmdline_user_args().has("--write-settings")
	if write:
		session.reduce_motion=true
		session.fx_intensity=.7
		session.fx_quality=3
		session.sound_enabled=false
		session.save_fx_settings()
		print("SETTINGS_WRITE_OK")
	else:
		assert(session.reduce_motion and is_equal_approx(session.fx_intensity,.7) and session.fx_quality==3 and not session.sound_enabled)
		print("SETTINGS_REOPEN_OK motion intensity quality mute")
	quit()
