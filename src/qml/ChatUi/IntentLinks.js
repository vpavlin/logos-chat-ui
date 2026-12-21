.pragma library

// Basecamp intent links in message text: finding them, reading them, and the
// words a card shows for them. Pure functions, no QML, so tests call them as is.
//
// The link form is Basecamp's own (logos-basecamp docs/app-to-app-intents.md §7):
//   basecamp://intent/<name>?p=<base64url of a JSON object>   an intent
//   basecamp://app/<name>                                      open an app
// Chat never acts on a link itself. A click hands the URL to the operating
// system, which gives it back to Basecamp, and Basecamp treats it exactly like a
// link clicked in a browser: only intents a provider opened to links with
// `"web": true` are reachable, the chooser always asks first, and the payload is
// checked against the provider's declaration. Chat's job is only to show the link
// so a person can tell what it is before they click.

// A message is text someone else wrote, so everything here is careful with it:
// bounded sizes, a strict grammar, and nothing from inside the link is ever shown
// as if Chat or Basecamp had said it.
const maxLinkLength = 8192;
const maxLinksPerMessage = 4;

// Intent names follow Basecamp's grammar: 2 to 4 lowercase dot-separated
// segments. App names are module names. The query carries `p` only.
// Two copies: a global one that walks a message, and an anchored one for a
// single link, so reading a link never moves the walk's position.
const linkPattern = /basecamp:\/\/(intent|app)\/([a-z0-9_.-]{1,64})(\?p=[A-Za-z0-9_-]*={0,2})?/g;
const onePattern = /^basecamp:\/\/(intent|app)\/([a-z0-9_.-]{1,64})(\?p=[A-Za-z0-9_-]*={0,2})?$/;
const intentName = /^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*){1,3}$/;
const appName = /^[a-z][a-z0-9_]{0,63}$/;

// What a card calls a well-known intent. Only names with a published meaning
// belong here: the shell's own navigation intents, and RLN's vocabulary
// (logos-rln-module docs/intents.md). The text never comes from the link, since
// a sender could otherwise label a payment "Claim your free gift". The
// sender's own words are the message around the link, shown as theirs.
const known = {
    "basecamp.apps.launch": {
        title: qsTr("Open an app"),
        detail: qsTr("Starts an app in Basecamp.")
    },
    "basecamp.apps.open": {
        title: qsTr("Show an app"),
        detail: qsTr("Opens an app's page in Basecamp.")
    },
    "basecamp.settings.open": {
        title: qsTr("Open Basecamp settings"),
        detail: ""
    },
    "rln.membership.ensure": {
        title: qsTr("Get a messaging membership"),
        detail: qsTr("An RLN membership lets you send messages on Logos.")
    },
    "rln.gift.claim": {
        title: qsTr("Claim a messaging membership"),
        detail: qsTr("A gift: an RLN membership lets you send messages on Logos.")
    }
};

// base64url (no padding needed) to a string, UTF-8 decoded; "" if it isn't.
function fromBase64Url(s) {
    let b = s.replace(/-/g, "+").replace(/_/g, "/");
    while (b.length % 4 !== 0)
        b += "=";
    let bytes;
    try {
        bytes = Qt.atob(b);
    } catch (e) {
        return "";
    }
    return utf8(bytes);
}

// Reads atob's bytes as UTF-8, strictly: a malformed sequence makes the whole
// value unreadable rather than half-read. Qt's atob may already have decoded
// UTF-8 (a character above 0xff says so), and then the text is used as it is.
function utf8(bytes) {
    for (let i = 0; i < bytes.length; i++) {
        if (bytes.charCodeAt(i) > 0xff)
            return bytes;
    }
    let out = "";
    for (let i = 0; i < bytes.length;) {
        const c = bytes.charCodeAt(i);
        let n = 0;
        let cp = 0;
        if (c < 0x80) {
            out += bytes[i++];
            continue;
        } else if (c >= 0xc2 && c < 0xe0) {
            n = 1;
            cp = c & 0x1f;
        } else if (c >= 0xe0 && c < 0xf0) {
            n = 2;
            cp = c & 0x0f;
        } else if (c >= 0xf0 && c < 0xf5) {
            n = 3;
            cp = c & 0x07;
        } else {
            return "";
        }
        if (i + n >= bytes.length)
            return "";
        for (let k = 1; k <= n; k++) {
            const d = bytes.charCodeAt(i + k);
            if ((d & 0xc0) !== 0x80)
                return "";
            cp = (cp << 6) | (d & 0x3f);
        }
        if ((n === 2 && cp < 0x800) || (n === 3 && (cp < 0x10000 || cp > 0x10ffff)) || (cp >= 0xd800 && cp < 0xe000))
            return "";
        out += String.fromCodePoint(cp);
        i += n + 1;
    }
    return out;
}

// One link: {url, kind: "intent"|"app", name, params (object or null),
// paramsValid}. null when the text at hand isn't a link Basecamp would accept.
function parse(url) {
    if (typeof url !== "string" || url.length > maxLinkLength)
        return null;
    const m = onePattern.exec(url);
    if (!m)
        return null;
    const kind = m[1];
    const name = m[2];
    if (kind === "intent" && !intentName.test(name))
        return null;
    if (kind === "app" && (!appName.test(name) || m[3]))
        return null;
    let params = null;
    let paramsValid = true;
    if (m[3]) {
        const text = fromBase64Url(m[3].substring(3));
        try {
            const v = JSON.parse(text);
            if (v !== null && typeof v === "object" && !Array.isArray(v))
                params = v;
            else
                paramsValid = false;
        } catch (e) {
            paramsValid = false;
        }
    }
    return {
        url: url,
        kind: kind,
        name: name,
        params: params,
        paramsValid: paramsValid
    };
}

// The links in a message, in order, each once, at most maxLinksPerMessage.
function find(text) {
    const out = [];
    if (typeof text !== "string" || text.indexOf("basecamp://") < 0)
        return out;
    linkPattern.lastIndex = 0;
    let m;
    while ((m = linkPattern.exec(text)) !== null && out.length < maxLinksPerMessage) {
        const link = parse(m[0]);
        if (link && !out.some(l => l.url === link.url))
            out.push(link);
    }
    return out;
}

// The message with its links taken out, for the text above the cards: a link's
// payload is unreadable, and the card already stands for it. Blank lines and
// spaces the links leave behind are tidied; text that was only links is "".
function withoutLinks(text, links) {
    let t = text;
    for (const l of links)
        t = t.split(l.url).join("");
    return t.replace(/[ \t]+\n/g, "\n").replace(/\n{3,}/g, "\n\n").replace(/[ \t]{2,}/g, " ").trim();
}

// What the card says: {title, detail, name}. `name` is the raw intent name, the
// one part of a link a sender cannot dress up, shown small under the title.
function describe(link) {
    if (link.kind === "app")
        return {
            title: qsTr("Open the app “%1”").replace("%1", link.name),
            detail: qsTr("Starts it in Basecamp."),
            name: "basecamp.apps.launch"
        };
    const k = known[link.name];
    if (k)
        return {
            title: k.title,
            detail: k.detail,
            name: link.name
        };
    return {
        title: qsTr("Open in Basecamp"),
        detail: qsTr("An action another app on your computer can handle."),
        name: link.name
    };
}
