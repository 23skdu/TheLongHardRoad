extends GutTest

const BuildInfo := preload("res://scripts/gameplay/build_info.gd")

const TMP_JSON: String = "user://test_build_info.json"
const TMP_REPO: String = "user://test_build_info_repo"


func after_each() -> void:
	var abs_json := ProjectSettings.globalize_path(TMP_JSON)
	if FileAccess.file_exists(abs_json):
		DirAccess.remove_absolute(abs_json)
	var abs_repo := ProjectSettings.globalize_path(TMP_REPO)
	for rel in [".git/refs/heads/main", ".git/packed-refs", ".git/HEAD"]:
		var p := abs_repo.path_join(rel)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func test_sanitize_and_commit_sha_validation() -> void:
	assert_eq(BuildInfo.sanitize_token(" 1.2.3-beta+1\n<script> "), "1.2.3-beta+1script")
	assert_eq(BuildInfo.sanitize_token("abcdef", 3), "abc")
	assert_true(BuildInfo.is_valid_commit_sha("14c0c7f"))
	assert_true(BuildInfo.is_valid_commit_sha("0123456789abcdef0123456789abcdef01234567"))
	assert_false(BuildInfo.is_valid_commit_sha("short"))
	assert_false(BuildInfo.is_valid_commit_sha("zzzzzzz"))
	assert_false(BuildInfo.is_valid_commit_sha("14c0c7f; rm -rf /"))


func test_load_build_info_from_json_and_git_fallbacks() -> void:
	# Valid stamped JSON overrides version & commit SHA.
	var abs_json := ProjectSettings.globalize_path(TMP_JSON)
	var fh := FileAccess.open(abs_json, FileAccess.WRITE)
	fh.store_string('{"version":"2.3.4","commit_sha":"ABCDEF1234567890"}')
	fh.close()
	var info := BuildInfo.load_build_info(TMP_JSON, ProjectSettings.globalize_path(TMP_REPO))
	assert_eq(str(info["version"]), "2.3.4")
	assert_eq(str(info["commit_sha"]), "abcdef1")
	assert_eq(BuildInfo.format_display(info), "v2.3.4 (abcdef1)")
	assert_eq(BuildInfo.formatted_label(TMP_JSON, ProjectSettings.globalize_path(TMP_REPO)), "v2.3.4 (abcdef1)")

	# Live repo fallback reads .git/HEAD without subprocess execution.
	var live_sha := BuildInfo.read_git_head_sha()
	assert_true(BuildInfo.is_valid_commit_sha(live_sha))

	# Synthetic repo with ref, packed-refs, detached HEAD, and traversal rejection.
	var abs_repo := ProjectSettings.globalize_path(TMP_REPO)
	DirAccess.make_dir_recursive_absolute(abs_repo.path_join(".git/refs/heads"))
	var head_fh := FileAccess.open(abs_repo.path_join(".git/HEAD"), FileAccess.WRITE)
	head_fh.store_string("ref: refs/heads/main\n")
	head_fh.close()
	var ref_fh := FileAccess.open(abs_repo.path_join(".git/refs/heads/main"), FileAccess.WRITE)
	ref_fh.store_string("deadbeef1234567890abcdef1234567890abcdef\n")
	ref_fh.close()
	assert_eq(BuildInfo.read_git_head_sha(abs_repo), "deadbee")

	# Remove loose ref so packed-refs fallback resolves it.
	DirAccess.remove_absolute(abs_repo.path_join(".git/refs/heads/main"))
	var packed_fh := FileAccess.open(abs_repo.path_join(".git/packed-refs"), FileAccess.WRITE)
	packed_fh.store_string("# pack-refs\ncafebabe1234567890abcdef1234567890abcdef refs/heads/main\n")
	packed_fh.close()
	assert_eq(BuildInfo.read_git_head_sha(abs_repo), "cafebab")

	# Detached HEAD.
	var detached_fh := FileAccess.open(abs_repo.path_join(".git/HEAD"), FileAccess.WRITE)
	detached_fh.store_string("feedface1234567890abcdef1234567890abcdef\n")
	detached_fh.close()
	assert_eq(BuildInfo.read_git_head_sha(abs_repo), "feedfac")

	# Path traversal in .git/HEAD ref is rejected cleanly.
	var bad_fh := FileAccess.open(abs_repo.path_join(".git/HEAD"), FileAccess.WRITE)
	bad_fh.store_string("ref: ../../etc/passwd\n")
	bad_fh.close()
	assert_eq(BuildInfo.read_git_head_sha(abs_repo), "")

	# Bounded read rejects missing or oversized files.
	assert_eq(BuildInfo._read_bounded_text("user://does_not_exist_12345.json", 64), "")
	assert_eq(BuildInfo.format_display({"version": "", "commit_sha": "not-a-sha"}), "v1.0.0 (dev)")
