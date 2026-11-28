"""Real runtime line and branch coverage engine for Godot 4.7 GDScript.

Copies the project into a temporary isolated workspace, instruments executable
statement lines and conditional branches (if/elif/while) across core scripts/
via a lightweight static `class_name GdCov` tracker, executes the full GUT
suite in headless Godot, prints a per-file line & branch coverage table, writes
LCOV + JSON reports, and enforces configurable minimum coverage thresholds.
"""

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

GDCOV_CLASS_SOURCE = """class_name GdCov
extends RefCounted

static var line_hits: Dictionary = {}
static var branch_hits: Dictionary = {}


static func h(fid: int, ln: int) -> void:
\tline_hits["%d:%d" % [fid, ln]] = true


static func b(fid: int, ln: int, val: Variant) -> bool:
\tvar res := bool(val)
\tline_hits["%d:%d" % [fid, ln]] = true
\tbranch_hits["%d:%d:%s" % [fid, ln, "T" if res else "F"]] = true
\treturn res


static func dump(out_path: String) -> void:
\tif out_path == "":
\t\treturn
\tvar fh := FileAccess.open(out_path, FileAccess.WRITE)
\tif fh == null:
\t\treturn
\tfh.store_string(JSON.stringify({
\t\t"lines": line_hits.keys(),
\t\t"branches": branch_hits.keys(),
\t}))
\tfh.close()
\tline_hits.clear()
\tbranch_hits.clear()
"""

POST_RUN_HOOK_SOURCE = """extends GutHookScript


func run() -> void:
\tGdCov.dump(OS.get_environment("TLHR_GDCOV_OUT"))
\tvar count: int = gut.get_orphan_counter().get_count()
\tif count > 0:
\t\tgut.logger.error("Orphan guard failed: %d unreleased object(s)" % count)
\t\tset_exit_code(1)
"""

FUNC_START_RE = re.compile(r"^(?:static\s+)?func\s+[A-Za-z_][A-Za-z0-9_]*\s*\(")
BRANCH_RE = re.compile(r"^(if|elif|while)\s+(.+):$")
MATCH_RE = re.compile(r"^match\s+.+:$")
SKIP_TOP_LEVEL = {"build", "builds", "venv", ".godot", "__pycache__"}
SYMLINK_DIRS = {"addons", "assets", "docs", ".git"}


def strip_inline_comment(line: str) -> str:
	in_single = False
	in_double = False
	escaped = False
	for idx, ch in enumerate(line):
		if escaped:
			escaped = False
			continue
		if ch == "\\" and (in_single or in_double):
			escaped = True
			continue
		if ch == "'" and not in_double:
			in_single = not in_single
		elif ch == '"' and not in_single:
			in_double = not in_double
		elif ch == "#" and not in_single and not in_double:
			return line[:idx]
	return line


def bracket_delta(code: str) -> int:
	delta = 0
	in_single = False
	in_double = False
	escaped = False
	for ch in code:
		if escaped:
			escaped = False
			continue
		if ch == "\\" and (in_single or in_double):
			escaped = True
			continue
		if ch == "'" and not in_double:
			in_single = not in_single
		elif ch == '"' and not in_single:
			in_double = not in_double
		elif not in_single and not in_double:
			if ch in "([{":
				delta += 1
			elif ch in ")]}":
				delta -= 1
	return delta


def leading_tabs(line: str) -> int:
	count = 0
	for ch in line:
		if ch == "\t":
			count += 1
		else:
			break
	return count


