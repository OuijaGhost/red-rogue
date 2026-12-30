#!/usr/bin/env python3
"""Adds Red Rogue to Steam as a non-Steam game, keeping every shortcut that is already there.

    steam_shortcut.py <launcher> [--art <folder>] [--layout <file>]... [--steam <folder>] [--dry-run]

<launcher> is redrogue.sh. --art names a folder that may hold redrogue_p.png (cover),
redrogue_header.png, redrogue_hero.png, redrogue_logo.png and redrogue_icon.png.
--layout names a Steam controller layout from steam-input/ to use for the shortcut, and can be
given once for each kind of controller (Steam Deck, Xbox, PlayStation); a layout already chosen
for it in Steam is left alone.

Steam must not be running: it writes its own copy of the shortcut list when it closes.
The old list is copied to shortcuts.vdf.bak-<time> before anything is written, and the file
is left alone if it does not read back exactly as it was written.
"""
import argparse, glob, os, shutil, struct, sys, time, zlib

NAME = "Red Rogue"


def parse(b, i):
    """Reads one map of Steam's binary "vdf" format from position i. Returns (fields, next position).

    Each field is a type byte, a name ending in a zero byte, and a value: type 0 is another map,
    1 a string ending in a zero byte, 2 a 32 bit number. A lone type 8 ends the map.
    Fields are kept as a list of (type, name, value), so their order survives being written back."""
    out = []
    while True:
        t = b[i]; i += 1
        if t == 8:
            return out, i
        e = b.index(b"\0", i); key = b[i:e].decode("utf-8"); i = e + 1
        if t == 0:
            val, i = parse(b, i)
        elif t == 1:
            e = b.index(b"\0", i); val = b[i:e]; i = e + 1
        elif t == 2:
            val = struct.unpack("<I", b[i:i + 4])[0]; i += 4
        else:
            raise ValueError("unknown field type %d" % t)
        out.append((t, key, val))


def dump(items):
    """The reverse of parse()."""
    o = b""
    for t, key, val in items:
        o += bytes([t]) + key.encode("utf-8") + b"\0"
        if t == 0:
            o += dump(val)
        elif t == 1:
            o += val + b"\0"
        else:
            o += struct.pack("<I", val)
    return o + b"\x08"


def field(entry, name):
    """The value of a field by its lower case name, or None. Steam varies the case of names."""
    for t, key, val in entry:
        if key.lower() == name:
            return val
    return None


def steam_running():
    for p in glob.glob("/proc/[0-9]*/comm"):
        try:
            if open(p).read().strip() == "steam":
                return True
        except OSError:
            pass
    return False


