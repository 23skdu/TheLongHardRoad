extends GutTest

const ScreenshotCapture := preload("res://scripts/presentation/screenshot_capture.gd")

const TEST_DIR: String = "user://test_screenshots_unit"


func after_each() -> void:
	var abs_dir := ProjectSettings.globalize_path(TEST_DIR)
	var dir := DirAccess.open(abs_dir)
	if dir != null:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				dir.remove(fname)
			fname = dir.get_next()
		dir.list_dir_end()
		DirAccess.remove_absolute(abs_dir)


func test_dir_validation_prefix_sanitization_and_filename() -> void:
	assert_true(ScreenshotCapture.is_safe_screenshot_dir(TEST_DIR))
	assert_false(ScreenshotCapture.is_safe_screenshot_dir("/tmp/evil"))
	assert_false(ScreenshotCapture.is_safe_screenshot_dir("user://shots/../../etc"))
	assert_false(ScreenshotCapture.is_safe_screenshot_dir("user://"))
	assert_eq(ScreenshotCapture.sanitize_prefix(" Boss_01/<script> "), "Boss_01script")
	assert_eq(ScreenshotCapture.sanitize_prefix("!!!"), "tlhr")
	var fname := ScreenshotCapture.build_filename("boss_1", 42)
	assert_true(fname.begins_with("boss_1_"))
	assert_true(fname.ends_with("_042.png"))


func test_save_image_writes_valid_png_and_rejects_bad_inputs() -> void:
	var img := Image.create(32, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.1, 0.05, 1.0))

	var res := ScreenshotCapture.save_image(img, TEST_DIR, "unit_shot")
	assert_true(bool(res["ok"]))
	assert_gt(int(res["bytes"]), 60)
	assert_true(str(res["path"]).begins_with(TEST_DIR + "/unit_shot_"))
	var abs_path := ProjectSettings.globalize_path(str(res["path"]))
	assert_true(FileAccess.file_exists(abs_path))
	var reloaded := Image.load_from_file(abs_path)
	assert_not_null(reloaded)
	assert_eq(reloaded.get_width(), 32)
	assert_eq(reloaded.get_height(), 24)

	# Reject null/empty image or unsafe directory.
	assert_false(bool(ScreenshotCapture.save_image(null, TEST_DIR)["ok"]))
	assert_false(bool(ScreenshotCapture.save_image(img, "/tmp/unsafe")["ok"]))
	assert_null(ScreenshotCapture.capture_image(null))
	assert_false(bool(ScreenshotCapture.capture_viewport(null, TEST_DIR)["ok"]))