def instrument_gdscript(source: str, file_id: int) -> tuple:
	"""Instrument a GDScript source file, returning (code, exec_lines, branch_lines)."""
	out_lines = []
	exec_lines = []
	branch_lines = []
	in_func = False
	in_sig = False
	in_triple = False
	depth = 0
	prev_continued = False
	match_indents = []

	for line_no, raw in enumerate(source.splitlines(), start=1):
		stripped = raw.strip()
		if in_triple:
			out_lines.append(raw)
			if '"""' in stripped:
				in_triple = False
			continue

		if stripped.count('"""') % 2 == 1:
			out_lines.append(raw)
			in_triple = True
			continue

		code = strip_inline_comment(raw).rstrip()
		code_stripped = code.strip()
		tabs = leading_tabs(raw)
		cur_depth = depth
		next_depth = max(0, depth + bracket_delta(code))
		continued = code_stripped.endswith("\\")

		if cur_depth == 0 and not prev_continued and tabs == 0 and code_stripped:
			if FUNC_START_RE.match(code_stripped):
				in_sig = not code_stripped.endswith(":")
				in_func = code_stripped.endswith(":")
				match_indents.clear()
				out_lines.append(raw)
				depth = next_depth
				prev_continued = continued
				continue
			in_func = False
			in_sig = False
			match_indents.clear()

		if in_sig:
			out_lines.append(raw)
			if next_depth == 0 and code_stripped.endswith(":"):
				in_sig = False
				in_func = True
			depth = next_depth
			prev_continued = continued
			continue

		if not in_func or not code_stripped or cur_depth > 0 or prev_continued or tabs == 0:
			out_lines.append(raw)
			depth = next_depth
			prev_continued = continued
			continue

		while match_indents and tabs <= match_indents[-1]:
			match_indents.pop()

		if match_indents and tabs == match_indents[-1] + 1:
			out_lines.append(raw)
			depth = next_depth
			prev_continued = continued
			continue

		if code_stripped == "else:":
			out_lines.append(raw)
			depth = next_depth
			prev_continued = continued
			continue

		indent = "\t" * tabs
		branch_match = BRANCH_RE.match(code_stripped) if next_depth == 0 else None
		if branch_match:
			kw, cond = branch_match.group(1), branch_match.group(2).strip()
			exec_lines.append(line_no)
			branch_lines.append(line_no)
			out_lines.append("%s%s GdCov.b(%d, %d, (%s)):" % (indent, kw, file_id, line_no, cond))
		elif code_stripped.startswith("elif "):
			out_lines.append(raw)
		else:
			exec_lines.append(line_no)
			out_lines.append("%sGdCov.h(%d, %d)" % (indent, file_id, line_no))
			out_lines.append(raw)
			if MATCH_RE.match(code_stripped):
				match_indents.append(tabs)

		depth = next_depth
		prev_continued = continued

	return ("\n".join(out_lines) + "\n", exec_lines, branch_lines)


def collect_core_scripts(root: str) -> list:
	scripts_dir = os.path.join(root, "scripts")
	if not os.path.isdir(scripts_dir):
		return []
	found = []
	for dirpath, _dirs, files in os.walk(scripts_dir):
		for fn in sorted(files):
			if not fn.endswith(".gd"):
				continue
			full = os.path.join(dirpath, fn)
			rel = os.path.relpath(full, root).replace("\\", "/")
			if rel == "scripts/run_tests.gd" or rel.startswith("scripts/testing/"):
				continue
			found.append(rel)
	return sorted(found)


def stage_instrumented_workspace(root: str, temp_dir: str, core_scripts: list) -> dict:
	for entry in os.listdir(root):
		if entry in SKIP_TOP_LEVEL:
			continue
		src = os.path.join(root, entry)
		dst = os.path.join(temp_dir, entry)
		if entry in SYMLINK_DIRS and os.path.isdir(src):
			os.symlink(src, dst)
		elif os.path.isdir(src):
			shutil.copytree(src, dst, symlinks=True)
		else:
			shutil.copy2(src, dst)

	with open(os.path.join(temp_dir, "scripts", "testing", "gd_cov.gd"), "w", encoding="utf-8") as fh:
		fh.write(GDCOV_CLASS_SOURCE)
	with open(os.path.join(temp_dir, "scripts", "testing", "gd_cov_hook.gd"), "w", encoding="utf-8") as fh:
		fh.write(POST_RUN_HOOK_SOURCE)

	metadata = {}
	for fid, rel in enumerate(core_scripts):
		target = os.path.join(temp_dir, rel)
		with open(target, encoding="utf-8") as fh:
			src = fh.read()
		inst, exec_lines, branch_lines = instrument_gdscript(src, fid)
		with open(target, "w", encoding="utf-8") as fh:
			fh.write(inst)
		metadata[fid] = {
			"path": rel,
			"exec_lines": exec_lines,
			"branch_lines": branch_lines,
		}
	return metadata


