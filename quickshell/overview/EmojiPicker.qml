// Super+. : emoji and kaomoji in a claw machine: the claw follows what you point at and grabs the one you choose. Type to search (English or Indonesian), arrows move, Enter or click copies, Tab switches.
// emoji.json comes from emoji-build.py; add your own faces to `faces` below ([face, search words]).
import QtQuick
import Quickshell
import Quickshell.Io
import "pixelui" // PIXEL

Pop {
    id: p
    cardWidth: 640; ears: Cute.mint
    property int beat: 0                    // bulbs and the octopus
    Timer { running: p.open; repeat: true; interval: p.copied ? 110 : 480; onTriggered: p.beat++ }
    property bool fresh: false              // the capsules tumble in
    Timer { id: settle; interval: 700; onTriggered: p.fresh = false }
    property int lean: 0                    // joystick: -1 left, 1 right
    Timer { id: upright; interval: 170; onTriggered: p.lean = 0 }
    function nudge(dir) { lean = dir; upright.restart(); if (dir < 0) grid.moveCurrentIndexLeft(); else grid.moveCurrentIndexRight(); }
    readonly property color cab: Cute.isLight ? Cute.candy("#9d72ec", 0.5) : Qt.tint("#8a5fb8", Qt.alpha(Cute.shade, 0.5))
    readonly property var kinds: [["😀", "😀"], ["👋", "👋"], ["🐵", "🐰"], ["🍇", "🍓"], ["🌍", "🏠"], ["🎃", "🎮"], ["👓", "💡"], ["🏧", "💟"], ["🏁", "🚩"]]     // first emoji of each kind, its button
    function jump(first) {                  // straight to a kind of emoji
        if (tab) tab = 0;
        input.text = ""; refresh();
        let i = emoji.findIndex(e => e[0] === first), r = recent.emoji; if (i < 0) return;
        while (emoji[i] && r.indexOf(emoji[i][0]) >= 0) i++;
        let at = shown_.findIndex(e => e[0] === (emoji[i] || [])[0]); if (at < 0) return;
        grid.currentIndex = at; grid.positionViewAtIndex(at, GridView.Beginning);
    }
    // a capsule as a tiny picture, so a whole pile costs almost nothing
    function ball(c, lit) {
        let n = 13, out = "", q = v => String(v), dark = q(Qt.darker(c, Cute.isLight ? 1.25 : 1.7)), put = (x, y, f, a) => out += '<rect x="' + x + '" y="' + y + '" width="1" height="1" fill="' + f + '" fill-opacity="' + a + '"/>';
        for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
            let d = Math.hypot(x - 6, y - 6); if (d > 6.6) continue;
            if (d > 5.6) put(x, y, lit ? "#fff6fa" : dark, 1);
            else if (y === 8) put(x, y, dark, 0.9);
            else if (y > 8) { let b = Cute.isLight ? Qt.tint(c, Qt.alpha("#ffffff", 0.3)) : c; put(x, y, q(x > 8 ? Qt.darker(b, 1.1) : b), 1); }
            else put(x, y, "#ffffff", x < 4 && y < 4 ? 0.6 : 0.2);
        }
        return "data:image/svg+xml;utf8," + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 13 13" shape-rendering="crispEdges">' + out + '</svg>');
    }
    readonly property color frame: Qt.darker(Cute.accent, Cute.isLight ? 1.35 : 1.9)      // the machine's dark edges
    readonly property var inks: [Cute.accent, Cute.butter, Cute.mauve, Cute.mint, Cute.peach]
    readonly property var balls: inks.map(c => ball(c, false))
    readonly property var lits: inks.map(c => ball(c, true))
    property int tab: 0
    property bool copied: false
    property var emoji: []
    property var recent: ({ emoji: [], faces: [] })
    property var shown_: []
    readonly property var faces: [
        ["ฅ^•ﻌ•^ฅ", "cat kucing paw cute"], ["(=^･ω･^=)", "cat kucing"], ["ฅ(=•ω•=)ฅ", "cat kucing paw"], ["₍^. .^₎⟆", "cat kucing small"], ["/ᐠ｡ꞈ｡ᐟ\\", "cat kucing"],
        ["(\\_/)", "bunny kelinci"], ["(•ㅅ•)", "bunny kelinci"], ["૮₍ ˶ᵔ ᵕ ᵔ˶ ₎ა", "bunny kelinci happy cute"], ["ʕ•ᴥ•ʔ", "bear beruang"], ["ʕっ•ᴥ•ʔっ", "bear beruang hug peluk"], ["(ᵔᴥᵔ)", "dog anjing"],
        ["(◕ᴗ◕✿)", "happy flower senang bunga"], ["(｡•ᴗ•｡)", "happy smile senang"], ["(◠‿◠)", "happy smile senyum"], ["(˶ᵔ ᵕ ᵔ˶)", "happy blush senang"], ["(≧◡≦)", "happy excited senang"], ["ヽ(・∀・)ﾉ", "yay happy hore"],
        ["(๑>◡<๑)", "happy cute senang"], ["(ﾉ◕ヮ◕)ﾉ*:･ﾟ✧", "magic sparkle yay excited"], ["✧*｡٩(ˊᗜˋ*)و✧*｡", "excited yay semangat fighting"], ["(ง •̀_•́)ง", "fight fighting semangat strong"], ["٩(◕‿◕)۶", "yay happy hore"],
        ["(♡ω♡)", "love cinta heart"], ["(｡♥‿♥｡)", "love cinta heart"], ["(づ｡◕‿‿◕｡)づ", "hug peluk love"], ["(っ˘з(˘⌣˘ )", "kiss cium love"], ["( ˘ ³˘)♥", "kiss cium love"], ["♡(>ᴗ•)", "wink love heart"], ["(⸝⸝> ᴗ•⸝⸝)", "wink blush shy"],
        ["(⁄ ⁄•⁄ω⁄•⁄ ⁄)", "shy blush malu"], ["(*/ω＼)", "shy hide malu"], ["(,,>﹏<,,)", "shy cute malu"],
        ["(╥﹏╥)", "cry sad sedih nangis"], ["(ಥ﹏ಥ)", "cry sad sedih nangis"], ["(｡•́︿•̀｡)", "sad sedih"], ["(っ- ‸ - ς)", "sad tired sedih capek"], ["૮₍ ˃ ⤙ ˂ ₎ა", "cry sad sedih"],
        ["(╯°□°)╯︵ ┻━┻", "table flip angry marah"], ["┬─┬ノ( º _ ºノ)", "table back calm tenang"], ["(｀ε´)", "angry marah"], ["(¬_¬)", "annoyed side eye kesal"], ["(눈_눈)", "annoyed tired kesal"], ["ಠ_ಠ", "disapprove serious serius"],
        ["(⊙_⊙)", "shock surprised kaget"], ["(°ロ°)", "shock surprised kaget"], ["Σ(°△°)", "shock surprised kaget"], ["(・_・ヾ", "confused bingung"], ["(•ิ_•ิ)?", "confused question bingung"], ["¯\\_(ツ)_/¯", "shrug idk gatau terserah"],
        ["(－ω－) zzZ", "sleep tidur ngantuk"], ["(∪｡∪)｡｡｡zzZ", "sleep tidur ngantuk"], ["( ˘ω˘ )", "sleep calm tidur tenang"], ["(シ_ _)シ", "bow sorry thanks maaf makasih"], ["m(_ _)m", "bow sorry thanks maaf makasih"], ["(⌐■_■)", "cool sunglasses keren"],
        ["( •_•)>⌐■-■", "cool sunglasses keren"], ["(￣▽￣)ノ", "hi wave halo"], ["(^_^)/", "hi wave halo bye dadah"], ["( ´ ▽ ` )b", "thumbs up good bagus ok"], ["(っ˘ڡ˘ς)", "yum eat food makan enak"], ["( ˘▽˘)っ♨", "food hot makan"],
        ["♪(´▽｀)", "music sing musik nyanyi"], ["ヾ(⌐■_■)ノ♪", "dance music joget musik"], ["(•̀ᴗ•́)و", "good luck semangat"], ["⋆｡°✩", "stars sparkle bintang"], ["˚ʚ♡ɞ˚", "heart wings love hati"], ["⋆˚✿˖°", "flower sparkle bunga"], ["°❀⋆.ೃ࿔*:･", "flower sparkle bunga"],
        ["ᓚᘏᗢ", "cat kucing"], ["(^･o･^)ﾉ”", "cat kucing hi wave halo"], ["/ᐠ - ˕ -マ", "cat kucing sleepy ngantuk"], ["ฅ^>⩊<^ ฅ", "cat kucing happy senang"], ["(=ↀωↀ=)", "cat kucing shock kaget"], ["ᗢᘏᓗ", "cat kucing"],
        ["૮ ˶ᵔ ᵕ ᵔ˶ ა", "bunny kelinci happy"], ["(˶˃ ᵕ ˂˶)", "bunny kelinci happy excited"], ["₍ᐢ. .ᐢ₎", "bunny kelinci small"], ["₍ᐢ•ﻌ•ᐢ₎", "bunny kelinci"], ["ʕ •ᴥ•ʔ", "bear beruang"],
        ["ʕ￫ᴥ￩ʔ", "bear beruang"], ["ʕ´•ᴥ•`ʔ", "bear beruang sad sedih"], ["ʕ ꈍᴥꈍʔ", "bear beruang sleep happy"], ["U・ᴥ・U", "dog anjing"], ["▼・ᴥ・▼", "dog anjing"], ["( ・ิ ω ・ิ )", "hamster cute"],
        ["(・θ・)", "bird burung"], ["( ˙▿˙ )", "duck bebek"], ["ᘛ⁐̤ᕐᐷ", "mouse tikus"], ["(°ㅂ°╬)", "angry marah"], ["<コ:彡", "squid cumi"], ["𓆝 𓆟 𓆞", "fish ikan swim"],
        ["(｡･ω･｡)ﾉ♡", "hi wave love halo"], ["(ﾉ´ヮ`)ﾉ*: ･ﾟ", "happy sparkle yay excited"], ["☆*:.｡.o(≧▽≦)o.｡.:*☆", "excited yay happy"], ["(*^▽^*)", "happy smile senang"], ["(✿◠‿◠)", "happy flower senyum"], ["ヽ(>∀<☆)ノ", "yay excited hore"],
        ["(ﾉ≧∀≦)ﾉ", "yay happy hore"], ["٩(｡•́‿•̀｡)۶", "happy yay senang"], ["(๑˃ᴗ˂)ﻭ", "yay excited semangat"], ["(•‿•)", "smile senyum"], ["(˘▾˘)", "happy calm senang"], ["(*ᴗ͈ˬᴗ͈)ꕤ*.ﾟ", "happy flower bunga"],
        ["(ღ˘⌣˘ღ)", "love cinta"], ["(灬♥ω♥灬)", "love cinta blush"], ["♡(◡‿◡)", "love cinta happy"], ["( ˘͈ ᵕ ˘͈♡)", "love cinta"], ["(っ´▽`)っ♡", "hug peluk love"], ["(つ≧▽≦)つ", "hug peluk"],
        ["(˶♡ᴗ♡˶)", "love cinta blush"], ["<3 (´｡• ᵕ •｡`) <3", "love cinta heart"], ["(〃▽〃)", "shy blush malu"], ["(*ﾉωﾉ)", "shy hide malu"], ["(//▽//)", "shy blush malu"], ["(⸝⸝ᵕᴗᵕ⸝⸝)", "shy blush malu"],
        ["(„ᵕᴗᵕ„)", "shy blush malu"], ["(T_T)", "cry sad sedih nangis"], ["(；ω；)", "cry sad sedih nangis"], ["( ╥ω╥ )", "cry sad sedih nangis"], ["(｡╯︵╰｡)", "sad sedih"], ["(￣ヘ￣;)", "sad worried sedih"],
        ["(ᴗ_ ᴗ。)", "sad tired sedih capek"], ["(×_×)", "dead tired capek mati"], ["(￣ρ￣)..zzZZ", "sleep tidur ngantuk"], ["(╬ Ò﹏Ó)", "angry marah"], ["(ノಠ益ಠ)ノ彡┻━┻", "table flip angry marah"], ["(҂`з´)", "angry marah"],
        ["(ꐦ°᷄д°᷅)", "angry marah"], ["(¬‿¬)", "smirk side eye"], ["(￢_￢;)", "annoyed suspicious kesal curiga"], ["(°ー°〃)", "confused bingung"], ["(・・ ) ?", "confused question bingung"], ["(⊙ω⊙)", "shock surprised kaget"],
        ["Σ(°ロ°)", "shock surprised kaget"], ["(゜-゜)", "blank stare bengong"], ["(｡•ˇ‸ˇ•｡)", "pout cemberut"], ["(っ˘ω˘ς )", "cozy calm santai"], ["( ˘ ᵕ ˘ )☕", "coffee tea kopi teh"], ["(*´ч`*)", "yum eat makan enak"],
        ["ʕ•̀ω•́ʔ✧", "bear cool beruang keren"], ["φ(．．)", "write note tulis catat"], ["( ˘▽˘)っ🍓", "strawberry stroberi food"], ["_φ(°-°=)", "study belajar write"], ["(ง ˙o˙)ว", "run lari"], ["ᕙ(⇀‸↼‶)ᕗ", "strong kuat muscle"],
        ["(っ◔◡◔)っ ♥", "give gift hadiah love"], ["(づ￣ ³￣)づ", "kiss cium hug"], ["( ˙꒳˙ )", "uwu cute owo"], ["(・ω・)", "owo cute"], [":3", "cute cat kucing"], ["✧˖°", "sparkle bintang"],
        ["⋆.ೃ࿔*:･", "sparkle bintang"], ["♡⃛", "heart love hati"], ["ʚ♡ɞ", "heart wings love hati"], ["˚₊‧꒰ა ☆ ໒꒱ ‧₊˚", "star sparkle bintang"], ["⊹₊ ˚‧︵‿₊୨ᰔ୧₊‿︵‧ ˚ ₊⊹", "ribbon decor pita"], ["✿ ❀ ✿", "flower bunga"],
        ["☁︎ ☁︎ ☁︎", "cloud awan"],
        ["(≧▽≦)", "laugh ketawa happy"], ["ヽ(o^▽^o)ノ", "laugh ketawa yay"], ["(*≧ω≦*)", "laugh ketawa happy"], ["(ノ∀`*)", "laugh ketawa haha"], ["( ﾟ∀ﾟ)ｱﾊﾊ", "laugh ketawa haha wkwk"], ["(≧∇≦)/", "laugh ketawa yay"],
        ["(´∀`*)", "laugh happy ketawa senang"], ["(TᴗT)", "laugh cry ngakak nangis"], ["(*≧艸≦)", "giggle cekikikan laugh"], ["(っ≧ω≦)っ", "giggle excited cekikikan"], ["( ͡° ͜ʖ ͡°)", "smug lenny sus"], ["(￣ー￣)", "smug sombong"],
        ["(￣▽￣*)ゞ", "proud smug bangga"], ["( ˘ ᵕ ˘ )✧", "proud smug bangga"], ["(¬‿¬ )", "smirk mischievous jahil"], ["(ʘ‿ʘ)", "creepy smile serem"], ["(¬◡¬)✧", "scheming plotting jahil"], ["(｀・ω・´)", "determined serious semangat serius"],
        ["(๑•̀ㅂ•́)و✧", "determined semangat fighting"], ["( •̀ ω •́ )✧", "confident proud percaya diri bangga"], ["(￣^￣)ゞ", "salute hormat proud"], ["(˘ ³˘)♪", "proud happy whistle siul"], ["(^_^;)", "nervous awkward canggung gugup"], ["(゜▽゜;)", "nervous awkward gugup"],
        ["(・_・;)", "nervous awkward canggung"], ["(；・∀・)", "nervous awkward canggung"], ["(⌒_⌒;)", "nervous embarrassed canggung malu"], ["(´･_･`)", "awkward uneasy canggung"], ["(；￣Д￣)", "nervous shocked gugup"], ["ヽ(ー_ー )ノ", "whatever terserah"],
        ["(((;ꏿ_ꏿ;)))", "scared takut"], ["(ﾟДﾟ;)", "scared shock takut kaget"], ["(＞﹏＜)", "scared scrunch takut"], ["〜(＞＜)〜", "scared panic panik takut"], ["((((；ﾟДﾟ)))", "scared shaking takut gemetar"], ["(ᗒᗣᗕ)՞", "scream panic teriak panik"],
        ["(◞‸◟；)", "pleading sad mohon sedih"], ["( ⸝⸝´꒳`⸝⸝)", "pleading shy mohon malu"], ["(っ- ‸ – ς)", "pouting sulk ngambek"], ["(´；ω；`)", "pleading cry mohon nangis"], ["( ˘︹˘ )", "sulk pout ngambek cemberut"], ["(・・?", "thinking mikir hmm"],
        ["(￢ω￢)", "thinking hmm mikir"], ["( ˘•ω•˘ ).｡oO", "thinking daydream mikir melamun"], ["(ㆆ_ㆆ)", "suspicious hmm curiga"], ["(￣～￣;)", "hmm thinking ragu"], ["( ´ー`)", "sigh relieved lega"], ["(￣ε￣)", "disappointed kecewa"],
        ["(｡-_-｡)", "unimpressed done datar"], ["(-_-)", "unimpressed done datar"], ["(╯_╰)", "disappointed kecewa"], ["(´-ω-`)", "sigh done capek"], ["_(:3 」∠)_", "tired lying rebahan capek"], ["(¦3[▓▓]", "sleep bed tidur rebahan"],
        ["(@_@)", "dizzy pusing"], ["(✖╭╮✖)", "dead tired capek mati"], ["(*_*)", "dazed starstruck terpesona"], ["(っ˘̩╭╮˘̩)っ", "sick sad sakit sedih"], ["(｡>﹏<｡)", "hurt ouch sakit aduh"], ["(꒪ȏ꒪)", "sick nausea mual"],
        ["(*/▽＼*)", "flustered shy malu"], ["(⁄ ⁄>⁄ ▽ ⁄<⁄ ⁄)", "flustered blush malu"], ["(〃＞＿＜;〃)", "flustered embarrassed malu"], ["(ﾉ*>∀<)ﾉ♡", "excited love blush"], ["(✧ω✧)", "amazed sparkle eyes wow kagum"], ["☆ﾟ.*･｡ﾟ(★ω★)", "starstruck amazed kagum"],
        ["(⊙ˍ⊙)", "stunned bengong"], ["w(°ｏ°)w", "wow amazed kagum"], ["(o_O)", "confused shock bingung"], ["(O_O;)", "shock kaget"], ["(`皿´＃)", "angry furious marah"], ["(╬ಠ益ಠ)", "angry furious marah"],
        ["(・`ω´・)", "angry pout marah"], ["ヽ(｀Д´)ﾉ", "angry yell marah"], ["(ﾉ｀Д´)ﾉ", "angry yell marah"], ["(¬､¬)", "annoyed kesal"], ["(ᵕ—ᴗ—)", "calm content tenang"], ["( ̄︶ ̄)", "content satisfied puas"],
        ["(─‿‿─)", "content happy puas"], ["(´ ω `♡)", "content love tenang"], ["(◡ ‿ ◡ ✿)", "peaceful calm tenang"]
    ]
    property alias line: input
    function pick() { copy(grid.currentIndex); }
    FileView { id: db; path: ""; blockLoading: true }
    FileView {
        id: rec
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/emoji-recent.json"
        blockLoading: true; printErrors: false
    }
    function show() {
        if (!emoji.length) { db.path = Quickshell.shellPath("emoji.json"); try { emoji = JSON.parse(db.text()); db.path = ""; } catch (e) { console.warn("emoji.json", e); }
            try { recent = Object.assign({ emoji: [], faces: [] }, JSON.parse(rec.text())); } catch (e) {} }
        copied = false; fresh = true; settle.restart(); input.text = ""; refresh(); open = true; input.forceActiveFocus();
    }
    function swap() { tab = 1 - tab; fresh = true; settle.restart(); refresh(); }
    function refresh() {
        let words = input.text.toLowerCase().trim().split(/\s+/).filter(x => x), key = tab === 0 ? "emoji" : "faces";
        let all = tab === 0 ? emoji : faces.map(f => [f[0], f[1], f[1]]), out;
        if (!words.length) {
            let r = recent[key];
            out = r.map(c => all.find(e => e[0] === c)).filter(e => e).concat(all.filter(e => r.indexOf(e[0]) < 0));
        } else {        // whole words first, then words that start with it, then anything containing it
            let score = e => words.reduce((s, q) => { if (s < 0) return s; let t = " " + e[2] + " ";
                let k = (" " + e[1].toLowerCase() + " ").indexOf(" " + q + " ") >= 0 ? 4 : t.indexOf(" " + q + " ") >= 0 ? 3 : t.indexOf(" " + q) >= 0 ? 2 : t.indexOf(q) >= 0 ? 1 : -1;
                return k < 0 ? -1 : s + k; }, 0);
            out = all.map((e, i) => [score(e), i, e]).filter(x => x[0] > 0).sort((a, b) => b[0] - a[0] || a[1] - b[1]).map(x => x[2]);
        }
        shown_ = out; grid.currentIndex = 0; grid.positionViewAtBeginning();
    }
    function copy(i) {
        let e = shown_[i]; if (!e || copied) return;
        Quickshell.execDetached(["wl-copy", "--", e[0]]);
        let key = tab === 0 ? "emoji" : "faces", r = Object.assign({}, recent);
        r[key] = [e[0]].concat(r[key].filter(x => x !== e[0])).slice(0, tab === 0 ? 27 : 9);
        recent = r; rec.setText(JSON.stringify(r));
        copied = true; bye.restart();
        Quickshell.execDetached(["pw-play", "--volume=0.3", Quickshell.env("HOME") + "/.config/cute/sounds/kit/reusables/iconbutton/click.wav"]);
    }
    Timer { id: bye; interval: 480; onTriggered: p.close() }

    Item {
        width: parent.width; height: 40
        PxRect {
            width: 400; height: 40; radius: 20
            color: Cute.isLight ? Qt.alpha(Cute.surface0, 0.92) : Qt.rgba(0.14, 0.08, 0.13, 0.75)
            border.width: 2
            border.color: input.text ? Cute.accent : Qt.alpha(Cute.mint, 0.45)
            TextInput {
                id: input
                x: 18; width: parent.width - 36; anchors.verticalCenter: parent.verticalCenter
                color: p.theme.cText; clip: true
                font { family: p.theme.font; pixelSize: 15 }
                focus: p.open
                onTextChanged: if (p.open) p.refresh()
                Keys.onPressed: e => {
                    e.accepted = true;
                    if (Vim.key(e, true) === Qt.Key_Escape) { if (text) text = ""; else p.close(); }
                    else if (p.copied) return;
                    else if (Vim.key(e, true) === Qt.Key_Tab) p.swap();
                    else if (Vim.key(e, true) === Qt.Key_Return || Vim.key(e, true) === Qt.Key_Enter) p.copy(grid.currentIndex);
                    else if (Vim.key(e, true) === Qt.Key_Right) p.nudge(1);
                    else if (Vim.key(e, true) === Qt.Key_Left) p.nudge(-1);
                    else if (Vim.key(e, true) === Qt.Key_Down) grid.moveCurrentIndexDown();
                    else if (Vim.key(e, true) === Qt.Key_Up) grid.moveCurrentIndexUp();
                    else e.accepted = false;
                }
                Text { visible: !parent.text; text: "search…  (cat, love, sedih, makan)"; color: Qt.alpha(p.theme.cSub, 0.6); font: parent.font }
            }
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
            CuteChip { text: "emoji"; on: p.tab === 0; onTapped: if (p.tab) p.swap() }
            CuteChip { text: "kaomoji"; on: p.tab === 1; onTapped: if (!p.tab) p.swap() }
        }
    }

    Item {                                  // the glass box
        id: box
        width: parent.width; height: 348
        Rectangle { anchors.fill: parent; color: p.frame }
        Rectangle { x: 4; y: 4; width: parent.width - 8; height: parent.height - 8; color: Cute.accent }
        Rectangle { x: 4; y: 4; width: parent.width - 8; height: 4; color: Cute.pink }
        Rectangle { x: 12; y: 12; width: parent.width - 24; height: parent.height - 24; color: p.frame }
        Item {
            id: glass
            x: 16; y: 16; width: parent.width - 32; height: parent.height - 32; clip: true
            Canvas {                        // back wall: checks that get darker towards the bottom
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
                anchors.fill: parent; renderStrategy: Canvas.Immediate
                onPaint: { let g = getContext("2d"); for (let y = 0; y < height; y += 32) for (let x = 0; x < width; x += 32) { g.fillStyle = String((Cute.isLight ? Qt.tint((x + y) / 32 % 2 ? "#fff0f7" : "#ffe1ef", Qt.rgba(0.95, 0.5, 0.75, y / height * 0.2)) : Qt.tint((x + y) / 32 % 2 ? "#4a3a66" : "#54426f", Qt.rgba(0.1, 0.04, 0.12, y / height * 0.55)))); g.fillRect(x, y, 32, 32); } }
            }
            GridView {
                id: grid
                readonly property int cols: Math.floor(width / cellWidth)
                readonly property int shift: p.tab === 0 ? 28 : 20      // every other row sits in the gaps of the one above
                x: 20; y: 40; width: 544; height: parent.height - 40
                cellWidth: p.tab === 0 ? 56 : 172; cellHeight: p.tab === 0 ? 50 : 52
                model: p.shown_
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 120
                bottomMargin: 10
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool on: GridView.isCurrentItem
                    readonly property int line: Math.floor(index / grid.cols)
                    width: grid.cellWidth; height: grid.cellHeight
                    z: on ? 2 : 0
                    visible: !(on && p.copied)          // it hangs on the claw now
                    Item {
                        id: prize
                        property real drop: 0
                        x: cell.line % 2 * grid.shift; y: -drop + (cell.on ? -4 : 0); width: parent.width; height: parent.height
                        SequentialAnimation { running: p.fresh; PropertyAction { target: prize; property: "drop"; value: 340 } PauseAnimation { duration: Math.max(0, 5 - cell.line) * 35 + cell.index * 37 % 90 } NumberAnimation { target: prize; property: "drop"; to: 0; duration: 300; easing.type: Easing.OutBounce } }
                        Prize { hit: cell.modelData; n: cell.index; on: cell.on || cm.containsMouse; anchors.fill: parent }
                    }
                    MouseArea {
                        id: cm
                        property point was: Qt.point(-1, -1)
                        x: prize.x; width: parent.width; height: parent.height; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !p.copied
                        onPositionChanged: e => { let q = mapToItem(null, e.x, e.y); if (was.x >= 0 && Math.abs(q.x - was.x) + Math.abs(q.y - was.y) > 1) grid.currentIndex = cell.index; was = q; }
                        onClicked: { grid.currentIndex = cell.index; p.copy(cell.index); }
                    }
                }
            }
            Rectangle { y: 0; width: parent.width; height: 34; color: Qt.rgba(0.14, 0.06, 0.16, Cute.isLight ? 0.12 : 0.5) }
            Rectangle { y: 6; width: parent.width; height: 6; color: Cute.mauve }
            Rectangle { y: 10; width: parent.width; height: 2; color: Qt.darker(Cute.mauve, 1.4) }
            Item {                          // the claw
                id: claw
                readonly property int i: Math.max(0, grid.currentIndex)
                readonly property int line: Math.floor(i / grid.cols)
                readonly property real down: grid.y + line * grid.cellHeight - grid.contentY - 18
                x: Math.round(grid.x + (i % grid.cols) * grid.cellWidth + line % 2 * grid.shift + grid.cellWidth / 2)
                y: p.copied ? 8 : grid.count ? Math.max(8, Math.min(glass.height - 50, down)) : 8
                Behavior on x { enabled: p.open; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: p.open; NumberAnimation { duration: p.copied ? 380 : 170; easing.type: p.copied ? Easing.InOutQuad : Easing.OutCubic } }
                Rectangle { x: -12; y: 2 - claw.y; width: 24; height: 14; color: Qt.darker(Cute.mauve, 1.4) }
                Rectangle { x: -12; y: 2 - claw.y; width: 24; height: 4; color: Cute.mauve }
                Rectangle { x: -2; y: 14 - claw.y; width: 4; height: Math.max(0, claw.y - 10); color: Cute.mauve }
                Prize { visible: p.copied; hit: p.shown_[claw.i] ?? null; n: claw.i; on: true; width: grid.cellWidth; height: grid.cellHeight; x: -width / 2; y: 14 }
                PixSprite { art: p.copied ? "claw1" : "claw0"; c: 3; body: Cute.mauve; accent: Cute.accent; x: -width / 2 + 0.5; y: 0 }
            }
            Repeater {                      // light on the glass
                model: [[40, 26], [84, 10], [430, 18]]
                Item { required property var modelData; x: modelData[0]; Repeater { model: 20; Rectangle { required property int index; x: 140 - index * 8; y: index * 16; width: parent.modelData[0] > 60 && parent.modelData[0] < 90 ? 10 : 22; height: 16; color: "#ffffff"; opacity: 0.045 } } }
            }
            Text { anchors.centerIn: parent; visible: grid.count === 0; text: "nothing found (｡•́︿•̀｡)"; color: p.theme.cText; font { family: p.theme.font; pixelSize: 15 } }
        }
    }

    component Prize: Item {                 // an emoji in its capsule, or a face on a ticket
        property var hit
        property int n: 0
        property bool on: false
        Image { visible: p.tab === 0; anchors.centerIn: parent; width: 52; height: 52; source: p.tab === 0 ? (parent.on ? p.lits : p.balls)[parent.n * 7 % 5] : ""; sourceSize: Qt.size(104, 104); smooth: false }
        Rectangle {
            visible: p.tab === 1; anchors { fill: parent; margins: 4 } color: parent.on ? "#fff6fa" : p.inks[parent.n * 7 % 5]
            Rectangle { anchors { fill: parent; margins: 3 } color: Qt.tint("#fff6fa", Qt.alpha(p.inks[parent.parent.n * 7 % 5], 0.3)) }
            Repeater { model: 2; Rectangle { required property int index; x: index ? parent.width - 4 : -4; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; color: "#3d2c50" } }        // ticket notches
        }
        Text {
            anchors.centerIn: parent; anchors.verticalCenterOffset: p.tab === 0 ? -2 : 0
            width: p.tab === 0 ? implicitWidth : Math.min(implicitWidth, parent.width - 32)
            text: parent.hit ? parent.hit[0] : ""; color: p.tab === 0 ? p.theme.cText : Cute.crust
            textFormat: Text.PlainText
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9
            font.pixelSize: p.tab === 0 ? 26 : 16
        }
    }

    Item {                                  // the controls
        width: parent.width; height: 84
        Item {                              // joystick
            width: 64; height: 84
            PixBox { x: 6; y: 52; width: 52; height: 26; radius: 10; u: 4; color: Cute.crust }
            Item { x: 32; y: 64; rotation: p.lean * 22; Behavior on rotation { NumberAnimation { duration: 70 } } Rectangle { x: -4; y: -42; width: 8; height: 44; color: Cute.mauve } PixBox { x: -14; y: -62; width: 28; height: 28; radius: 14; u: 4; color: Cute.accent } Rectangle { x: -6; y: -56; width: 4; height: 4; color: "#fff6fa" } }
        }
        Rectangle {                         // the little screen says what it is
            x: 78; y: 4; width: 352; height: 34; color: Cute.crust
            Rectangle { anchors { fill: parent; margins: 3 } color: "#1d2a2c" }
            Text { x: 14; width: parent.width - 28; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; textFormat: Text.PlainText; text: p.copied ? "got it! copied" : p.shown_[grid.currentIndex] ? p.shown_[grid.currentIndex][1] : "..."; color: p.copied ? Cute.butter : Cute.mint; font { family: p.theme.font; pixelSize: 15 } }
        }
        Row {                               // one button for every kind
            x: 78; y: 48; spacing: 5; visible: p.tab === 0
            Repeater {
                model: p.kinds
                Item {
                    required property var modelData
                    required property int index
                    width: 34.6; height: 32
                    transform: Hop { press: km.pressed; high: 4 }
                    PixBox { width: 34; height: 32; y: 2; radius: 8; u: 4; color: Qt.darker(p.inks[index % 5], Cute.isLight ? 1.3 : 1.8) }
                    PixBox { width: 34; height: 30; radius: 8; u: 4; color: km.containsMouse ? "#fff6fa" : p.inks[index % 5] }
                    Text { x: 17 - width / 2; y: 15 - height / 2; text: parent.modelData[1]; font.pixelSize: 16 }
                    MouseArea { id: km; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Cute.click(); p.jump(parent.modelData[0]); } }
                }
            }
        }
        Text { x: 78; y: 56; visible: p.tab === 1; text: "arrows move    Enter grab    Tab emoji"; color: Qt.alpha(p.theme.cText, 0.65); font { family: p.theme.font; pixelSize: 12 } }
        Item {                              // the big button
            x: 444; y: 6; width: 64; height: 68
            transform: Hop { press: gm.pressed; high: 4 }
            PixBox { y: 6; width: 64; height: 64; radius: 32; u: 4; color: Qt.darker(Cute.peach, Cute.isLight ? 1.3 : 1.9) }
            PixBox { y: p.copied ? 4 : 0; width: 64; height: 64; radius: 32; u: 4; color: gm.containsMouse ? "#fff6fa" : Cute.peach
                Text { anchors.centerIn: parent; text: "grab"; color: Cute.crust; font { family: p.theme.font; pixelSize: 16 } } }
            MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.copy(grid.currentIndex) }
        }
        Item {                              // prize door, with the last one you took
            x: 522; width: 82; height: 80
            Rectangle { anchors.fill: parent; color: p.frame }
            Rectangle { anchors { fill: parent; margins: 4 } color: Cute.accent }
            Rectangle { x: 10; y: 10; width: 62; height: 60; color: Cute.isLight ? Cute.candy(Cute.mauve, 0.3) : Cute.crust }
            Image { x: 15; y: 17; width: 52; height: 52; visible: !!p.recent.emoji[0]; source: p.balls[2]; sourceSize: Qt.size(104, 104); smooth: false }
            Text { x: 41 - width / 2; y: 41 - height / 2; text: p.recent.emoji[0] ?? ""; font.pixelSize: 26 }
            Rectangle { x: 10; y: 10; width: 62; height: 14; color: Qt.alpha(Cute.pink, 0.35) }
        }
    }

    back: [
        Canvas {                            // the cabinet
            readonly property bool lit: Cute.isLight; onLitChanged: requestPaint()      // repaint on light/dark switch
            anchors.fill: parent; renderStrategy: Canvas.Immediate
            onPaint: {
                let g = getContext("2d"), W = width, H = height; g.clearRect(0, 0, W, H);
                g.fillStyle = String(p.cab); g.fillRect(0, 0, W, H);
                g.fillStyle = String(Qt.lighter(p.cab, 1.14)); for (let x = 0; x < W; x += 48) g.fillRect(x, 0, 24, 100);
                g.fillStyle = String(Qt.darker(p.cab, 1.2)); g.fillRect(0, H - 14, W, 14); g.fillRect(0, 0, 4, H); g.fillRect(W - 4, 0, 4, H);
                for (let j = 0; j < 6; j++) { let k = Math.round(6 - Math.sqrt(36 - (5.5 - j) * (5.5 - j))) * 4; for (let y of [j * 4, H - 4 - j * 4]) { g.clearRect(0, y, k, 4); g.clearRect(W - k, y, k, 4); } }
            }
        },
        Item {                              // the sign, with running lights
            x: p.cardWidth / 2 - 130; y: -18; width: 260; height: 60
            PixBox { anchors.fill: parent; radius: 16; u: 4; color: Cute.accent; line: p.frame }
            PixBox { x: 18; y: 16; width: parent.width - 36; height: 28; radius: 8; u: 4; color: Cute.isLight ? Qt.darker(Cute.mauve, 1.2) : Cute.crust }
            Text { anchors.centerIn: parent; text: p.tab === 0 ? "* emoji *" : "* kaomoji *"; color: p.beat % 4 ? Cute.butter : "#fff6fa"; font { family: p.theme.font; pixelSize: 19 } }
            Repeater {
                model: 26
                Rectangle { required property int index; readonly property bool high: index < 13; x: 20 + (high ? index : 25 - index) * 18; y: high ? 7 : 49; width: 5; height: 5; color: (index + p.beat) % 3 ? Qt.darker(Cute.accent, 1.35) : "#fff6fa" }
            }
        },
        PixSprite { art: "octo"; c: 3; body: Cute.mauve; accent: Cute.accent; alive: p.open; x: 34; y: 18 + (p.copied ? p.beat % 2 * -5 : p.beat % 4 === 0 ? -2 : 0); look: grid.currentIndex % Math.max(1, grid.cols) < 3 ? -1 : grid.currentIndex % Math.max(1, grid.cols) > 5 ? 1 : 0; mood: p.copied ? "happy" : "awake" }
    ]
}
