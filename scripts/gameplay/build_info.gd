extends RefCounted

## Resolves and formats application version and short Git commit SHA for
## display on the Main Menu. Reads stamped `res://build_info.json` (packed
## into exported Web/Desktop builds) and falls back to pure-file `.git/HEAD`
## inspection in local dev runs without invoking any external shell commands.

const BUILD_INFO_PATH: String = "res://build_info.json"
const MAX_BUILD_INFO_BYTES: int = 4096
const MAX_GIT_FILE_BYTES: int = 65536


static func sanitize_token(raw: String, max_len: int = 32) -> String:
	var trimmed := raw.strip_edges()
	var out := ""
	var limit := maxi(1, max_len)
	for i in range(trimmed.length()):
		if out.length() >= limit:
			break
		var ch := trimmed.substr(i, 1)
		var code := ch.unicode_at(0)
		var is_digit := code >= 48 and code <= 57
		var is_upper := code >= 65 and code <= 90
		var is_lower := code >= 97 and code <= 122
		var is_punct := ch in [".", "-", "_", "+"]
		if is_digit or is_upper or is_lower or is_punct:
			out += ch
	return out


static func is_valid_commit_sha(raw: String) -> bool:
	var trimmed := raw.strip_edges()
	var n := trimmed.length()
	if n < 7 or n > 40:
		return false
	for i in range(n):
		var code := trimmed.unicode_at(i)
		var is_digit := code >= 48 and code <= 57
		var is_lower_hex := code >= 97 and code <= 102
		var is_upper_hex := code >= 65 and code <= 70
		if not (is_digit or is_lower_hex or is_upper_hex):
			return false
	return true


static func _read_bounded_text(path: String, max_bytes: int) -> String:
	if path.strip_edges() == "" or not FileAccess.file_exists(path):
		return ""
	var fh := FileAccess.open(path, FileAccess.READ)
	if fh == null:
		return ""
	var size := fh.get_length()
	if size <= 0 or size > max_bytes:
		fh.close()
		return ""
	var text := fh.get_as_text()
	fh.close()
	return text


static func read_git_head_sha(repo_root: String = "") -> String:
	var root := repo_root.strip_edges()
	if root == "":
		root = ProjectSettings.globalize_path("res://")
	var git_dir := root.path_join(".git")
	var head_text := _read_bounded_text(git_dir.path_join("HEAD"), MAX_BUILD_INFO_BYTES).strip_edges()
	if head_text == "":
		return ""
	if head_text.begins_with("ref:"):
		var ref_rel := head_text.substr(4).strip_edges()
		if ref_rel == "" or ref_rel.contains("..") or ref_rel.begins_with("/"):
			return ""
		var ref_sha := _read_bounded_text(git_dir.path_join(ref_rel), MAX_BUILD_INFO_BYTES).strip_edges()
		if is_valid_commit_sha(ref_sha):
			return ref_sha.substr(0, 7).to_lower()
		var packed := _read_bounded_text(git_dir.path_join("packed-refs"), MAX_GIT_FILE_BYTES)
		for line in packed.split("\n"):
			var clean := line.strip_edges()
			if clean == "" or clean.begins_with("#") or clean.begins_with("^"):
				continue
			var parts := clean.split(" ", false)
			if parts.size() >= 2 and parts[1] == ref_rel and is_valid_commit_sha(parts[0]):
				return parts[0].substr(0, 7).to_lower()
		return ""
	if is_valid_commit_sha(head_text):
		return head_text.substr(0, 7).to_lower()
	return ""


static func load_build_info(json_path: String = BUILD_INFO_PATH, repo_root: String = "") -> Dictionary:
	var fallback_ver := sanitize_token(str(ProjectSettings.get_setting("application/config/version", "1.0.0")), 24)
	if fallback_ver == "":
		fallback_ver = "1.0.0"
	var version := fallback_ver
	var commit_sha := ""

	var raw_json := _read_bounded_text(json_path, MAX_BUILD_INFO_BYTES)
	if raw_json != "":
		var parser := JSON.new()
		if parser.parse(raw_json) == OK and parser.data is Dictionary:
			var parsed: Dictionary = parser.data
			var json_ver := sanitize_token(str(parsed.get("version", "")), 24)
			if json_ver != "":
				version = json_ver
			var json_sha := str(parsed.get("commit_sha", "")).strip_edges()
			if is_valid_commit_sha(json_sha):
				commit_sha = json_sha.substr(0, 7).to_lower()

	if commit_sha == "":
		commit_sha = read_git_head_sha(repo_root)
	if commit_sha == "":
		commit_sha = "dev"

	return {
		"version": version,
		"commit_sha": commit_sha,
	}


static func format_display(info: Dictionary) -> String:
	var ver := sanitize_token(str(info.get("version", "1.0.0")), 24)
	if ver == "":
		ver = "1.0.0"
	if not ver.begins_with("v"):
		ver = "v" + ver
	var sha_raw := str(info.get("commit_sha", "dev")).strip_edges().to_lower()
	var sha := sha_raw.substr(0, 7) if is_valid_commit_sha(sha_raw) else "dev"
	return "%s (%s)" % [ver, sha]


static func formatted_label(json_path: String = BUILD_INFO_PATH, repo_root: String = "") -> String:
	return format_display(load_build_info(json_path, repo_root))
