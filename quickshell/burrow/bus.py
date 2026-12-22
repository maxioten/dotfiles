#!/usr/bin/env python3
"""Burrow's doorbell: answers other apps on the session bus.

  org.freedesktop.impl.portal.desktop.burrow   "choose a file" / "save as" / "choose a folder" windows (xdg-desktop-portal FileChooser)
  org.freedesktop.FileManager1                 "show in folder" from browsers and other apps

Each request opens a Burrow picker window (qs -c burrow ipc call burrow pick JSON); Burrow writes the answer to a small file
that this script watches. Started on demand by D-Bus (~/.local/share/dbus-1/services/); quits after 10 idle minutes.
"""
import json, os, subprocess, sys, tempfile, urllib.parse, uuid

import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

LAUNCH = os.path.expanduser("~/.local/bin/burrow")
RUN = os.path.join(os.environ.get("XDG_RUNTIME_DIR", tempfile.gettempdir()), "burrow-picks")
os.makedirs(RUN, mode=0o700, exist_ok=True)

XML = """
<node>
  <interface name="org.freedesktop.impl.portal.FileChooser">
    <method name="OpenFile">
      <arg type="o" name="handle" direction="in"/><arg type="s" name="app_id" direction="in"/><arg type="s" name="parent_window" direction="in"/>
      <arg type="s" name="title" direction="in"/><arg type="a{sv}" name="options" direction="in"/>
      <arg type="u" name="response" direction="out"/><arg type="a{sv}" name="results" direction="out"/>
    </method>
    <method name="SaveFile">
      <arg type="o" name="handle" direction="in"/><arg type="s" name="app_id" direction="in"/><arg type="s" name="parent_window" direction="in"/>
      <arg type="s" name="title" direction="in"/><arg type="a{sv}" name="options" direction="in"/>
      <arg type="u" name="response" direction="out"/><arg type="a{sv}" name="results" direction="out"/>
    </method>
    <method name="SaveFiles">
      <arg type="o" name="handle" direction="in"/><arg type="s" name="app_id" direction="in"/><arg type="s" name="parent_window" direction="in"/>
      <arg type="s" name="title" direction="in"/><arg type="a{sv}" name="options" direction="in"/>
      <arg type="u" name="response" direction="out"/><arg type="a{sv}" name="results" direction="out"/>
    </method>
  </interface>
  <interface name="org.freedesktop.FileManager1">
    <method name="ShowFolders"><arg type="as" name="URIs" direction="in"/><arg type="s" name="StartupId" direction="in"/></method>
    <method name="ShowItems"><arg type="as" name="URIs" direction="in"/><arg type="s" name="StartupId" direction="in"/></method>
    <method name="ShowItemProperties"><arg type="as" name="URIs" direction="in"/><arg type="s" name="StartupId" direction="in"/></method>
  </interface>
</node>"""
REQ_XML = """<node><interface name="org.freedesktop.impl.portal.Request"><method name="Close"/></interface></node>"""

node = Gio.DBusNodeInfo.new_for_xml(XML)
req_node = Gio.DBusNodeInfo.new_for_xml(REQ_XML)
loop = GLib.MainLoop()
busy = {}            # pick id -> {...}
idle_id = [0]


def log(*a):
    print("burrow-bus:", *a, file=sys.stderr, flush=True)


def keep_alive():
    if idle_id[0]:
        GLib.source_remove(idle_id[0])
    idle_id[0] = GLib.timeout_add_seconds(600, lambda: (not busy and loop.quit()) or True)


def path_of(uri):
    return urllib.parse.unquote(urllib.parse.urlparse(uri).path) if uri.startswith("file://") else uri


