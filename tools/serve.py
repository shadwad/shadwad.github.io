#!/usr/bin/env python3
"""Serve dist/ for local development, as a real static host does: an unknown address gets the
site's own 404.html, with the 404 status. (python3 -m http.server shows its plain error page.)

  serve.py [DIR] [PORT]        defaults: dist, 8000
"""

import http.server
import os
import sys


def handler_for(directory):
    class Handler(http.server.SimpleHTTPRequestHandler):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, directory=directory, **kwargs)

        def send_error(self, code, message=None, explain=None):
            page = os.path.join(directory, "404.html")
            if code != 404 or not os.path.isfile(page):
                return super().send_error(code, message, explain)
            with open(page, "rb") as f:
                body = f.read()
            self.send_response(404)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(body)

    return Handler


if __name__ == "__main__":
    directory = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "dist")
    port = int(sys.argv[2]) if len(sys.argv) > 2 else 8000
    with http.server.ThreadingHTTPServer(("127.0.0.1", port), handler_for(directory)) as server:
        print(f"serving {directory} at http://localhost:{port}/")
        server.serve_forever()
