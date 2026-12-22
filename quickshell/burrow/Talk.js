.pragma library
// Everything the mole says. Add lines freely: each list picks one at random (never the same one twice in a row).
// {n} = how many things, {t} = tunnels, {name} = the folder's name. Moods: "awake", "happy", "sleepy".

var last = {};
function pick(key, list) {
    if (list.length === 1) return list[0];
    var i, tries = 0;
    do { i = Math.floor(Math.random() * list.length); } while (list[i] === last[key] && ++tries < 8);
    last[key] = list[i];
    return list[i];
}
function fill(s, v) { return s.replace(/\{(\w+)\}/g, function (m, k) { return v[k] !== undefined ? v[k] : m; }); }

// ---- the first thing said when a window opens
function hello(d) {
    var h = d.getHours(), m = d.getMonth(), day = d.getDate(), wd = d.getDay();
    if (m === 11 && day >= 24 && day <= 26) return pick("hello", ["merry everything! I wrapped my tunnels in tinsel", "happy holidays! there's a present in one of these folders (probably)"]);
    if ((m === 11 && day === 31) || (m === 0 && day === 1)) return pick("hello", ["happy new year! time for a big clean-up dig?", "new year, new tunnels!"]);
    if (m === 1 && day === 14) return "happy valentine's day! I ♥ your files";
    if (m === 9 && day === 31) return "boo! spooky tunnels today";
    var l;
    if (h < 5) l = ["it's very late... I'll keep the lamp on for you", "shh, the other moles are asleep", "still digging at this hour? don't forget to sleep", "midnight snack? I found a worm"];
    else if (h < 11) l = ["good morning! fresh soil today", "morning! I've had my tea, let's dig", "rise and shine, tunnel friend", "good morning! the dirt is nice and cool"];
    else if (h < 14) l = ["hello! lunch-time digging?", "good afternoon! busy day?", "hi hi! what are we looking for?"];
    else if (h < 18) l = ["good afternoon! let's find something", "hello again! the tunnels missed you", "afternoon! I tidied a little"];
    else if (h < 22) l = ["good evening! cosy digging time", "evening! the stars are out up there", "welcome back! long day?"];
    else l = ["getting late! one more dig, then bed?", "night-time tunnels are the comfiest", "good night soon? I'm yawning already"];
    if (wd === 5 && h >= 14) l = l.concat(["it's friday! almost a weekend nap"]);
    if (wd === 1 && h < 12) l = l.concat(["monday again... I brought extra snacks"]);
    if (m === 11 || m <= 1) l = l.concat(["it's cold up there, warm down here"]);
    return pick("hello", l);
}

// ---- what's in a folder
function folder(v) {
    // v: { name, here, home, n, dirs, files, kinds: {image, audio, video, text, code, archive, document}, hidden, big }
    var n = v.n, base = v.name.toLowerCase(), vv = { n: thing(n), t: tunnel(v.dirs), name: v.name };
    if (n === 0) return [pick("empty", ["nothing dug here yet...", "empty! a quiet little room", "just soil here. want to make something? (Ctrl+Shift+N)", "no files, only worms"]), "sleepy"];
    var special = {
        "downloads": ["Downloads: {n}. the drop-off pile!", "everything you ever downloaded lands here ({n})", "Downloads: {n}. maybe time for a tidy-up?"],
        "pictures": ["Pictures! {n} to look at", "the photo album ({n})", "Pictures: {n}. say cheese!"],
        "music": ["Music! *wiggles to the beat*", "the music room: {n}", "Music: {n}. any good songs in here?"],
        "videos": ["Videos: {n}. popcorn ready?", "the movie room ({n})"],
        "documents": ["Documents: {n}. the serious tunnels", "all the important papers ({n})"],
        "desktop": ["the Desktop: {n}", "Desktop! things you wanted close by ({n})"],
        "screenshots": ["Screenshots: {n}. caught on camera!", "{n} screenshots. you snap a lot!"],
        "wallpapers": ["the wallpaper gallery ({n}). so pretty", "Wallpapers: {n}. which one's your favourite?"],
        ".config": ["the settings cave ({n}). careful in here!", ".config: where all the knobs live ({n})"],
        ".cache": ["the cache: leftovers apps keep for later ({n})"],
        "trash": ["the Trash: {n}"],
        "tugas": ["schoolwork! {n}. you can do it", "Tugas: {n}. good luck with the assignments!"],
        "magang": ["the internship tunnel ({n}). go go!"],
        "src": ["source code! {n}. very clever stuff"],
        "games": ["Games! {n}. play time?"]
    };
    if (v.here === "/") return [pick("f", ["the very top of the world: /", "the root of everything! {t}".replace("{t}", vv.t)]), "awake"];
    if (v.here === v.home) return [pick("home", ["welcome home! " + summary(vv, v), "home sweet burrow: " + summary(vv, v), "back home! " + summary(vv, v)]), "happy"];
    if (special[base]) return [fill(pick("s" + base, special[base]), vv), "happy"];
    var k = v.kinds, f = v.files;
    if (f >= 4 && k.image >= f * 0.7) return [fill(pick("img", ["{name}: {n}, mostly pictures. pretty!", "a gallery! {n}", "{name}: so many pictures ({n}). Space for a quick look"]), vv), "happy"];
    if (f >= 4 && k.audio >= f * 0.7) return [fill(pick("aud", ["{name}: songs! {n}", "a music room ({n}). Space plays one"]), vv), "happy"];
    if (f >= 3 && k.video >= f * 0.7) return [fill(pick("vid", ["{name}: videos ({n}). movie night?", "{n}, mostly videos"]), vv), "happy"];
    if (f >= 4 && k.code >= f * 0.6) return [fill(pick("code", ["{name}: code! {n}. beep boop", "programming tunnels ({n})"]), vv), "awake"];
    if (f >= 3 && k.document >= f * 0.6) return [fill(pick("doc", ["{name}: papers and documents ({n})", "lots of reading here ({n})"]), vv), "awake"];
    if (f >= 3 && k.archive >= f * 0.6) return [fill(pick("zip", ["{name}: packed boxes ({n})", "so many zips! ({n})"]), vv), "awake"];
    if (n > 400) return [fill(pick("big", ["whoa, {n}! a giant cavern", "{n}! I'll need a bigger lamp", "{n}... type to jump to one"]), vv), "awake"];
    if (n === 1) return [fill(pick("one", ["{name}: just one thing, all alone", "{name}: a tiny room with one thing"]), vv), "awake"];
    if (v.dirs === n) return [fill(pick("dirs", ["{name}: {t} to dig into", "{name}: tunnels everywhere ({t})", "{name}: {t}. which way?"]), vv), "awake"];
    return [fill(pick("plain", ["{name}: " + summary(vv, v), "{name}! " + summary(vv, v), "here's {name}: " + summary(vv, v)]), vv), "awake"];
}
function summary(vv, v) { return v.dirs === v.n ? vv.t + " to dig into." : v.dirs ? vv.n + ", " + vv.t + " to dig into." : vv.n + "."; }
function thing(n) { return n === 1 ? "1 thing" : n + " things"; }
function tunnel(n) { return n === 1 ? "1 tunnel" : n + " tunnels"; }

