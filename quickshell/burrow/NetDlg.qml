import QtQuick

// Connect to a server: a computer over SSH (SFTP), a Windows / NAS share (SMB), FTP, or WebDAV (Nextcloud...).
// It shows up as a folder in the roots. Passwords are only used to connect, never kept.
Dialog {
    id: n
    property var bw
    property var old: null
    property string kind: "sftp"
    property bool keep: true
    property string err: ""
    readonly property var kinds: [
        { k: "sftp", t: "SSH / SFTP", host: "my-pc.local or 192.168.1.20", path: "/home/me" },
        { k: "smb", t: "Windows / NAS share", host: "192.168.1.30", path: "share name, e.g. Public" },
        { k: "ftp", t: "FTP", host: "ftp.example.com", path: "/" },
        { k: "webdav", t: "WebDAV", host: "https://cloud.example.com/remote.php/dav/files/me", path: "" } ]
    readonly property var cur: kinds.find(x => x.k === kind)
    title: old ? "connect to " + old.name : "connect to a server"
    art: "ufo"
    artBody: Cute.mauve
    cardWidth: 560
    function show(s, e) {
        old = s; err = e || ""; kind = s ? s.type : "sftp"; keep = true;
        host.text = s ? s.host : ""; user.text = s ? (s.user || "") : ""; port.text = s && s.port ? String(s.port) : "";
        path.text = s ? (s.path || "") : ""; name.text = s ? s.name : ""; pw.text = "";
        open = true;
        Qt.callLater(() => (s ? pw : host).input.forceActiveFocus());
    }
    function ok() {
        if (!host.text.trim()) { err = "where is the server? type its address"; return; }
        let s = { name: name.text.trim() || host.text.trim().replace(/^\w+:\/\//, "").split(/[\/:]/)[0], type: kind, host: host.text.trim(),
                  user: user.text.trim(), port: port.text.trim(), path: path.text.trim(), ask: pw.text !== "" };
        if (old && old.name !== s.name) Store.forgetServer(old.name);
        if (keep) Store.saveServer(s);
        let p = pw.text; close();
        bw.netConnect(s, p);
    }
    Text {
        visible: !Store.hasRclone; width: parent.width; wrapMode: Text.Wrap; color: Cute.warn; font { family: Cute.ui; pixelSize: 15 }
        text: "Network drives need rclone, which isn't installed yet."
    }
    Flow {
        width: parent.width; spacing: 8
        Repeater { model: n.kinds; Btn { required property var modelData; small: true; text: modelData.t; primary: n.kind === modelData.k; onClicked: n.kind = modelData.k } }
    }
    component Lab: Text { color: Cute.peach; font { family: Cute.font; pixelSize: 13 } }
    Column { width: parent.width; spacing: 4
        Lab { text: n.kind === "webdav" ? "address (url)" : "server address" }
        Field { id: host; width: parent.width; hint: n.cur.host; onAccepted: n.ok(); onEscaped: n.close() } }
    Row {
        spacing: 10; width: parent.width
        Column { spacing: 4; width: (parent.width - 20) * 0.4
            Lab { text: "user name" }
            Field { id: user; width: parent.width; hint: n.kind === "ftp" ? "anonymous" : "me"; onAccepted: n.ok(); onEscaped: n.close() } }
        Column { spacing: 4; width: (parent.width - 20) * 0.4
            Lab { text: "password" }
            Field { id: pw; width: parent.width; secret: true; hint: n.kind === "sftp" ? "empty = use my SSH key" : ""; onAccepted: n.ok(); onEscaped: n.close() } }
        Column { spacing: 4; width: (parent.width - 20) * 0.2
            Lab { text: "port" }
            Field { id: port; width: parent.width; hint: ({ sftp: "22", smb: "445", ftp: "21", webdav: "" })[n.kind]; onAccepted: n.ok(); onEscaped: n.close() } }
    }
    Row {
        spacing: 10; width: parent.width
        Column { spacing: 4; width: (parent.width - 10) * 0.6; visible: n.kind !== "webdav"
            Lab { text: n.kind === "smb" ? "share (and folder)" : "start in folder" }
            Field { id: path; width: parent.width; hint: n.cur.path; onAccepted: n.ok(); onEscaped: n.close() } }
        Column { spacing: 4; width: n.kind === "webdav" ? parent.width : (parent.width - 10) * 0.4
            Lab { text: "call it" }
            Field { id: name; width: parent.width; hint: "a short name"; onAccepted: n.ok(); onEscaped: n.close() } }
    }
    Check { text: "remember this server (not the password)"; checked: n.keep; onToggled: v => n.keep = v }
    Text { visible: n.err !== ""; width: parent.width; wrapMode: Text.Wrap; text: n.err; color: Cute.warn; font { family: Cute.ui; pixelSize: 14 } }
    Row { anchors.right: parent.right; spacing: 10
        Btn { text: "never mind"; onClicked: n.close() }
        Btn { text: "connect"; primary: true; on: Store.hasRclone; onClicked: n.ok() } }
}
