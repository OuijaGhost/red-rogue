#!/usr/bin/env python3
"""Serves this folder to this computer only and opens the game in the browser.

Browsers do not let a page read game.swf or Ruffle straight from a folder, so the page
has to come from a web server - this is a small one that needs no internet connection.

    python serve.py [port]

Stop it with Ctrl+C.
"""
import functools, http.server, os, sys, threading, webbrowser

here = os.path.dirname(os.path.abspath(__file__))
args = [a for a in sys.argv[1:] if not a.startswith("--")]
port = int(args[0]) if args else 8189


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = dict(http.server.SimpleHTTPRequestHandler.extensions_map,
                          **{".wasm": "application/wasm", ".swf": "application/x-shockwave-flash"})

    def log_message(self, *args):
        pass


def main():
    handler = functools.partial(Handler, directory=here)
    try:
        server = http.server.ThreadingHTTPServer(("127.0.0.1", port), handler)
    except OSError as e:
        sys.exit("could not use port %d (%s) - try: python serve.py %d" % (port, e, port + 1))
    url = "http://127.0.0.1:%d/" % port
    print("Red Rogue is at %s  (Ctrl+C to stop)" % url)
    if "--no-browser" not in sys.argv:
        threading.Timer(0.5, webbrowser.open, [url]).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
