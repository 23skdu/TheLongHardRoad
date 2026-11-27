"""Static DevSecOps security gate for The Long Hard Road.

Verifies:
1. No dangerous runtime execution/deserialization sinks in GDScript under scripts/.
2. No dangerous shell/eval/wildcard-bind sinks in Python utilities under scripts/.
3. GitHub Actions workflows pin every remote `uses:` action to a 40-char commit SHA,
   disable `persist-credentials` on `actions/checkout`, and declare `timeout-minutes`.
4. No committed private keys or cloud/SCM secret tokens across repository files.
"""

import os
import re
import sys

SKIP_DIRS = {".git", ".godot", "addons", "build", "builds", "venv", "__pycache__"}

GDSCRIPT_SINKS = [
	("OS.execute", re.compile(r"\bOS\.execute\s*\(")),
	("OS.shell_open", re.compile(r"\bOS\.shell_open\s*\(")),
	("Expression.new", re.compile(r"\bExpression\.new\s*\(")),
	("str_to_var", re.compile(r"\bstr_to_var\s*\(")),
	("bytes_to_var_with_objects", re.compile(r"\bbytes_to_var_with_objects\s*\(")),
	("JavaScriptBridge.eval", re.compile(r"\bJavaScriptBridge\.eval\s*\(")),
]

PYTHON_SINKS = [
	("shell=True", re.compile(r"\bshell\s*=\s*True\b")),
	("eval()", re.compile(r"\beval\s*\(")),
	("exec()", re.compile(r"\bexec\s*\(")),
	("pickle.load", re.compile(r"\bpickle\.loads?\s*\(")),
	("wildcard bind", re.compile(r'\(\s*(""|"\*"|"0\.0\.0\.0")\s*,')),
]

SECRET_PATTERNS = [
	("private key", re.compile(r"BEGIN (?:RSA|EC|OPENSSH|DSA|PGP) PRIVATE KEY")),
	("GitHub token", re.compile(r"\b(?:gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{20,})\b")),
	("AWS access key", re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b")),
	("Google API key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
	("Slack token", re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{10,}\b")),
	("Stripe live key", re.compile(r"\bsk_live_[A-Za-z0-9]{16,}\b")),
]

USES_RE = re.compile(r"^\s*-?\s*uses:\s*([^\s#]+)")
SHA_PIN_RE = re.compile(r"@[0-9a-f]{40}$")
SECRET_SCAN_SKIP_FILES = {
	"Makefile",
	"scripts/check_security.py",
	"tests/python/test_scripts.py",
}


def check_gdscript_sinks(root: str) -> list:
	findings = []
	scripts_dir = os.path.join(root, "scripts")
	if not os.path.isdir(scripts_dir):
		return findings
	for dirpath, dirnames, files in os.walk(scripts_dir):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		for name in sorted(files):
			if not name.endswith(".gd"):
				continue
			full = os.path.join(dirpath, name)
			rel = os.path.relpath(full, root).replace(os.sep, "/")
			with open(full, encoding="utf-8") as fh:
				for lineno, line in enumerate(fh, 1):
					for label, pattern in GDSCRIPT_SINKS:
						if pattern.search(line):
							findings.append("%s:%d forbidden GDScript sink (%s)" % (rel, lineno, label))
	return findings


def check_python_sinks(root: str) -> list:
	findings = []
	scripts_dir = os.path.join(root, "scripts")
	if not os.path.isdir(scripts_dir):
		return findings
	for dirpath, dirnames, files in os.walk(scripts_dir):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		for name in sorted(files):
			if not name.endswith(".py") or name == "check_security.py":
				continue
			full = os.path.join(dirpath, name)
			rel = os.path.relpath(full, root).replace(os.sep, "/")
			with open(full, encoding="utf-8") as fh:
				for lineno, line in enumerate(fh, 1):
					for label, pattern in PYTHON_SINKS:
						if pattern.search(line):
							findings.append("%s:%d forbidden Python sink (%s)" % (rel, lineno, label))
	return findings


def check_workflows(root: str) -> list:
	findings = []
	wf_dir = os.path.join(root, ".github", "workflows")
	if not os.path.isdir(wf_dir):
		return findings
	for name in sorted(os.listdir(wf_dir)):
		if not (name.endswith(".yml") or name.endswith(".yaml")):
			continue
		full = os.path.join(wf_dir, name)
		rel = os.path.relpath(full, root).replace(os.sep, "/")
		with open(full, encoding="utf-8") as fh:
			text = fh.read()
		if "timeout-minutes:" not in text:
			findings.append("%s missing timeout-minutes on jobs" % rel)
		if "actions/checkout@" in text and "persist-credentials: false" not in text:
			findings.append("%s uses actions/checkout without persist-credentials: false" % rel)
		for lineno, line in enumerate(text.splitlines(), 1):
			m = USES_RE.match(line)
			if not m:
				continue
			ref = m.group(1).strip("\"'")
			if ref.startswith("./"):
				continue
			if not SHA_PIN_RE.search(ref):
				findings.append("%s:%d unpinned GitHub Action (%s)" % (rel, lineno, ref))
	return findings


def check_secrets(root: str) -> list:
	findings = []
	for dirpath, dirnames, files in os.walk(root):
		dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
		for name in sorted(files):
			full = os.path.join(dirpath, name)
			rel = os.path.relpath(full, root).replace(os.sep, "/")
			if rel in SECRET_SCAN_SKIP_FILES:
				continue
			try:
				with open(full, encoding="utf-8") as fh:
					text = fh.read()
			except UnicodeDecodeError:
				continue
			for label, pattern in SECRET_PATTERNS:
				if pattern.search(text):
					findings.append("%s potential %s detected" % (rel, label))
	return findings


def scan_repo(root: str) -> int:
	findings = []
	findings.extend(check_gdscript_sinks(root))
	findings.extend(check_python_sinks(root))
	findings.extend(check_workflows(root))
	findings.extend(check_secrets(root))
	if findings:
		print("FAIL: %d DevSecOps security issue(s) found:" % len(findings))
		for item in findings:
			print("  ", item)
		return 1
	print("PASS: DevSecOps static security checks passed")
	return 0


def main() -> int:
	root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
	return scan_repo(root)


if __name__ == "__main__":
	sys.exit(main())
