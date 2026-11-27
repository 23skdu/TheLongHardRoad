"""Serve the web build locally on loopback with COOP/COEP and security headers."""

import functools
import http.server
import os
import socketserver

CSP_HEADER = (
	"default-src 'self'; "
	"script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval' blob:; "
	"worker-src 'self' blob:; "
	"style-src 'self' 'unsafe-inline'; "
	"img-src 'self' data: blob:; "
	"connect-src 'self' blob:; "
	"media-src 'self' blob:; "
	"object-src 'none'; "
	"base-uri 'self'; "
	"frame-ancestors 'none'"
)


class Handler(http.server.SimpleHTTPRequestHandler):
	def end_headers(self):
		self.send_header("Cross-Origin-Opener-Policy", "same-origin")
		self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
		self.send_header("Cross-Origin-Resource-Policy", "same-origin")
		self.send_header("X-Content-Type-Options", "nosniff")
		self.send_header("X-Frame-Options", "DENY")
		self.send_header("Referrer-Policy", "no-referrer")
		self.send_header("Permissions-Policy", "camera=(), microphone=(), geolocation=()")
		self.send_header("Content-Security-Policy", CSP_HEADER)
		super().end_headers()


def serve(
	directory: str = "build/web",
	port: int = 8080,
	host: str = "127.0.0.1",
	server_cls=socketserver.TCPServer,
) -> None:
	if not os.path.isdir(directory):
		raise ValueError("Web directory does not exist: %s" % directory)
	if not (1 <= port <= 65535):
		raise ValueError("Invalid port: %d" % port)
	handler_factory = functools.partial(Handler, directory=directory)
	with server_cls((host, port), handler_factory) as httpd:
		print("Serving %s at http://%s:%d" % (directory, host, port))
		httpd.serve_forever()


def main() -> int:
	directory = os.environ.get("WEB_DIR", "build/web")
	port = int(os.environ.get("WEB_PORT", "8080"))
	host = os.environ.get("WEB_HOST", "127.0.0.1")
	serve(directory, port, host=host)
	return 0


if __name__ == "__main__":
	main()
