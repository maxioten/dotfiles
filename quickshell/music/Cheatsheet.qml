// Shortcut list (Super + /): a spell book, one topic per spread, "everyday" first. Type to search all of them.
// The keyboard under it presses the keys of the line you point at.
// Hand-written from ~/.config/hypr/config/keybinds.lua (hyprctl can't say what a bind does),
// so update the `groups` list below when you add or change a bind.
// Row: [keys, what it does, place on the everyday page (optional)]. Keys split into keycaps on spaces;
// "_" keeps words in one keycap ("power_button"), "/" between spaces means "or" ("Enter / Space"), "slash" is the / key.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "pixelui" // PIXEL

Scope {
    id: cs
    required property var theme     // the overview's ShellRoot (palette + font)

    property bool open: false
    property bool shown: false
    property string query: ""
    property int page: 0
    function toggle() { if (open) close(); else { query = ""; dir = 0; page = 0; sel = 0; left = right = view; shown = true; open = true; } }
    function close() { open = false; }
    function turn(d) { go((page + d + pages.length) % pages.length, d); }
    function go(i, d) {                     // leaf through to a topic
        if (i === page && !needle) return;
        dir = needle ? 0 : d || (i > page ? 1 : -1); query = ""; page = i; sel = 0; Cute.sfx("tick", 0.7);
        dir = 0;
    }
    property int dir: 0                     // which way the page is turning
    property int sel: 0                     // the chosen line
    property var left: view                 // what is printed on the two pages; they change one after the other while a page turns
    property var right: view
    onViewChanged: {
        sel = 0;
        if (dir && open) { if (dir > 0) right = view; else left = view; leaf.way = dir; leaf.restart(); }
        else { leaf.stop(); left = right = view; }
    }
    readonly property int most: 18          // lines that fit on two pages
    function onLeft(v) { return Math.min(8, Math.ceil(Math.min(most, v.rows.length) / 2)); }
    readonly property string keysNow: view.rows[sel] ? view.rows[sel][0] : ""
    readonly property var lit: {            // keys of the chosen line, as they are called on the little keyboard
        let o = {};
        for (let k of keysNow.split(" ")) {
            if (k === "/" || !k) continue;
            if (k === "arrow_keys") o["←"] = o["→"] = o["↑"] = o["↓"] = 1;
            else if (/^1–/.test(k)) for (let d of "123456789" + (k === "1–0" ? "0" : "")) o[d] = 1;
            else if (k === "slash") o["/"] = 1;
            else if (k === "volume_keys") o["vol"] = 1;
            else if (k === "media_keys") o["play"] = 1;
            else if (k === "mic_key") o["mic"] = 1;
            else if (k === "power_button") o["pwr"] = 1;
            else if (/swipe/.test(k)) o["pad"] = 1;
            else if (/drag|click|scroll/.test(k)) o["mouse"] = 1;
            else if (k === "[") o["["] = o["]"] = 1;
            else o[k.length === 1 ? k.toLowerCase() : k] = 1;
        }
        return o;
    }
    property int beat: 0
    Timer { running: cs.open; repeat: true; interval: 300; onTriggered: cs.beat++ }
    onKeysNowChanged: beat = 0
    function isDown(k) { let t = beat % 6; return lit[k] ? t > 0 && t < 5 && (t > 1 || !!modColor[k] || !keysNow.split(" ").some(x => modColor[x])) : false; }      // Super first, then the rest


    readonly property var groups: [
        { icon: "love", name: "apps", hint: "open the things you use", tint: "#ffb38f", rows: [
            ["Super D", "find and open an app", 1],
            ["Super Enter", "terminal", 3],
            ["Super X", "drop-down terminal"],
            ["Super F", "browser", 2],
            ["Super E", "files", 4]] },
        { icon: "pencil", name: "little tools", hint: "small pop-ups; press the same keys again to close", tint: "#ff9fd0", rows: [
            ["Super J", "write a quick note", 10],
            ["Shift Enter", "new line in a quick note"],
            ["Super Shift J", "all my notes"],
            ["Super Shift E", "how was today? (mood check-in)"],
            ["Super .", "emoji and kaomoji (the . key)"],
            ["Super C", "things I copied", 9],
            ["Super K", "calculator"],
            ["Super Shift Z", "timer"],
            ["Super Shift M", "the aquarium: memory, processor"],
            ["Super Shift D", "draw"],
            ["Super Z", "focus mode on or off", 11],
            ["Super R", "showcase mode: make-believe stuff + my keys on screen, for recording"]] },
        { icon: "window", name: "windows", hint: "Shift carries, Ctrl sizes, Alt is the other way", tint: "#ff8fb1", rows: [
            ["Super Q", "close this window", 5],
            ["Super arrow_keys", "go to the next window over"],
            ["Super Shift arrow_keys", "move the window"],
            ["Super Ctrl arrow_keys", "resize the window"],
            ["Super drag", "move with the mouse"],
            ["Super right_drag", "resize with the mouse"],
            ["Super middle_click", "close the window under the mouse"],
            ["Super Alt click", "float or un-float with the mouse"],
            ["Super G", "full screen, hide the bar"],
            ["Super Alt G", "big window, keep the bar"],
            ["Super Space", "float or un-float a window"],
            ["Super P", "pin to every workspace"],
            ["Super Alt T", "see-through or solid window"]] },
        { icon: "flower", name: "workspaces", hint: "your separate desktops", tint: "#c9a0ff", rows: [
            ["Super 1–0", "go to workspace 1 to 10", 6],
            ["Super Shift 1–0", "send window to workspace"],
            ["Super Tab", "see all workspaces", 7],
            ["Super [ / ]", "previous or next workspace"],
            ["Super Shift [ / ]", "take the window to the previous or next"],
            ["Super scroll_wheel", "previous or next workspace (mouse)"],
            ["Super Shift scroll_wheel", "take the window along (mouse)"],
            ["3_finger_swipe", "next or previous workspace"],
            ["Super ~", "back to the last workspace (the ~ key)"],
            ["Alt A / Z / X", "show or hide Discord, WhatsApp, Spotify"],
            ["Super Alt A / Z / X", "tuck this window away there"]] },
        { icon: "camera", name: "screenshots", hint: "capture, copy and scan what you see", tint: "#ff8fb1", rows: [
            ["Fn F6", "screenshot: drag, or click a window (= Super Shift S)", 8],
            ["Ctrl Fn F6", "screenshot, then draw on it"],
            ["Alt Fn F6", "screenshot the whole screen"],
            ["Ctrl Alt Fn F6", "whole screen, then draw on it"],
            ["Super Shift T", "copy text from a picture"],
            ["Super Shift Q", "scan a QR code"],
            ["Super Shift C", "pick a colour: the chameleon copies it"],
            ["Super Shift W", "choose a window to share next"]] },
        { icon: "note", name: "music & sound", hint: "works in Spotify and most players", tint: "#c9a0ff", rows: [
            ["Alt Space", "play or pause"],
            ["Alt Shift ↑ / ↓", "previous or next song"],
            ["Alt Shift ← / →", "back or forward 5 seconds"],
            ["Super M", "music and lyrics"],
            ["Super V", "volume and speakers"],
            ["volume_keys", "louder, quieter, mute"],
            ["Super Alt scroll_wheel", "louder or quieter (mouse)"],
            ["media_keys", "play, previous, next"],
            ["mic_key", "microphone on or off"]] },
        { icon: "moon", name: "laptop & settings", hint: "panels, look and lock", tint: "#ff9fd0", rows: [
            ["Super L", "lock the screen", 12],
            ["power_button", "lock the screen"],
            ["Super B", "battery, switches, notifications"],
            ["Super N", "Wi-Fi and Bluetooth"],
            ["Super O", "mute notifications, or unmute"],
            ["Super S", "calendar and weather"],
            ["Super ,", "settings (the , key)"],
            ["Super W", "change wallpaper"],
            ["Super T", "light or dark theme"],
            ["Super Alt B", "the bar hides by itself, or stays"],
            ["Fn F7 / F8", "screen brightness"],
            ["Super Ctrl scroll_wheel", "screen brightness (mouse)"],
            ["Super Ctrl Alt R", "emergency: reload the desktop if it acts up"],
            ["Super slash", "this list"]] },
        { icon: "panel", name: "inside panels", hint: "when a panel or menu is open", tint: "#ffb38f", rows: [
            ["arrow_keys", "move around"],
            ["h j k l", "move around, vim style (← ↓ ↑ →)"],
            ["Ctrl J / K", "down or up while typing in a search box"],
            ["Enter / Space", "press the selected one"],
            ["Tab", "next panel"],
            ["Shift Tab", "previous panel"],
            ["Esc", "close"],
            ["← / →", "louder or quieter, in the volume panel"],
            ["M", "mute, in the volume panel"],
            ["← / →", "change month, in the calendar"],
            ["click_a_day", "see and add events, in the calendar"],
            ["Enter", "add something to today, in the calendar"],
            ["← / →", "Wi-Fi or Bluetooth, in the network panel"],
            ["hold_click", "connect to a planet, in the network panel"],
            ["Space", "play or pause, in the music panel"],
            ["← / →", "skip 5 seconds, in the music panel"],
            ["↑ / ↓", "change song, in the music panel"],
            ["R", "romaji on or off, in the music panel"],
            ["E", "equalizer, in the music panel"]] },
        { icon: "bow", name: "inside overview", hint: "after pressing Super + Tab", tint: "#c9a0ff", rows: [
            ["← / →", "pick a workspace"],
            ["Enter", "go to that workspace"],
            ["1–9", "jump straight to a workspace"],
            ["drag_a_card", "swap two workspaces"],
            ["Shift ← / →", "swap with the one beside it"],
            ["Alt drag_a_window", "move to another workspace"],
            ["Ctrl Q / middle_click", "close an app"]] },
        { icon: "letter", name: "vim basics", hint: "in nvim (and any vim); Esc first if unsure", tint: "#8fdccd", rows: [
            ["i", "start typing"],
            ["Esc", "stop typing, back to moving around"],
            ["h j k l", "left, down, up, right"],
            ["w / b", "next or previous word"],
            ["g g / Shift G", "top or bottom of the file"],
            ["0 / $", "start or end of the line"],
            ["o", "new line below and start typing"],
            ["v", "select text (Shift V: whole lines)"],
            ["y / d", "copy or cut what's selected"],
            ["y y / d d", "copy or cut this line"],
            ["p", "paste"],
            ["u / Ctrl r", "undo or redo"],
            ["slash", "search in this file"],
            ["n / Shift N", "next or previous match"],
            ["c i w", "change the word under the cursor"],
            [": w Enter", "save"],
            [": q Enter", "quit"],
            [": q ! Enter", "quit without saving"]] },
        { icon: "wrench", name: "nvim extras", hint: "LazyVim: Space starts most of them", tint: "#f5dfa8", rows: [
            ["Space", "wait a moment: a menu shows them all"],
            ["Space Space", "find a file"],
            ["Space slash", "search text in the whole project"],
            ["Space e", "file tree"],
            ["Space f r", "recent files"],
            ["Space ,", "files you have open"],
            ["Shift H / Shift L", "previous or next open file"],
            ["Space b d", "close this file"],
            ["Ctrl s", "save"],
            ["Space c f", "tidy up the code"],
            ["g d", "jump to where it's made"],
            ["Shift K", "about the word under the cursor"],
            ["Space c r", "rename it everywhere"],
            ["Space c a", "quick fixes"],
            ["s", "jump anywhere: 2 letters, then the label"],
            ["Ctrl slash", "terminal inside nvim"],
            ["Ctrl h j k l", "move between split windows"],
            ["Space q q", "quit everything"]] }
    ]
    readonly property var pages: [{ icon: "bigstar", name: "everyday", hint: "start here, these are the ones worth remembering", tint: "#ffc8e6",
        rows: [].concat(...groups.map(g => g.rows)).filter(r => r[2]).sort((a, b) => a[2] - b[2]) }].concat(groups)
    readonly property string needle: query.trim().toLowerCase()
    readonly property var found: {      // every word has to match something in the keys, the text or the topic
        if (!needle) return [];
        let words = needle.split(/[\s+]+/).filter(x => x), out = [];
        groups.forEach(g => g.rows.forEach(r => {
            let t = (r[0].replace(/_/g, " ").replace("slash", "/") + " " + r[1] + " " + g.name).toLowerCase();
            if (words.every(x => t.indexOf(x) >= 0)) out.push(r);
        }));
        return out;
    }
    readonly property var view: needle ? { icon: "sparkle", name: "search", hint: found.length === 1 ? "1 shortcut" : found.length + " shortcuts", tint: "#ffc8e6", rows: found } : pages[page]
    // each modifier always has the same colour; the last key is the bright one
    readonly property var modColor: ({ Super: "#ff8fb1", Shift: "#c9a0ff", Ctrl: "#ffb38f", Alt: "#8fdccd", Fn: "#f5dfa8" })
    function vivid(c, l) {          // same hue, rich saturation, lightness l: deeper without grey or brown
        let q = Qt.color(c);
        return Qt.hsla(Math.max(0, q.hslHue), Math.min(0.62, q.hslSaturation * 0.3 + 0.35), l, 1);
    }
    readonly property color paper: "#fff3e2"
    readonly property color ink: "#4a2233"

    PanelWindow {
        id: w
        visible: cs.shown
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "overview"      // same blur rule as the overview
        WlrLayershell.keyboardFocus: cs.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

        mask: cs.open ? null : nothing
        Region { id: nothing }

        property real fade: cs.open ? 1 : 0
        Behavior on fade { NumberAnimation { duration: cs.open ? 200 : 140; easing.type: Easing.OutCubic } }
        onFadeChanged: if (fade === 0 && !cs.open) cs.shown = false

        Rectangle {
            anchors.fill: parent
            opacity: w.fade
            color: Cute.isLight ? Qt.alpha(Cute.surface0, 0.92) : Qt.rgba(0.15, 0.07, 0.11, 0.66)
            MouseArea { anchors.fill: parent; onClicked: cs.close() }
        }

        component Cap: Item {                    // a key on paper
            property string key
            readonly property bool or: key === "/"
            readonly property string mod: cs.modColor[key] || ""
            readonly property string pic: ({ "←": "larr", "→": "rarr", "↑": "uarr", "↓": "darr" })[key] || ""
            width: or ? ct.implicitWidth + 2 : Math.max(26, ct.implicitWidth + 14); height: 26
            Rectangle { visible: !parent.or; x: 2; width: parent.width - 4; height: 26; color: cs.ink }
            Rectangle { visible: !parent.or; y: 2; width: parent.width; height: 22; color: cs.ink }
            Rectangle { visible: !parent.or; x: 2; y: 2; width: parent.width - 4; height: 19; color: parent.mod || "#ffffff" }
            Rectangle { visible: !parent.or; x: 2; y: 21; width: parent.width - 4; height: 3; color: parent.mod ? Qt.darker(parent.mod, 1.35) : "#d9b5c3" }
            PixSprite { visible: parent.pic !== ""; anchors.horizontalCenter: parent.horizontalCenter; y: 11 - height / 2; art: parent.pic; c: 2; accent: cs.ink }
            Text { id: ct; visible: !parent.pic; anchors.horizontalCenter: parent.horizontalCenter; y: (parent.or ? 13 : 11) - height / 2; text: parent.or ? "or" : parent.key === "slash" ? "/" : parent.key.replace(/_/g, " "); color: cs.ink; opacity: parent.or ? 0.6 : 1; font { family: cs.theme.font; pixelSize: parent.or ? 12 : 13 } }
        }
        component Spell: Item {                  // one line in the book
            id: sp
            property var row
            property int n: 0
            property color tint: "#ff8fb1"
            property bool live: true
            readonly property bool on: live && n === cs.sel
            width: 432; height: 40
            Rectangle { anchors { fill: parent; topMargin: 1; bottomMargin: 1 } visible: sp.on; color: sp.tint; opacity: 0.5 }
            Rectangle { x: 14; y: 39; width: parent.width - 20; height: 1; color: cs.ink; opacity: 0.13 }
            PixSprite { visible: sp.on; art: "star"; c: 2; accent: cs.ink; x: 2 + cs.beat % 2 * 2; anchors.verticalCenter: parent.verticalCenter }
            Text { x: 18; width: parent.width - sc.width - 32; anchors.verticalCenter: parent.verticalCenter; text: sp.row ? sp.row[1] : ""; color: cs.ink; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 0.92; font { family: cs.theme.font; pixelSize: 14 } }
            Row { id: sc; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 4; Repeater { model: sp.row ? sp.row[0].split(" ") : []; Cap { required property string modelData; key: modelData } } }
            MouseArea { anchors.fill: parent; hoverEnabled: true; property point was: Qt.point(-1, -1); onPositionChanged: e => { if (was.x >= 0 && Math.abs(e.x - was.x) + Math.abs(e.y - was.y) > 1) cs.sel = sp.n; was = Qt.point(e.x, e.y); } onClicked: { cs.sel = sp.n; cs.beat = 0; } }
        }

        Item {
            id: card
            anchors.centerIn: parent
            width: 1120; height: 716
            scale: Math.min(1, (w.height - 60) / height, (w.width - 40) / width)
            opacity: w.fade
            MouseArea { anchors { fill: parent; topMargin: 30; bottomMargin: 20 } }      // clicks near the book don't close it

            // ---- search, on a paper strip
            Item {
                x: 700; y: 0; width: 396; height: 40
                Rectangle { x: 4; y: 4; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.4) }
                Rectangle { anchors.fill: parent; color: cs.paper }
                Rectangle { width: 6; height: parent.height; color: search.text ? "#ff8fb1" : "#d9b5c3" }
                TextInput {
                    id: search
                    anchors.verticalCenter: parent.verticalCenter
                    x: 20; width: parent.width - 36
                    color: cs.ink; clip: true; selectionColor: "#ff8fb1"
                    font { family: cs.theme.font; pixelSize: 16 }
                    focus: cs.open
                    onTextEdited: cs.query = text
                    Connections {
                        target: cs
                        function onQueryChanged() { if (search.text !== cs.query) search.text = cs.query; }
                        function onOpenChanged() { if (cs.open) search.forceActiveFocus(); }
                    }
                    Keys.onPressed: e => {
                        e.accepted = true;
                        let last = Math.min(cs.most, cs.view.rows.length) - 1;
                        if (Vim.key(e, true) === Qt.Key_Escape) { if (cs.query) cs.query = ""; else cs.close(); }
                        else if (Vim.key(e, true) === Qt.Key_Down) cs.sel = Math.min(last, cs.sel + 1);
                        else if (Vim.key(e, true) === Qt.Key_Up) cs.sel = Math.max(0, cs.sel - 1);
                        else if (Vim.key(e, true) === Qt.Key_Tab || Vim.key(e, true) === Qt.Key_PageDown || Vim.key(e, true) === Qt.Key_Right && !text) cs.turn(1);
                        else if (Vim.key(e, true) === Qt.Key_Backtab || Vim.key(e, true) === Qt.Key_PageUp || Vim.key(e, true) === Qt.Key_Left && !text) cs.turn(-1);
                        else e.accepted = false;
                    }
                    Text { visible: !parent.text; text: "look something up…"; color: Qt.alpha(cs.ink, 0.5); font: parent.font }
                }
            }
            Text { x: 196; y: 8; text: "book of shortcuts"; color: "#ffc8e6"; font { family: cs.theme.font; pixelSize: 22 } }

            // ---- bookmarks, one per topic
            Repeater {
                model: cs.pages
                Item {
                    id: topic
                    required property var modelData
                    required property int index
                    readonly property bool on: !cs.needle && cs.page === index
                    x: on ? 0 : tm.containsMouse ? 10 : 20; y: 72 + index * 38; width: 190; height: 34
                    Behavior on x { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    Rectangle { x: 6; width: parent.width; height: parent.height; color: Cute.isLight ? Qt.tint(topic.modelData.tint, Qt.alpha(Cute.crust, topic.on ? 0.35 : 0.22)) : cs.vivid(topic.modelData.tint, 0.52) }      // shade toward plum, never black: darker() turns pastels brown
                    Rectangle { x: 6; width: parent.width; height: parent.height - 4; color: topic.on ? topic.modelData.tint : Cute.isLight ? Qt.tint("#ffffff", Qt.alpha(topic.modelData.tint, tm.containsMouse ? 0.85 : 0.6)) : cs.vivid(topic.modelData.tint, tm.containsMouse ? 0.78 : 0.72) }
                    Rectangle { x: 0; y: 4; width: 6; height: parent.height - 8; color: topic.on || !Cute.isLight ? topic.modelData.tint : Qt.tint("#ffffff", Qt.alpha(topic.modelData.tint, tm.containsMouse ? 0.85 : 0.6)) }
                    PixSprite { x: 22 - Math.round(width / 2); y: 17 - height / 2; art: topic.modelData.icon; c: 2; accent: cs.ink; body: accent }
                    Text { x: 40; y: 17 - height / 2; text: topic.modelData.name; color: cs.ink; font { family: cs.theme.font; pixelSize: 13 } }
                    MouseArea { id: tm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { cs.go(topic.index); search.forceActiveFocus(); } }
                }
            }

            // ---- the book
            Item {
                id: book
                x: 172; y: 54; width: 932; height: 478
                transform: Scale { origin.x: 466; xScale: 0.15 + 0.85 * w.fade }
                readonly property color cover: Cute.isLight ? Qt.tint(cs.view.tint, Qt.alpha(Cute.accent, 0.3)) : cs.vivid(cs.view.tint, 0.7)
                Rectangle { x: 8; y: 10; width: parent.width; height: parent.height; color: Qt.rgba(0.1, 0, 0.05, 0.45) }
                PixBox { anchors.fill: parent; radius: 16; u: 4; color: book.cover; Behavior on color { ColorAnimation { duration: 200 } } }
                Repeater { model: 4; Rectangle { required property int index; x: index % 2 ? parent.width - 22 : 4; y: index > 1 ? parent.height - 22 : 4; width: 18; height: 18; color: "#f5dfa8"; opacity: 0.85 } }       // brass corners
                Repeater { model: 3; Rectangle { required property int index; x: 12 + index * 2; y: 14 + index * 0; width: parent.width - 24 - index * 4; height: parent.height - 22 - index * 3; color: ["#c9a58f", "#e6cdb4", "#d8b99f"][index] } }       // edges of many pages

                component Sheet: Rectangle {         // half a spread
                    id: sh
                    property var v
                    property bool first: true
                    property bool live: true
                    readonly property int cut: cs.onLeft(v)
                    width: 448; height: 446; color: cs.paper
                    Repeater { model: 5; Rectangle { required property int index; x: sh.first ? sh.width - 4 - index * 6 : index * 6 - 2; width: 6; height: sh.height; color: "#8a5a55"; opacity: 0.24 - index * 0.045 } }       // fold
                    Item {
                        visible: sh.first; x: 24; y: 18; width: parent.width - 44
                        PixSprite { id: ic; art: sh.v.icon; c: 3; accent: Qt.darker(sh.v.tint, 1.25); body: accent; y: 18 - height / 2 }
                        Text { x: ic.width + 12; y: 0; text: sh.v.name; color: cs.ink; font { family: cs.theme.font; pixelSize: 24 } }
                        Text { y: 40; width: parent.width; elide: Text.ElideRight; text: sh.v.hint; color: Qt.alpha(cs.ink, 0.65); font { family: cs.theme.font; pixelSize: 13 } }
                        Row { y: 64; spacing: 6; Repeater { model: 33; Rectangle { required property int index; width: 6; height: 3; color: sh.v.tint } } }
                    }
                    PixSprite { visible: !sh.first && sh.v.rows.length - sh.cut < 7; art: sh.v.icon; c: 10; accent: Qt.darker(sh.v.tint, 1.05); body: accent; opacity: 0.35; x: 224 - width / 2; y: Math.max(330, 42 + (sh.v.rows.length - sh.cut) * 40 + 70) - height / 2 }
                    Column {
                        x: 8; y: sh.first ? 94 : 24
                        Repeater {
                            model: sh.first ? sh.v.rows.slice(0, sh.cut) : sh.v.rows.slice(sh.cut, cs.most)
                            Spell { required property var modelData; required property int index; row: modelData; n: index + (sh.first ? 0 : sh.cut); tint: sh.v.tint; live: sh.live }
                        }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 18; text: !sh.first && sh.v.rows.length > cs.most ? "and " + (sh.v.rows.length - cs.most) + " more, keep typing" : cs.needle ? "" : "- " + (Math.max(0, cs.pages.indexOf(sh.v)) * 2 + (sh.first ? 1 : 2)) + " -"; color: Qt.alpha(cs.ink, 0.55); font { family: cs.theme.font; pixelSize: 11 } }
                }
                Sheet { x: 18; y: 12; v: cs.left; first: true }
                Sheet { x: 466; y: 12; v: cs.right; first: false }
                Rectangle {                         // the leaf that turns over
                    id: flap
                    readonly property bool overRight: (leaf.way > 0) === (leaf.t < 0.5)
                    readonly property real open_: Math.round(Math.abs(Math.cos(leaf.t * Math.PI)) * 448 / 8) * 8
                    visible: leaf.running; x: overRight ? 466 : 466 - width; y: 12 - Math.round((448 - open_) / 448 * 3) * 4; width: Math.max(4, open_); height: 446; color: Qt.darker(cs.paper, 1.03 + 0.1 * (1 - open_ / 448))
                    Repeater { model: 9; Rectangle { required property int index; x: 20; y: 60 + index * 40; width: Math.max(0, flap.width - 60); height: 3; color: cs.ink; opacity: 0.12 } }
                    Rectangle { x: flap.overRight ? parent.width - 4 : 0; width: 4; height: parent.height; color: "#c9a58f" }
                }
                Rectangle { x: 620; y: parent.height - 12; width: 20; height: 46; color: "#ff8fb1" }       // ribbon
                Rectangle { x: 626; y: parent.height + 28; width: 8; height: 6; color: "#2a121d" }

                Text { anchors.centerIn: parent; visible: cs.needle !== "" && !cs.found.length; width: 380; anchors.horizontalCenterOffset: 224; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: "no spell for “" + cs.query + "”"; color: cs.ink; font { family: cs.theme.font; pixelSize: 16 } }
                PixSprite {                         // keeper of the book
                    art: "owl"; c: 4; body: "#b98fd9"; accent: "#f5b36b"; alive: cs.open; x: 434; y: 12 - height + (leaf.running ? -8 : cs.beat % 6 === 0 ? 2 : 0) + 4
                    look: cs.sel < cs.onLeft(cs.view) ? -1 : 1; mood: cs.needle && !cs.found.length ? "sleepy" : leaf.running ? "happy" : "awake"
                }
            }
            SequentialAnimation { id: leafAnim; NumberAnimation { target: leaf; property: "t"; from: 0; to: 1; duration: 300; easing.type: Easing.InOutSine } ScriptAction { script: cs.settle() } }

            // ---- sparkles rising from the pages
            Repeater {
                model: 12
                PixSprite {
                    required property int index
                    readonly property int t: (cs.beat + index * 5) % 16
                    art: index % 3 ? "dot" : "sparkle"; c: 2; accent: ["#f5dfa8", "#ffc8e6", "#8fdccd", "#c9a0ff"][index % 4]; body: accent
                    x: 200 + index * 79 + (t % 4 < 2 ? 2 : -2); y: 60 - t * 5; opacity: Math.max(0, 0.9 - t * 0.06)
                }
            }

            // ---- the keyboard that shows how
            Item {
                id: board
                x: 258; y: 548; width: 604; height: 168
                PixBox { x: 4; y: 6; width: parent.width; height: parent.height; radius: 16; u: 4; color: Qt.rgba(0.1, 0, 0.05, 0.45) }
                PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.isLight ? "#e4cdea" : "#e592b4"; line: Cute.isLight ? Cute.crust : "#3a1f2b" }
                Column {
                    x: 14; y: 12; spacing: 4
                    Repeater {
                        model: [["Esc", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "F7", "F8", "pwr"], ["Tab", "q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "vol", "mic", "play"], ["", "a", "s", "d", "f", "g", "h", "j", "k", "l", "Enter"], ["Shift", "z", "x", "c", "v", "b", "n", "m", ",", ".", "/", "↑"], ["Ctrl", "Fn", "Super", "Alt", "Space", "←", "↓", "→"]]
                        Row {
                            required property var modelData
                            spacing: 4
                            Repeater {
                                model: parent.modelData
                                Item {
                                    id: k
                                    required property string modelData
                                    readonly property bool mine: !!cs.lit[modelData]
                                    readonly property bool down: cs.isDown(modelData)
                                    readonly property color glow: cs.modColor[modelData] || "#fff3e2"
                                    width: ({ "": 14, Esc: 34, Tab: 44, Enter: 74, Shift: 64, Super: 52, Ctrl: 44, Fn: 32, Alt: 40, Space: 176, pwr: 34, vol: 32, mic: 32, play: 36, F7: 32, F8: 32 })[modelData] ?? 28; height: 26
                                    Rectangle { visible: k.modelData !== ""; y: 3; width: parent.width; height: 23; color: Cute.isLight ? "#d9b3e8" : "#b5577f" }
                                    Rectangle { visible: k.modelData !== ""; y: k.down ? 3 : 0; width: parent.width; height: 22; color: k.mine ? (k.down ? k.glow : Qt.tint(k.glow, Cute.isLight ? "#66ffffff" : "#40482a37")) : Cute.isLight ? "#fff8fc" : k.modelData.length > 1 || /^[0-9]$/.test(k.modelData) ? (k.modelData === "Space" ? "#f2d48c" : /^[0-9]$/.test(k.modelData) ? "#f5b5d0" : "#c4a6ee") : "#fcd9e7" }
                                    Text { visible: !ka.visible; anchors.horizontalCenter: parent.horizontalCenter; y: 11 - height / 2 + (k.down ? 3 : 0); text: k.modelData; color: Cute.isLight && !k.mine ? Cute.subtext : cs.ink; font { family: cs.theme.font; pixelSize: 11 } }
                                    PixSprite { id: ka; readonly property string pic: ({ "←": "larr", "→": "rarr", "↑": "uarr", "↓": "darr" })[k.modelData] || ""; visible: pic !== ""; art: pic; c: 1; accent: Cute.isLight && !k.mine ? Cute.subtext : cs.ink; anchors.horizontalCenter: parent.horizontalCenter; y: 11 - height / 2 + (k.down ? 3 : 0) }
                                }
                            }
                        }
                    }
                }
                Rectangle { x: 494; y: 98; width: 94; height: 56; color: Cute.isLight ? "#d9b3e8" : "#b5577f"; Rectangle { anchors { fill: parent; margins: 3 } color: cs.lit["pad"] ? "#8fdccd" : Cute.isLight ? "#fff8fc" : "#24382f" }       // touchpad
                    Repeater { model: 3; Rectangle { required property int index; visible: !!cs.lit["pad"]; x: 14 + index * 14 + cs.beat % 6 * 6; y: 20 + index % 2 * 4; width: 8; height: 12; color: cs.ink } } }
            }
            PixSprite { art: "mouse"; c: 5; body: cs.isDown("mouse") ? "#ffffff" : cs.lit["mouse"] ? "#ffc8e6" : Cute.isLight ? "#d9b3e8" : "#fcd9e7"; accent: "#e592b4"; x: 890 + (cs.lit["mouse"] && /drag/.test(cs.keysNow) ? cs.beat % 6 * 5 : 0); y: 594 }
            Text { x: 30; y: 568; width: 210; text: "← →  turn the page\n↑ ↓  choose a line\njust type to search\nEsc  close"; lineHeight: 1.45; color: Qt.alpha(cs.theme.cText, 0.75); font { family: cs.theme.font; pixelSize: 13 } }
        }
    }
    QtObject { id: leaf; property real t: 0; property int way: 1; readonly property bool running: leafAnim.running; function restart() { t = 0; leafAnim.restart(); } function stop() { leafAnim.stop(); } }
    function settle() { left = right = view; }
}
