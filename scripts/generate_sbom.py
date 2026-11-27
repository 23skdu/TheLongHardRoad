"""Generate a CycloneDX 1.5 JSON SBOM for The Long Hard Road release artifacts."""

import hashlib
import json
import os
import re
import sys

GODOT_VERSION = "4.7.2"
GUT_VERSION = "9.7.1"
GUT_SHA256 = "14969aa46adc84aa08cdd21b9f6d1a64addd92ae60b36f02d0521ed305aa4086"
COI_SW_SHA = "7b1d2a092d0d2dd2b7270b6f12f13605de26f214"
COI_SW_SHA256 = "e97bbac6017322d48aa54a5bc7ce473c725a4b7376ff245002e0ba71c3dcdd7e"

VERSION_RE = re.compile(r'^config/version="([^"]+)"', re.MULTILINE)


def sha256_file(path: str) -> str:
	digest = hashlib.sha256()
	with open(path, "rb") as fh:
		for chunk in iter(lambda: fh.read(65536), b""):
			digest.update(chunk)
	return digest.hexdigest()


def read_project_version(root: str) -> str:
	manifest = os.path.join(root, "project.godot")
	if not os.path.isfile(manifest):
		return "0.0.0"
	with open(manifest, encoding="utf-8") as fh:
		match = VERSION_RE.search(fh.read())
	return match.group(1) if match else "0.0.0"


def parse_python_requirements(root: str) -> list:
	req_path = os.path.join(root, "scripts", "requirements.txt")
	if not os.path.isfile(req_path):
		return []
	components = []
	with open(req_path, encoding="utf-8") as fh:
		for raw in fh:
			line = raw.strip()
			if not line or line.startswith("#") or "==" not in line:
				continue
			name, version = line.split("==", 1)
			components.append({
				"type": "library",
				"name": name.strip(),
				"version": version.strip(),
				"purl": "pkg:pypi/%s@%s" % (name.strip().lower(), version.strip()),
				"scope": "optional",
			})
	return components


def collect_artifact_components(web_dir: str) -> list:
	if not os.path.isdir(web_dir):
		return []
	artifacts = []
	for name in sorted(os.listdir(web_dir)):
		full = os.path.join(web_dir, name)
		if not os.path.isfile(full) or name.startswith("."):
			continue
		artifacts.append({
			"type": "file",
			"name": name,
			"hashes": [{"alg": "SHA-256", "content": sha256_file(full)}],
		})
	return artifacts


def build_sbom(root: str, commit_sha: str = "dev", web_dir: str = "") -> dict:
	version = read_project_version(root)
	components = [
		{
			"type": "framework",
			"name": "godot-engine",
			"version": GODOT_VERSION,
			"purl": "pkg:github/godotengine/godot@%s-stable" % GODOT_VERSION,
		},
		{
			"type": "library",
			"name": "coi-serviceworker",
			"version": COI_SW_SHA[:7],
			"purl": "pkg:github/gzuidhof/coi-serviceworker@%s" % COI_SW_SHA,
			"hashes": [{"alg": "SHA-256", "content": COI_SW_SHA256}],
		},
		{
			"type": "library",
			"name": "gut",
			"version": GUT_VERSION,
			"purl": "pkg:github/bitwes/Gut@v%s" % GUT_VERSION,
			"hashes": [{"alg": "SHA-256", "content": GUT_SHA256}],
			"scope": "excluded",
		},
	]
	components.extend(parse_python_requirements(root))
	if web_dir:
		components.extend(collect_artifact_components(web_dir))
	return {
		"bomFormat": "CycloneDX",
		"specVersion": "1.5",
		"version": 1,
		"metadata": {
			"component": {
				"type": "application",
				"name": "TheLongHardRoad",
				"version": version,
				"properties": [{"name": "git:commit_sha", "value": commit_sha}],
			}
		},
		"components": components,
	}


def write_sbom(root: str, out_path: str, commit_sha: str = "dev", web_dir: str = "") -> dict:
	sbom = build_sbom(root, commit_sha=commit_sha, web_dir=web_dir)
	parent = os.path.dirname(out_path)
	if parent:
		os.makedirs(parent, exist_ok=True)
	with open(out_path, "w", encoding="utf-8") as fh:
		json.dump(sbom, fh, indent=2, sort_keys=True)
		fh.write("\n")
	return sbom


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	out_path = os.environ.get("SBOM_OUT", os.path.join(root, "build", "sbom.cdx.json"))
	commit_sha = os.environ.get("GIT_SHA", "dev")
	web_dir = os.environ.get("WEB_DIR", os.path.join(root, "build", "web"))
	sbom = write_sbom(root, out_path, commit_sha=commit_sha, web_dir=web_dir)
	print("Generated CycloneDX 1.5 SBOM (%d components) -> %s" % (len(sbom["components"]), out_path))
	return 0


if __name__ == "__main__":
	sys.exit(main())
