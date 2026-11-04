"""Emit a structured application log for each request to /emit."""

import json
import os
import re
import sys
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlsplit


LOG_FILE = Path(os.environ.get("LOG_FILE", "/logs/app.log"))
REQUEST_ID = re.compile(r"^[A-Za-z0-9_-]{1,80}$")


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        url = urlsplit(self.path)
        if url.path == "/health":
            self.reply(200, {"status": "ok"})
            return
        if url.path != "/emit":
            self.reply(404, {"error": "not found"})
            return

        request_id = parse_qs(url.query).get("request_id", [""])[0]
        if not REQUEST_ID.fullmatch(request_id):
            self.reply(400, {"error": "request_id must be 1-80 letters, digits, _ or -"})
            return

        event = {
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "level": "INFO",
            "service": "checkout-api",
            "environment": os.environ.get("APP_ENV", "lab"),
            "version": os.environ.get("APP_VERSION", "1.0.0"),
            "request_id": request_id,
            "message": "known checkout request processed",
        }
        line = json.dumps(event, separators=(",", ":"))
        LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
        with LOG_FILE.open("a", encoding="utf-8") as handle:
            handle.write(line + "\n")
        print(line, file=sys.stdout, flush=True)
        self.reply(200, event)

    def reply(self, status, body):
        encoded = json.dumps(body).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(encoded)))
        self.end_headers()
        self.wfile.write(encoded)

    def log_message(self, format, *args):
        pass


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
