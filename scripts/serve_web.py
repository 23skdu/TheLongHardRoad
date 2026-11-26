"""Serve the web build with COOP/COEP headers."""

import http.server
import os
import socketserver


class Handler(http.server.SimpleHTTPRequestHandler):
	def end_headers(self):
		self.send_header("Cross-Origin-Opener-Policy", "same-origin")
		self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
		super().end_headers()


if __name__ == "__main__":
	directory = os.environ.get("WEB_DIR", "build/web")
	os.chdir(directory)
	with socketserver.TCPServer(("", 8080), Handler) as httpd:
		print("Serving", directory, "on :8080")
		httpd.serve_forever()