import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SCRIPTS = os.path.join(ROOT, "scripts")
if SCRIPTS not in sys.path:
	sys.path.insert(0, SCRIPTS)


class _DummyProc:
	def __init__(self, returncode=0, stdout="", stderr=""):
		self.returncode = returncode
		self.stdout = stdout
		self.stderr = stderr


class TestScripts(unittest.TestCase):
	def setUp(self):
		self.tmpdir = tempfile.mkdtemp(prefix="tlhr_pytests_")

	def tearDown(self):
		shutil.rmtree(self.tmpdir, ignore_errors=True)

	def _write(self, rel, content=""):
		path = os.path.join(self.tmpdir, rel)
		os.makedirs(os.path.dirname(path), exist_ok=True)
		with open(path, "w", encoding="utf-8") as fh:
			fh.write(content)
		return path

	def test_check_bg_pass_and_failure_branches(self):
		import check_bg

		self.assertEqual(check_bg.main(), 0)

		# Missing PIL returns 0 gracefully.
		real_import = __import__

		def broken_import(name, *args, **kwargs):
			if name == "PIL":
				raise ImportError("no pillow")
			return real_import(name, *args, **kwargs)

		with mock.patch("builtins.__import__", side_effect=broken_import):
			self.assertIsNone(check_bg._load_pil())
		with mock.patch.object(check_bg, "_load_pil", return_value=None):
			self.assertEqual(check_bg.check_assets(self.tmpdir), 0)

		# Missing favicon fails.
		assets = os.path.join(self.tmpdir, "assets")
		os.makedirs(assets, exist_ok=True)
		self._write("assets/readme.txt", "ignored")
		self.assertEqual(check_bg.check_assets(assets), 1)

		# Non-ICO file named favicon.ico fails.
		rgba = Image.new("RGBA", (32, 32), (255, 0, 0, 255))
		rgba.save(os.path.join(assets, "favicon.ico"), format="PNG")
		self.assertEqual(check_bg.check_assets(assets), 1)

		# Low-res ICO (<256) fails.
		rgba.save(os.path.join(assets, "favicon.ico"), format="ICO", sizes=[(32, 32)])
		self.assertEqual(check_bg.check_assets(assets), 1)

		# Corrupt ICO fails.
		self._write("assets/favicon.ico", "not-an-image")
		self.assertEqual(check_bg.check_assets(assets), 1)

		# Valid high-res ICO + RGB PNG (no alpha) + corrupt PNG fails.
		big = Image.new("RGBA", (256, 256), (255, 0, 0, 255))
		big.save(os.path.join(assets, "favicon.ico"), format="ICO", sizes=[(256, 256), (32, 32)])
		rgb = Image.new("RGB", (16, 16), (10, 20, 30))
		rgb.save(os.path.join(assets, "opaque.png"), format="PNG")
		self._write("assets/corrupt.png", "broken")
		self.assertEqual(check_bg.check_assets(assets), 1)

	def test_check_coverage_pass_and_fail(self):
		import check_coverage

		self.assertEqual(check_coverage.main(), 0)
		self._write("scripts/testing/helper.gd", "extends RefCounted\n")
		self._write("scripts/run_tests.gd", "extends SceneTree\n")
		self._write("scripts/gameplay/covered.gd", "extends RefCounted\n")
		self._write("scripts/gameplay/uncovered.gd", "extends RefCounted\n")
		self._write("tests/unit/test_covered.gd", 'load("res://scripts/gameplay/covered.gd")\n')
		self._write("tests/unit/notes.txt", "ignore")
		self.assertEqual(check_coverage.check_root(self.tmpdir), 1)
		os.remove(os.path.join(self.tmpdir, "scripts/gameplay/uncovered.gd"))
		self.assertEqual(check_coverage.check_root(self.tmpdir), 0)

	def test_check_fuzz_coverage_pass_and_fail(self):
		import check_fuzz_coverage

		self.assertEqual(check_fuzz_coverage.main(), 0)
		self._write("scripts/testing/guard.gd", "extends RefCounted\n")
		self._write("scripts/gameplay/a.gd", "extends RefCounted\n")
		self._write("scripts/gameplay/b.gd", "extends RefCounted\n")
		self._write("tests/fuzz/test_a_fuzz.gd", 'load("res://scripts/gameplay/a.gd")\n')
		self._write("tests/fuzz/readme.txt", "ignored")
		self.assertEqual(check_fuzz_coverage.check_root(self.tmpdir), 1)
		os.remove(os.path.join(self.tmpdir, "scripts/gameplay/b.gd"))
		self.assertEqual(check_fuzz_coverage.check_root(self.tmpdir), 0)

	def test_check_func_coverage_pass_and_fail(self):
		import check_func_coverage

		self.assertEqual(check_func_coverage.main(), 0)
		targets = [rel for rel, _, _ in check_func_coverage.iter_script_functions(ROOT)]
		self.assertFalse(any("testing/" in rel for rel in targets))
		self.assertTrue(any(rel.startswith("scripts/") for rel in targets))
		functions = [fn for _, fn, _ in check_func_coverage.iter_script_functions(ROOT)]
		self.assertIn("apply_to", functions)
		self.assertIn("_ready", functions)

		self._write("scripts/testing/ignored.gd", "func nope() -> void:\n\tpass\n")
		self._write("scripts/run_tests.gd", "func ignored() -> void:\n\tpass\n")
		self._write("scripts/a.gd", "func _ready() -> void:\n\tpass\nfunc tested() -> void:\n\tpass\nfunc missed() -> void:\n\tpass\n")
		self._write("scripts/b.gd", "func orphan_fn() -> void:\n\tpass\n")
		self._write("tests/unit/test_a.gd", 'load("res://scripts/a.gd")\ntested()\n')
		self._write("tests/unit/ignore.txt", "skip")
		self.assertEqual(check_func_coverage.check_root(self.tmpdir), 1)

	def test_check_deadcode_all_detectors(self):
		import check_deadcode

		self.assertEqual(check_deadcode.main(), 0)

		# Create repo with duplicate basename, orphaned .import, unwired script, and unused private func.
		self._write("project.godot", '[autoload]\nA="*res://scripts/a.gd"\n')
		self._write("scenes/main.tscn", 'path="res://scripts/a.gd"\n')
		self._write("scenes/ignored.txt", "skip")
		self._write("scripts/testing/guard.gd", "func run() -> void:\n\tpass\n")
		self._write("scripts/run_tests.gd", "func _init() -> void:\n\tpass\n")
		self._write(
			"scripts/a.gd",
			"func _ready() -> void:\n\t_used()\nfunc _used() -> void:\n\tpass\nfunc _dead_helper() -> void:\n\tpass\n",
		)
		self._write("scripts/sub/a.gd", "extends Node\n")
		self._write("scripts/sub/readme.txt", "skip")
		self._write("assets/ghost.png.import", "dangling")
		self.assertEqual(check_deadcode.scan_repo(self.tmpdir), 1)

		# Clean repo passes.
		clean = os.path.join(self.tmpdir, "clean")
		os.makedirs(os.path.join(clean, "scripts"), exist_ok=True)
		with open(os.path.join(clean, "project.godot"), "w", encoding="utf-8") as fh:
			fh.write('[autoload]\nA="*res://scripts/only.gd"\n')
		with open(os.path.join(clean, "scripts/only.gd"), "w", encoding="utf-8") as fh:
			fh.write("func _ready() -> void:\n\tpass\n")
		self.assertEqual(check_deadcode.scan_repo(clean), 0)

	def test_check_parse_all_branches(self):
		import check_parse

		targets = check_parse.collect_targets(ROOT)
		self.assertTrue(targets)
		self.assertTrue(all(t.endswith(".gd") for t in targets))
		self.assertTrue(any(t.startswith("scripts/") for t in targets))
		self.assertTrue(any(t.startswith("tests/") for t in targets))
		self.assertFalse(any("addons/" in t or "venv/" in t for t in targets))
		autoloads = check_parse.autoload_names(ROOT)
		self.assertTrue({"GameManager", "AudioManager", "SceneManager"} <= autoloads)

		# Empty temp dir: missing manifest + no targets.
		self.assertEqual(check_parse.autoload_names(self.tmpdir), set())
		self.assertEqual(check_parse.check_root(self.tmpdir, "godot"), 1)

		# check_file branches via mocked runner.
		self.assertTrue(check_parse.check_file("godot", ROOT, "a.gd", {"GameManager"}, runner=lambda *a, **k: _DummyProc(0)))
		self.assertFalse(
			check_parse.check_file(
				"godot", ROOT, "a.gd", {"GameManager"}, runner=lambda *a, **k: _DummyProc(1, stderr="Parse Error: bad")
			)
		)
		self.assertTrue(
			check_parse.check_file(
				"godot",
				ROOT,
				"a.gd",
				{"GameManager"},
				runner=lambda *a, **k: _DummyProc(1, stderr="noise\nIdentifier not found: GameManager\n"),
			)
		)
		self.assertFalse(
			check_parse.check_file(
				"godot",
				ROOT,
				"a.gd",
				{"GameManager"},
				runner=lambda *a, **k: _DummyProc(1, stderr="Identifier not found: MissingSymbol\n"),
			)
		)

		# check_root pass and fail with mocked runner.
		self._write("project.godot", '[autoload]\nGameManager="*res://scripts/a.gd"\n')
		self._write("scripts/a.gd", "extends Node\n")
		self._write("scripts/ignore.txt", "skip")
		self.assertEqual(check_parse.check_root(self.tmpdir, "godot", runner=lambda *a, **k: _DummyProc(0)), 0)
		self.assertEqual(
			check_parse.check_root(
				self.tmpdir, "godot", runner=lambda *a, **k: _DummyProc(1, stderr="Parse Error: oops")
			),
			1,
		)
		with mock.patch.object(check_parse, "check_root", return_value=0) as mocked_root:
			self.assertEqual(check_parse.main(), 0)
			mocked_root.assert_called_once()

	def test_serve_web_headers_and_server_lifecycle(self):
		import serve_web

		headers = []

		class _FakeHandler(serve_web.Handler):
			def __init__(self):
				pass

			def send_header(self, k, v):
				headers.append((k, v))

		with mock.patch.object(serve_web.http.server.SimpleHTTPRequestHandler, "end_headers", return_value=None):
			_FakeHandler().end_headers()
		self.assertIn(("Cross-Origin-Opener-Policy", "same-origin"), headers)
		self.assertIn(("Cross-Origin-Embedder-Policy", "require-corp"), headers)
		self.assertIn(("Cross-Origin-Resource-Policy", "same-origin"), headers)
		self.assertIn(("X-Content-Type-Options", "nosniff"), headers)
		self.assertIn(("X-Frame-Options", "DENY"), headers)
		self.assertIn(("Referrer-Policy", "no-referrer"), headers)
		self.assertIn(("Content-Security-Policy", serve_web.CSP_HEADER), headers)

		served = {"called": False, "addr": None}

		class _FakeServer:
			def __init__(self, addr, handler_cls):
				served["addr"] = addr
				self.handler_cls = handler_cls

			def __enter__(self):
				return self

			def __exit__(self, *args):
				return False

			def serve_forever(self):
				served["called"] = True

		with self.assertRaises(ValueError):
			serve_web.serve(os.path.join(self.tmpdir, "missing"), 8081, server_cls=_FakeServer)
		with self.assertRaises(ValueError):
			serve_web.serve(self.tmpdir, 0, server_cls=_FakeServer)

		serve_web.serve(self.tmpdir, 8081, server_cls=_FakeServer)
		self.assertTrue(served["called"])
		self.assertEqual(served["addr"], ("127.0.0.1", 8081))

		with mock.patch.object(serve_web, "serve") as mocked_serve:
			with mock.patch.dict(os.environ, {"WEB_DIR": self.tmpdir, "WEB_PORT": "9090", "WEB_HOST": "127.0.0.1"}):
				self.assertEqual(serve_web.main(), 0)
				mocked_serve.assert_called_once_with(self.tmpdir, 9090, host="127.0.0.1")

	def test_check_security_all_detectors(self):
		import check_security

		self.assertEqual(check_security.main(), 0)

		# Empty temp dir passes cleanly.
		self.assertEqual(check_security.scan_repo(self.tmpdir), 0)

		# Populate temp repo with forbidden GDScript sink, Python sink, bad workflows, and secret.
		self._write("scripts/bad.gd", 'func x():\n\tOS.execute("sh", [])\n')
		self._write("scripts/notes.txt", "ignored")
		self._write("scripts/check_security.py", "shell=True\n")
		self._write("scripts/bad.py", "import subprocess\nsubprocess.run(['ls'], shell=True)\n")
		self._write(".github/workflows/notes.txt", "ignored")
		self._write(
			".github/workflows/bad.yml",
			"jobs:\n  b:\n    steps:\n      - uses: ./local-action\n      - uses: actions/checkout@v4\n",
		)
		self._write(
			".github/workflows/no_persist.yml",
			"jobs:\n  b:\n    timeout-minutes: 5\n    steps:\n      - uses: actions/checkout@"
			+ ("a" * 40)
			+ "\n",
		)
		self._write("leaked.txt", "token = " + "ghp_" + ("A" * 36) + "\n")
		self._write("Makefile", "token = " + "ghp_" + ("B" * 36) + "\n")
		bin_path = os.path.join(self.tmpdir, "blob.bin")
		with open(bin_path, "wb") as fh:
			fh.write(b"\xff\xfe\x00\x80")

		self.assertEqual(check_security.scan_repo(self.tmpdir), 1)
		self.assertEqual(len(check_security.check_gdscript_sinks(self.tmpdir)), 1)
		self.assertEqual(len(check_security.check_python_sinks(self.tmpdir)), 1)
		self.assertGreaterEqual(len(check_security.check_workflows(self.tmpdir)), 3)
		self.assertEqual(len(check_security.check_secrets(self.tmpdir)), 1)

	def test_generate_sbom_all_branches(self):
		import json
		import generate_sbom

		# Missing manifest / requirements / web dir falls back cleanly.
		self.assertEqual(generate_sbom.read_project_version(self.tmpdir), "0.0.0")
		self.assertEqual(generate_sbom.parse_python_requirements(self.tmpdir), [])
		self.assertEqual(generate_sbom.collect_artifact_components(os.path.join(self.tmpdir, "missing")), [])

		self._write("project.godot", '[application]\nconfig/version="1.0.0"\n')
		self._write("scripts/requirements.txt", "# comment\ncoverage==7.17.5\nPillow==13.0.0\n")
		self._write("web/.nojekyll", "")
		self._write("web/index.html", "<html></html>")
		os.makedirs(os.path.join(self.tmpdir, "web", "subdir"), exist_ok=True)

		out_file = os.path.join(self.tmpdir, "out", "sbom.cdx.json")
		sbom = generate_sbom.write_sbom(
			self.tmpdir, out_file, commit_sha="abc1234", web_dir=os.path.join(self.tmpdir, "web")
		)
		self.assertEqual(sbom["bomFormat"], "CycloneDX")
		self.assertEqual(sbom["metadata"]["component"]["version"], "1.0.0")
		names = [c["name"] for c in sbom["components"]]
		self.assertIn("godot-engine", names)
		self.assertIn("coi-serviceworker", names)
		self.assertIn("Pillow", names)
		self.assertIn("index.html", names)
		with open(out_file, encoding="utf-8") as fh:
			loaded = json.load(fh)
		self.assertEqual(loaded["specVersion"], "1.5")

		# Exercise main() writing into tmpdir.
		main_out = os.path.join(self.tmpdir, "main_sbom.cdx.json")
		with mock.patch.dict(os.environ, {"SBOM_OUT": main_out, "GIT_SHA": "deadbee", "WEB_DIR": ""}):
			self.assertEqual(generate_sbom.main(), 0)
		self.assertTrue(os.path.isfile(main_out))

	def test_check_gd_coverage_all_branches(self):
		import json
		import check_gd_coverage as gdc

		# Comment stripping, bracket counting, and tab indentation helpers.
		self.assertEqual(gdc.strip_inline_comment("var s = 'a\\'#b' # tail").strip(), "var s = 'a\\'#b'")
		self.assertEqual(gdc.strip_inline_comment('var d = "x\\"#y"'), 'var d = "x\\"#y"')
		self.assertEqual(gdc.bracket_delta("foo('(\\')', \"{\\\"}\", [1])"), 0)
		self.assertEqual(gdc.leading_tabs("\t\tpass"), 2)

		# Instrument complex GDScript covering triple strings, multi-line sigs,
		# branches (if/elif/while), multi-line elif, else, match arms, continuations.
		sample = (
			'extends RefCounted\n'
			'var top := 1\n'
			'"""\n'
			'block doc\n'
			'"""\n'
			'static func f(\n'
			'\tx: int,\n'
			') -> int:\n'
			'\tvar a := 1 + \\\n'
			'\t\t2\n'
			'\tif x > 0: # positive\n'
			'\t\ta += x\n'
			'\telif x < -5:\n'
			'\t\ta -= 1\n'
			'\telif (\n'
			'\t\tx == 0\n'
			'\t):\n'
			'\t\ta += 0\n'
			'\telse:\n'
			'\t\ta = 0\n'
			'\twhile a > 10:\n'
			'\t\ta -= 1\n'
			'\tmatch a:\n'
			'\t\t1:\n'
			'\t\t\treturn 1\n'
			'\t\t_:\n'
			'\t\t\ta += 1\n'
			'\treturn a\n'
			'const END := 0\n'
		)
		inst, exec_lines, branch_lines = gdc.instrument_gdscript(sample, 0)
		self.assertIn("if GdCov.b(0, ", inst)
		self.assertIn("elif GdCov.b(0, ", inst)
		self.assertIn("while GdCov.b(0, ", inst)
		self.assertIn("GdCov.h(0, ", inst)
		self.assertGreater(len(exec_lines), 5)
		self.assertEqual(len(branch_lines), 3)

		# Missing scripts dir -> empty list & run_coverage returns 1.
		self.assertEqual(gdc.collect_core_scripts(self.tmpdir), [])
		self.assertEqual(gdc.run_coverage(self.tmpdir), 1)

		# Populate synthetic project layout for staging + mocked runner tests.
		self._write("project.godot", "[application]\n")
		self._write("build/ignored.txt", "skip")
		self._write("assets/icon.png", "png")
		self._write("scripts/notes.txt", "ignore")
		self._write("scripts/run_tests.gd", "extends SceneTree\n")
		self._write("scripts/testing/gut_orphan_guard.gd", "extends GutHookScript\n")
		self._write("scripts/gameplay/demo.gd", "extends RefCounted\nfunc ok(v: bool) -> int:\n\tif v:\n\t\treturn 1\n\treturn 0\n")
		core = gdc.collect_core_scripts(self.tmpdir)
		self.assertEqual(core, ["scripts/gameplay/demo.gd"])

		class FakeProc:
			def __init__(self, rc):
				self.returncode = rc

		# Import failure path.
		self.assertEqual(gdc.run_coverage(self.tmpdir, runner=lambda *a, **k: FakeProc(1)), 1)

		# GUT execution failure path.
		calls = {"n": 0}
		def fail_on_gut(*_a, **_k):
			calls["n"] += 1
			return FakeProc(0 if calls["n"] == 1 else 1)
		self.assertEqual(gdc.run_coverage(self.tmpdir, runner=fail_on_gut), 1)

		# Low line coverage failure, low branch coverage failure, and full pass + LCOV/JSON output.
		def make_hit_runner(lines_list, branches_list):
			def _run(cmd, **_kwargs):
				if "--import" in cmd:
					return FakeProc(0)
				out_p = _kwargs["env"]["TLHR_GDCOV_OUT"]
				with open(out_p, "w", encoding="utf-8") as fh:
					json.dump({"lines": lines_list, "branches": branches_list}, fh)
				return FakeProc(0)
			return _run

		self.assertEqual(gdc.run_coverage(self.tmpdir, min_line_pct=90.0, runner=make_hit_runner([], [])), 1)
		self.assertEqual(
			gdc.run_coverage(self.tmpdir, min_line_pct=50.0, min_branch_pct=90.0, runner=make_hit_runner(["0:3", "0:4", "0:5"], ["0:3:T"])),
			1,
		)
		lcov_out = os.path.join(self.tmpdir, "cov_out", "gd.lcov")
		json_out = os.path.join(self.tmpdir, "cov_out", "gd.json")
		self.assertEqual(
			gdc.run_coverage(
				self.tmpdir,
				min_line_pct=80.0,
				min_branch_pct=80.0,
				lcov_path=lcov_out,
				json_path=json_out,
				runner=make_hit_runner(["0:3", "0:4", "0:5"], ["0:3:T", "0:3:F"]),
			),
			0,
		)
		self.assertTrue(os.path.isfile(lcov_out))
		self.assertTrue(os.path.isfile(json_out))
		with open(lcov_out, encoding="utf-8") as fh:
			self.assertIn("BRDA:3,0,0,1", fh.read())

		with mock.patch.object(gdc, "run_coverage", return_value=0) as mocked:
			self.assertEqual(gdc.main(), 0)
			mocked.assert_called_once()


if __name__ == "__main__":
	unittest.main()