def set_layout(steam, layout, dry):
    """Copies the layout into Steam's templates and picks it for the shortcut, by name."""
    name = os.path.basename(layout)
    dst = os.path.join(steam, "controller_base", "templates", name)
    print("layout:", name, "->", dst)
    if not dry:
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(layout, dst)
    # the layout says which kind of controller it is for; Steam keeps one list of choices for each kind
    kind = "controller_neptune"
    for line in open(layout, encoding="utf-8"):
        parts = line.split('"')
        if len(parts) >= 4 and parts[1] == "controller_type":
            kind = parts[3]
            break
    pattern = os.path.join(steam, "steamapps", "common", "Steam Controller Configs", "*", "config",
                           "configset_%s.vdf" % kind)
    for path in glob.glob(pattern):
        text = open(path, encoding="utf-8").read()
        if '"%s"' % NAME.lower() in text.lower():
            print("a layout is already chosen in", path)
            continue
        end = text.rstrip().rfind("}")
        if end < 0:
            print("skipped (not understood):", path)
            continue
        entry = '\t"%s"\n\t{\n\t\t"template"\t\t"%s"\n\t}\n' % (NAME.lower(), name)
        print("choosing the layout in", path)
        if not dry:
            shutil.copy2(path, path + ".bak-%d" % int(time.time()))
            with open(path + ".tmp", "w", encoding="utf-8", newline="") as f:
                f.write(text[:end] + entry + text[end:])
            os.replace(path + ".tmp", path)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("launcher")
    ap.add_argument("--art")
    ap.add_argument("--layout", action="append", default=[])
    ap.add_argument("--steam", default=os.path.expanduser("~/.steam/steam"))
    ap.add_argument("--dry-run", action="store_true")
    a = ap.parse_args()

    launcher = os.path.abspath(a.launcher)
    if not os.path.isfile(launcher):
        sys.exit("launcher not found: " + launcher)
    exe = '"%s"' % launcher
    start = '"%s/"' % os.path.dirname(launcher)
    # the id Steam tools give a non-Steam game: a checksum of its command and name, top bit set.
    # library pictures are found by this number
    appid = zlib.crc32((exe + NAME).encode()) | 0x80000000

    configs = sorted(glob.glob(os.path.join(a.steam, "userdata", "*", "config")))
    # user "0" is not a real account
    configs = [c for c in configs if os.path.basename(os.path.dirname(c)) != "0"]
    if not configs:
        sys.exit("no Steam user found under " + a.steam)
    if not a.dry_run and steam_running():
        sys.exit("Steam is running. Close it first, then run this again.")

    for cfg in configs:
        path = os.path.join(cfg, "shortcuts.vdf")
        if os.path.exists(path):
            raw = open(path, "rb").read()
            root, end = parse(raw, 0)
            if end != len(raw) or dump(root) != raw:
                print("skipped (could not read it back exactly):", path)
                continue
        else:
            raw = None
            root = [(0, "shortcuts", [])]
        entries = root[0][2]

        grid = os.path.join(cfg, "grid")
        icon = ""
        art = {}
        if a.art:
            for suffix, src in (("p.png", "redrogue_p.png"), (".png", "redrogue_header.png"),
                                ("_hero.png", "redrogue_hero.png"), ("_logo.png", "redrogue_logo.png"),
                                ("_icon.png", "redrogue_icon.png")):
                s = os.path.join(a.art, src)
                if os.path.isfile(s):
                    art[os.path.join(grid, "%d%s" % (appid, suffix))] = s
            if os.path.isfile(os.path.join(a.art, "redrogue_icon.png")):
                icon = os.path.join(grid, "%d_icon.png" % appid)

        found = None
        for _, _, e in entries:
            if field(e, "appid") == appid or (field(e, "appname") or b"").decode("utf-8", "replace") == NAME:
                found = e
        if found is not None:
            print("already in the list:", path)
            appid_here = field(found, "appid")
            if appid_here != appid:
                # keep the entry as it is; put the art under the id it already has
                art = {k.replace(str(appid), str(appid_here)): v for k, v in art.items()}
        else:
            entries.append((0, str(max([int(i) for _, i, _ in entries if i.isdigit()] + [-1]) + 1), [
                (2, "appid", appid), (1, "AppName", NAME.encode()), (1, "Exe", exe.encode()),
                (1, "StartDir", start.encode()), (1, "icon", icon.encode()), (1, "ShortcutPath", b""),
                (1, "LaunchOptions", b""), (2, "IsHidden", 0), (2, "AllowDesktopConfig", 1),
                (2, "AllowOverlay", 1), (2, "OpenVR", 0), (2, "Devkit", 0), (1, "DevkitGameID", b""),
                (2, "DevkitOverrideAppID", 0), (2, "LastPlayTime", 0), (1, "FlatpakAppID", b""),
                (0, "tags", []),
            ]))
            new = dump(root)
            check, end = parse(new, 0)
            assert end == len(new) and len(check[0][2]) == len(entries)
            print("%s: %d shortcuts, adding %s" % (path, len(entries) - 1, NAME))
            if not a.dry_run:
                if raw is not None:
                    shutil.copy2(path, path + ".bak-%d" % int(time.time()))
                with open(path + ".tmp", "wb") as f:
                    f.write(new)
                os.replace(path + ".tmp", path)

        for dst, src in art.items():
            print("art:", os.path.basename(src), "->", dst)
            if not a.dry_run:
                os.makedirs(grid, exist_ok=True)
                shutil.copyfile(src, dst)

    for layout in a.layout:
        if os.path.isfile(layout):
            set_layout(a.steam, layout, a.dry_run)
        else:
            print("layout not found:", layout)

    print("dry run, nothing written" if a.dry_run else "done")


if __name__ == "__main__":
    main()
