import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SCRIPTS = os.path.join(ROOT, "scripts")
if SCRIPTS not in sys.path:
	sys.path.insert(0, SCRIPTS)


class TestScripts(unittest.TestCase):
	def test_check_bg(self):
		import check_bg
		self.assertEqual(check_bg.main(), 0)

	def test_check_coverage(self):
		import check_coverage
		self.assertEqual(check_coverage.main(), 0)

	def test_check_fuzz_coverage(self):
		import check_fuzz_coverage
		self.assertEqual(check_fuzz_coverage.main(), 0)

	def test_check_func_coverage(self):
		import check_func_coverage
		self.assertEqual(check_func_coverage.main(), 0)
		# The orphan guard is a test helper wired up by the Makefile, so it
		# is not part of the script function sweep.
		targets = [rel for rel, _, _ in check_func_coverage.iter_script_functions(ROOT)]
		self.assertFalse(any("testing/" in rel for rel in targets))
		self.assertTrue(any(rel.startswith("scripts/") for rel in targets))
		functions = [fn for _, fn, _ in check_func_coverage.iter_script_functions(ROOT)]
		self.assertIn("apply_to", functions)
		self.assertIn("_ready", functions)

	def test_check_deadcode(self):
		import check_deadcode
		self.assertEqual(check_deadcode.main(), 0)

	def test_check_parse_collects_scripts_and_tests(self):
		import check_parse
		targets = check_parse.collect_targets(ROOT)
		self.assertTrue(targets)
		self.assertTrue(all(t.endswith(".gd") for t in targets))
		self.assertTrue(any(t.startswith("scripts/") for t in targets))
		self.assertTrue(any(t.startswith("tests/") for t in targets))
		self.assertFalse(any("addons/" in t or "venv/" in t for t in targets))
		autoloads = check_parse.autoload_names(ROOT)
		self.assertTrue({"GameManager", "AudioManager", "SceneManager"} <= autoloads)

	def test_serve_web_importable(self):
		import serve_web
		self.assertTrue(hasattr(serve_web, "Handler"))


if __name__ == "__main__":
	unittest.main()