def ensure_burrow():
    r = subprocess.run(["qs", "-c", "burrow", "ipc", "call", "burrow", "status"], capture_output=True)
    if r.returncode:
        subprocess.Popen(["qs", "-c", "burrow"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        for _ in range(60):
            GLib.usleep(100000)
            if subprocess.run(["qs", "-c", "burrow", "ipc", "call", "burrow", "status"], capture_output=True).returncode == 0:
                break


def ipc(*args):
    ensure_burrow()
    return subprocess.run(["qs", "-c", "burrow", "ipc", "call", "burrow", *args], capture_output=True, text=True)


def unbytes(v):
    if v is None:
        return ""
    b = bytes(v)
    return b.rstrip(b"\0").decode("utf-8", "replace")


def start_pick(kind, handle, app_id, title, opts, inv):
    pid = uuid.uuid4().hex[:12]
    out = os.path.join(RUN, pid + ".json")
    filters = []
    for name, rules in opts.get("filters", []) or []:
        filters.append({"name": name, "globs": [p for t, p in rules if t == 0], "mimes": [p for t, p in rules if t == 1]})
    cur_filter = -1
    if opts.get("current_filter"):
        cf = opts["current_filter"]
        for i, f in enumerate(opts.get("filters", []) or []):
            if f[0] == cf[0]:
                cur_filter = i
        if cur_filter < 0:
            filters.append({"name": cf[0], "globs": [p for t, p in cf[1] if t == 0], "mimes": [p for t, p in cf[1] if t == 1]})
            cur_filter = len(filters) - 1
    folder = unbytes(opts.get("current_folder"))
    cur_file = unbytes(opts.get("current_file"))
    if cur_file and not folder:
        folder = os.path.dirname(cur_file)
    spec = {
        "id": pid, "out": out, "title": title or "", "app": app_id or "",
        "mode": kind if kind != "open" else ("folder" if opts.get("directory") else "open"),
        "multiple": bool(opts.get("multiple")), "accept": (opts.get("accept_label") or "").replace("_", ""),
        "filters": filters, "filter": cur_filter, "folder": folder if folder and os.path.isdir(folder) else "",
        "name": opts.get("current_name") or (os.path.basename(cur_file) if cur_file else ""),
        "files": [os.path.basename(unbytes(f)) for f in (opts.get("files") or [])],
    }
    log("pick", kind, app_id, json.dumps(spec)[:300])

    reg = [0]

    def on_req(conn, sender, path, iface, method, params, minv):
        if method == "Close":
            ipc("unpick", pid)
            finish({"ok": False})
            minv.return_value(None)

    try:
        reg[0] = conn.register_object(handle, req_node.interfaces[0], on_req, None, None)
    except Exception as e:
        log("request object:", e)

    def finish(res):
        if pid not in busy:
            return
        b = busy.pop(pid)
        if b["watch"]:
            GLib.source_remove(b["watch"])
        if reg[0]:
            conn.unregister_object(reg[0])
        try:
            os.remove(out)
        except OSError:
            pass
        if not res.get("ok"):
            inv.return_value(GLib.Variant("(ua{sv})", (1, {})))
            keep_alive()
            return
        paths = res.get("paths", [])
        uris = ["file://" + urllib.parse.quote(p) for p in paths]
        results = {"uris": GLib.Variant("as", uris), "writable": GLib.Variant("b", True)}
        fi = res.get("filter", -1)
        if 0 <= fi < len(filters):
            f = filters[fi]
            results["current_filter"] = GLib.Variant("(sa(us))", (f["name"], [(0, g) for g in f["globs"]] + [(1, m) for m in f["mimes"]]))
        inv.return_value(GLib.Variant("(ua{sv})", (0, results)))
        keep_alive()

    def poll():
        if os.path.exists(out):
            try:
                res = json.load(open(out))
            except Exception:
                return True
            finish(res)
            return False
        return True

    busy[pid] = {"watch": GLib.timeout_add(120, poll)}
    r = ipc("pick", json.dumps(spec))
    if r.returncode:
        log("couldn't open burrow:", r.stderr.strip())
        finish({"ok": False})


def on_call(c, sender, path, iface, method, params, inv):
    keep_alive()
    a = params.unpack()
    try:
        if iface == "org.freedesktop.impl.portal.FileChooser":
            handle, app_id, parent, title, opts = a
            start_pick({"OpenFile": "open", "SaveFile": "save", "SaveFiles": "savefiles"}[method], handle, app_id, title, opts, inv)
            return
        uris = a[0]
        if method == "ShowFolders":
            for u in uris[:8]:
                subprocess.Popen([LAUNCH, path_of(u)], start_new_session=True)
        elif method == "ShowItems":
            for u in uris[:8]:
                subprocess.Popen([LAUNCH, path_of(u)], start_new_session=True)       # a file opens its folder with it picked
        elif method == "ShowItemProperties":
            ipc("props", path_of(uris[0])) if uris else None
        inv.return_value(None)
    except Exception as e:
        log("error:", method, e)
        inv.return_dbus_error("org.freedesktop.DBus.Error.Failed", str(e))


conn = Gio.bus_get_sync(Gio.BusType.SESSION, None)
for itf in node.interfaces:
    conn.register_object("/org/freedesktop/portal/desktop" if "portal" in itf.name else "/org/freedesktop/FileManager1", itf, on_call, None, None)
owned = []
for name in ("org.freedesktop.impl.portal.desktop.burrow", "org.freedesktop.FileManager1"):
    owned.append(Gio.bus_own_name_on_connection(conn, name, Gio.BusNameOwnerFlags.REPLACE | Gio.BusNameOwnerFlags.ALLOW_REPLACEMENT,
                                                 lambda c, n: log("got", n), lambda c, n: log("lost", n)))
keep_alive()
loop.run()