def summarize_coverage(metadata: dict, raw_hits: dict) -> dict:
	hit_lines = set(raw_hits.get("lines", []))
	hit_branches = set(raw_hits.get("branches", []))
	files_summary = []
	total_lines = 0
	covered_lines = 0
	total_branches = 0
	covered_branches = 0

	for fid in sorted(metadata.keys()):
		info = metadata[fid]
		el = info["exec_lines"]
		bl = info["branch_lines"]
		lh = [ln for ln in el if ("%d:%d" % (fid, ln)) in hit_lines]
		bt = [ln for ln in bl if ("%d:%d:T" % (fid, ln)) in hit_branches]
		bf = [ln for ln in bl if ("%d:%d:F" % (fid, ln)) in hit_branches]
		b_total = len(bl) * 2
		b_cov = len(bt) + len(bf)
		total_lines += len(el)
		covered_lines += len(lh)
		total_branches += b_total
		covered_branches += b_cov
		files_summary.append({
			"path": info["path"],
			"lines_total": len(el),
			"lines_hit": len(lh),
			"line_pct": (100.0 * len(lh) / len(el)) if el else 100.0,
			"branches_total": b_total,
			"branches_hit": b_cov,
			"branch_pct": (100.0 * b_cov / b_total) if b_total else 100.0,
			"hit_line_set": lh,
			"exec_lines": el,
			"branch_lines": bl,
			"branch_true_set": bt,
			"branch_false_set": bf,
		})

	return {
		"lines_total": total_lines,
		"lines_hit": covered_lines,
		"line_pct": (100.0 * covered_lines / total_lines) if total_lines else 100.0,
		"branches_total": total_branches,
		"branches_hit": covered_branches,
		"branch_pct": (100.0 * covered_branches / total_branches) if total_branches else 100.0,
		"files": files_summary,
	}


def format_lcov(summary: dict) -> str:
	records = []
	for item in summary["files"]:
		records.append("TN:")
		records.append("SF:%s" % item["path"])
		hit_set = set(item["hit_line_set"])
		for ln in item["exec_lines"]:
			records.append("DA:%d,%d" % (ln, 1 if ln in hit_set else 0))
		records.append("LF:%d" % item["lines_total"])
		records.append("LH:%d" % item["lines_hit"])
		t_set = set(item["branch_true_set"])
		f_set = set(item["branch_false_set"])
		for ln in item["branch_lines"]:
			records.append("BRDA:%d,0,0,%d" % (ln, 1 if ln in t_set else 0))
			records.append("BRDA:%d,0,1,%d" % (ln, 1 if ln in f_set else 0))
		records.append("BRF:%d" % item["branches_total"])
		records.append("BRH:%d" % item["branches_hit"])
		records.append("end_of_record")
	return "\n".join(records) + "\n"


def write_reports(summary: dict, lcov_path: str = "", json_path: str = "") -> None:
	if lcov_path:
		parent = os.path.dirname(lcov_path)
		if parent:
			os.makedirs(parent, exist_ok=True)
		with open(lcov_path, "w", encoding="utf-8") as fh:
			fh.write(format_lcov(summary))
	if json_path:
		parent = os.path.dirname(json_path)
		if parent:
			os.makedirs(parent, exist_ok=True)
		public_files = [
			{
				"path": item["path"],
				"lines_total": item["lines_total"],
				"lines_hit": item["lines_hit"],
				"line_pct": round(item["line_pct"], 2),
				"branches_total": item["branches_total"],
				"branches_hit": item["branches_hit"],
				"branch_pct": round(item["branch_pct"], 2),
			}
			for item in summary["files"]
		]
		payload = {
			"lines_total": summary["lines_total"],
			"lines_hit": summary["lines_hit"],
			"line_pct": round(summary["line_pct"], 2),
			"branches_total": summary["branches_total"],
			"branches_hit": summary["branches_hit"],
			"branch_pct": round(summary["branch_pct"], 2),
			"files": public_files,
		}
		with open(json_path, "w", encoding="utf-8") as fh:
			json.dump(payload, fh, indent=2)
			fh.write("\n")


