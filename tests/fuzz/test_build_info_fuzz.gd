extends GutTest

const BuildInfo := preload("res://scripts/gameplay/build_info.gd")


func test_fuzz_build_info_sanitization_and_formatting() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xB01D1F0
	var alphabet := "0123456789abcdefABCDEFxyz./\\<>\"';\n\t "
	for _i in range(150):
		var s := ""
		var length := rng.randi_range(0, 48)
		for _j in range(length):
			s += alphabet.substr(rng.randi_range(0, alphabet.length() - 1), 1)
		var clean: String = BuildInfo.sanitize_token(s, 24)
		assert_lte(clean.length(), 24)
		assert_false(clean.contains("<"))
		assert_false(clean.contains("\n"))
		var formatted: String = BuildInfo.format_display({"version": s, "commit_sha": s})
		assert_true(formatted.begins_with("v"))
		assert_true(formatted.contains("("))
		assert_true(formatted.ends_with(")"))
