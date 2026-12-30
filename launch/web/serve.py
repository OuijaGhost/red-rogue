#!/usr/bin/env python3
"""Serves this folder to this computer only and opens the game in the browser.

Browsers do not let a page read game.swf or Ruffle straight from a folder, so the page
has to come from a web server - this is a small one that needs no internet connection.

    python serve.py [port] [--lan] [--no-browser]

With --lan, phones and other devices on the same network can open the game too, at the
address it prints. Without it only this computer can. Stop it with Ctrl+C.
"""
import functools, http.server, os, socket, sys, threading, webbrowser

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
        lan = "--lan" in sys.argv
        server = http.server.ThreadingHTTPServer(("0.0.0.0" if lan else "127.0.0.1", port), handler)
    except OSError as e:
        sys.exit("could not use port %d (%s) - try: python serve.py %d" % (port, e, port + 1))
    url = "http://127.0.0.1:%d/" % port
    print("Red Rogue is at %s  (Ctrl+C to stop)" % url)
    if lan:
        # the address this computer has on the network: no data is sent, the socket is only asked
        # which address it would use
        try:
            probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            # 192.0.2.1 is an address set aside for documentation, so it belongs to nobody
            probe.connect(("192.0.2.1", 9))
            print("On a phone on the same network: http://%s:%d/" % (probe.getsockname()[0], port))
            probe.close()
        except OSError:
            print("On a phone on the same network: http://<this computer's address>:%d/" % port)
    if "--no-browser" not in sys.argv:
        threading.Timer(0.5, webbrowser.open, [url]).start()
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