def run_coverage(
	root: str,
	godot_bin: str = "godot",
	min_line_pct: float = 75.0,
	min_branch_pct: float = 60.0,
	lcov_path: str = "",
	json_path: str = "",
	runner=subprocess.run,
) -> int:
	core_scripts = collect_core_scripts(root)
	if not core_scripts:
		print("FAIL: no core GDScript files found under scripts/")
		return 1

	with tempfile.TemporaryDirectory(prefix="tlhr_gdcov_") as temp_dir:
		metadata = stage_instrumented_workspace(root, temp_dir, core_scripts)
		out_json = os.path.join(temp_dir, "raw_hits.json")
		env = dict(os.environ)
		env["TLHR_GDCOV_OUT"] = out_json

		imp = runner(
			[godot_bin, "--headless", "--path", temp_dir, "--import", "--quit"],
			capture_output=True,
			text=True,
			env=env,
		)
		if imp.returncode != 0:
			print("FAIL: Godot import failed on instrumented workspace")
			return 1

		test_cmd = [
			godot_bin,
			"--headless",
			"--path",
			temp_dir,
			"-s",
			"addons/gut/gut_cmdln.gd",
			"-gdir=res://tests/unit,res://tests/integration,res://tests/fuzz,res://tests/regression",
			"-ginclude_subdirs",
			"-gexit",
			"-glog=0",
			"-gpost_run_script=res://scripts/testing/gd_cov_hook.gd",
		]
		res = runner(test_cmd, capture_output=True, text=True, env=env)
		if res.returncode != 0 or not os.path.isfile(out_json):
			print("FAIL: instrumented GUT run failed (rc=%d)" % res.returncode)
			return 1

		with open(out_json, encoding="utf-8") as fh:
			raw_hits = json.load(fh)

	summary = summarize_coverage(metadata, raw_hits)
	write_reports(summary, lcov_path=lcov_path, json_path=json_path)

	print("%-46s %13s %15s" % ("GDScript File", "Lines", "Branches"))
	print("-" * 78)
	for item in summary["files"]:
		print(
			"%-46s %4d/%-4d %5.1f%% %4d/%-4d %5.1f%%"
			% (
				item["path"],
				item["lines_hit"],
				item["lines_total"],
				item["line_pct"],
				item["branches_hit"],
				item["branches_total"],
				item["branch_pct"],
			)
		)
	print("-" * 78)
	print(
		"%-46s %4d/%-4d %5.1f%% %4d/%-4d %5.1f%%"
		% (
			"TOTAL",
			summary["lines_hit"],
			summary["lines_total"],
			summary["line_pct"],
			summary["branches_hit"],
			summary["branches_total"],
			summary["branch_pct"],
		)
	)

	if summary["line_pct"] < min_line_pct:
		print("FAIL: GDScript line coverage %.1f%% < %.1f%%" % (summary["line_pct"], min_line_pct))
		return 1
	if summary["branch_pct"] < min_branch_pct:
		print("FAIL: GDScript branch coverage %.1f%% < %.1f%%" % (summary["branch_pct"], min_branch_pct))
		return 1
	print(
		"PASS: GDScript line coverage %.1f%% (>= %.1f%%) and branch coverage %.1f%% (>= %.1f%%)"
		% (summary["line_pct"], min_line_pct, summary["branch_pct"], min_branch_pct)
	)
	return 0


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	godot_bin = os.environ.get("GODOT", "godot")
	min_line = float(os.environ.get("GDCOV_MIN_LINE", "85.0"))
	min_branch = float(os.environ.get("GDCOV_MIN_BRANCH", "65.0"))
	lcov_path = os.environ.get("GDCOV_LCOV_OUT", "")
	json_path = os.environ.get("GDCOV_JSON_OUT", "")
	return run_coverage(
		root,
		godot_bin=godot_bin,
		min_line_pct=min_line,
		min_branch_pct=min_branch,
		lcov_path=lcov_path,
		json_path=json_path,
	)


if __name__ == "__main__":
	sys.exit(main())
