extends GutTest

const ScreenshotCapture := preload("res://scripts/presentation/screenshot_capture.gd")


func test_fuzz_screenshot_sanitization_and_dir_validation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x5C4EE1
	var chars := "abcXYZ0123_-./\\<>: \n\t"
	for _i in range(150):
		var s := ""
		for _j in range(rng.randi_range(0, 48)):
			s += chars.substr(rng.randi_range(0, chars.length() - 1), 1)
		var clean := ScreenshotCapture.sanitize_prefix(s)
		assert_gt(clean.length(), 0)
		assert_lte(clean.length(), 32)
		assert_false(clean.contains("/"))
		assert_false(clean.contains(".."))
		var fname := ScreenshotCapture.build_filename(s, rng.randi_range(0, 999))
		assert_true(fname.ends_with(".png"))
		if s.contains("..") or not s.strip_edges().begins_with("user://"):
			assert_false(ScreenshotCapture.is_safe_screenshot_dir(s))
