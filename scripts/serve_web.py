"""Serve the web build with COOP/COEP headers."""

import http.server
import os
import socketserver


class Handler(http.server.SimpleHTTPRequestHandler):
	def end_headers(self):
		self.send_header("Cross-Origin-Opener-Policy", "same-origin")
		self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
		super().end_headers()


def serve(directory: str = "build/web", port: int = 8080, server_cls=socketserver.TCPServer) -> None:
	os.chdir(directory)
	with server_cls(("", port), Handler) as httpd:
		print("Serving", directory, "on :%d" % port)
		httpd.serve_forever()


def main() -> int:
	directory = os.environ.get("WEB_DIR", "build/web")
	port = int(os.environ.get("WEB_PORT", "8080"))
	serve(directory, port)
	return 0


if __name__ == "__main__":
	main()