// ---- clicking the mole
var pokes = 0;
function poke() {
    pokes++;
    if (pokes % 12 === 0) return ["ok ok, I'm awake! I'm awake!", "awake"];
    if (pokes % 7 === 0) return ["hehe, that tickles!", "happy"];
    return [pick("poke", [
        "hi! need help? F1 shows every shortcut", "boop!", "my glasses are for reading file names", "I can dig through every folder below: press Enter in the search",
        "Space shows a quick look at anything", "did you know? Ctrl+Z undoes almost everything I do", "right-click a folder to give it a colour and a friend",
        "I like the smell of fresh folders", "tip: drag files onto the signposts up top to move them there", "middle-click a folder to open it in a new tab",
        "tags help you find things later: right-click → tags", "I'm a mole. I live here. I love it here", "*adjusts glasses*", "*happy digging noises*",
        "worms are my coworkers", "tip: Ctrl+L lets you type where to go", "pssst, Ctrl+Shift+T brings back a closed tab", "you can lasso files: drag on the empty soil",
        "I keep the Trash safe, you can always put things back", "my favourite folder? yours!", "Ctrl+scroll makes everything bigger or smaller"]), "happy"];
}

// ---- thinking out loud when nothing happens for a while
function idle(d) {
    var h = d.getHours();
    var l = ["*hums a digging song*", "*polishes glasses*", "I wonder what's under the next folder...", "the soil is nice today", "*counts worms* ...14, 15...",
             "a beetle just walked past. hi beetle!", "*stretches little paws*", "I'm here if you need me", "tidying the tunnels while you think",
             "I heard a rumour there's a lost file in Downloads", "dig, dig, dig..."];
    if (h >= 23 || h < 5) l = l.concat(["*yawns* so sleepy...", "the moon is out. it's bedtime somewhere", "zzz... huh? I'm awake!"]);
    if (h >= 6 && h < 10) l = l.concat(["*sips morning tea*"]);
    return [pick("idle", l), h >= 23 || h < 5 ? "sleepy" : "awake"];
}

// ---- when a big job finishes, after copies etc. (extra cheer now and then)
function cheer() { return pick("cheer", ["all done!", "phew, done!", "ta-da!", "done and dusted", "finished! *wipes paws*"]); }

// ---- a folder's character visiting: [what the mole says, what the friend says]
var friends = {
    owl: "hoo hoo! I've been guarding your papers", pigeon: "coo! I brought you more downloads", chameleon: "*changes colour to match the sky*",
    cat: "mrrp. play me a song?", ufo: "beep boop, greetings, mole", hedgehog: "I keep the backups safe. prickly safe",
    baker: "fresh bread from Applications!", astro: "houston, the burrow looks great", frog: "ribbit! all the code compiled. probably",
    ham: "*stuffs cheeks with files*", ghost: "boo... I mean, hi!", penguin: "it's chilly on the Desktop", foxy: "the internship tunnel is going great!",
    puppy: "woof! work says hi", axo: "blub! the designs look lovely", chick: "peep peep!", bunny: "*hops in a circle*",
    dragon: "I'm only here for the snacks", mouse: "squeak! I found a crumb in Downloads", piggy: "oink! is it snack time?",
    whale: "*splashes* the tunnels are a bit dry", puff: "*puffs up* hello!", octo: "I can hold eight files at once!",
    racc: "I may have rummaged through the Trash...", fishy: "blub blub, nice to see you"
};
var names = { axo: "axolotl", foxy: "fox", ham: "hamster", astro: "the astronaut", racc: "raccoon", octo: "octopus", puff: "pufferfish",
              fishy: "fish", ufo: "the ufo", baker: "the baker", piggy: "piggy", puppy: "puppy" };
function visit(art, folder) {
    var say = friends[art] || "hello hello!";
    art = names[art] || art;
    return [pick("visit", ["oh! " + art + " from " + folder + " came to visit!", "look who's here: " + art + " from " + folder + "!", "knock knock! it's " + art + " from " + folder]),
            art + ": “" + say + "”"];
}
