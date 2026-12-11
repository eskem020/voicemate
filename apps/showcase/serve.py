"""Preview the static showcase, including its Vercel download redirects."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parent
REDIRECTS = {r['source']: r['destination'] for r in json.loads((ROOT/'vercel.json').read_text())['redirects']}

class Handler(SimpleHTTPRequestHandler):
    def redirect(self):
        destination = REDIRECTS.get(urlsplit(self.path).path)
        if destination:
            self.send_response(307)
            self.send_header('Location', destination)
            self.end_headers()
            return True
        return False

    def do_GET(self):
        if not self.redirect(): super().do_GET()

    def do_HEAD(self):
        if not self.redirect(): super().do_HEAD()

if __name__ == '__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--port', type=int, default=8000)
    args=parser.parse_args()
    server=ThreadingHTTPServer(('127.0.0.1',args.port),partial(Handler,directory=str(ROOT/'public')))
    print(f'VoiceMate showcase: http://127.0.0.1:{args.port}',flush=True)
    server.serve_forever()
