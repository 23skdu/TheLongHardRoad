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

	def test_check_deadcode(self):
		import check_deadcode
		self.assertEqual(check_deadcode.main(), 0)

	def test_serve_web_importable(self):
		import serve_web
		self.assertTrue(hasattr(serve_web, "Handler"))


if __name__ == "__main__":
	unittest.main()