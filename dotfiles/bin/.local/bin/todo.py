#!/usr/bin/env python3
# SAOS Todo – eine .md pro Todo in ~/todos/, Frontmatter + Notiz + "## Steps"
import curses
import re
import subprocess
import textwrap
from pathlib import Path

TODOS = Path.home() / "todos"


def slug(title):
    s = title.lower()
    for a, b in (("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss")):
        s = s.replace(a, b)
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-") or "todo"


def load(path):
    text = path.read_text()
    _, head, body = text.split("---\n", 2)
    meta = dict(line.split(":", 1) for line in head.splitlines() if ":" in line)
    note, _, steps = body.partition("## Steps\n")
    return {
        "path": path,
        "title": meta["title"].strip(),
        "prio": int(meta["prio"]),
        "deadline": meta.get("deadline", "").strip(),
        "done": meta.get("done", "").strip() == "ja",
        "note": note.strip(),
        "steps": [[m[1] == "x", m[2]] for m in re.finditer(r"^- \[( |x)\] (.*)$", steps, re.M)],
    }


def save(t):
    lines = ["---", f"title: {t['title']}", f"prio: {t['prio']}", f"deadline: {t['deadline']}".rstrip()] + (["done: ja"] if t["done"] else []) + ["---", ""]
    if t["note"]:
        lines += [t["note"], ""]
    lines += ["## Steps"] + [f"- [{'x' if done else ' '}] {text}" for done, text in t["steps"]]
    t["path"].write_text("\n".join(lines) + "\n")


def load_all():
    TODOS.mkdir(exist_ok=True)
    todos = [load(p) for p in TODOS.glob("*.md")]
    # erledigte ganz nach unten, leere Deadline ans Ende innerhalb gleicher Prio
    return sorted(todos, key=lambda t: (t["done"], t["prio"], t["deadline"] or "9999"))


def new(title, prio):
    t = {"path": TODOS / f"{slug(title)}.md", "title": title, "prio": prio, "deadline": "", "done": False, "note": "", "steps": []}
    save(t)
    return t


def ask(scr, y, label):
    """Einzeilige Eingabe; Enter = fertig, Esc = abbrechen (None)."""
    text = ""
    curses.curs_set(1)
    while True:
        scr.move(y, 0)
        scr.clrtoeol()
        scr.addnstr(y, 0, label + text, curses.COLS - 1)
        k = scr.get_wch()
        if k == "\x1b":
            text = None
            break
        if k in ("\n", "\r", curses.KEY_ENTER):
            break
        if k in ("\x7f", "\b", curses.KEY_BACKSPACE):
            text = text[:-1]
        elif isinstance(k, str) and k.isprintable():
            text += k
    curses.curs_set(0)
    return text



WORD = re.compile(r"\w+")


class Editor:
    """Text mit mehreren Cursorn. Cursor = [anker, kopf] als Offsets in self.text; der letzte ist der Haupt-Cursor."""

    def __init__(self, text):
        self.text = text
        self.cursors = [[len(text), len(text)]]
        self.undo, self.redo = [], []
        self.last = None  # Art der letzten Änderung, damit Tippen ein Undo-Schritt bleibt

    def rc(self, pos):
        return self.text.count("\n", 0, pos), pos - (self.text.rfind("\n", 0, pos) + 1)

    def pos(self, r, c):
        lines = self.text.split("\n")
        r = max(0, min(r, len(lines) - 1))
        return sum(len(line) + 1 for line in lines[:r]) + max(0, min(c, len(lines[r])))

    # --- Ziele für Cursor-Bewegungen
    def target(self, how, p):
        t = self.text
        r, c = self.rc(p)
        if how == "left":
            return max(0, p - 1)
        if how == "right":
            return min(len(t), p + 1)
        if how == "up":
            return 0 if r == 0 else self.pos(r - 1, c)
        if how == "down":
            return len(t) if r == t.count("\n") else self.pos(r + 1, c)
        if how == "home":
            return p - c
        if how == "end":
            e = t.find("\n", p)
            return len(t) if e < 0 else e
        if how == "top":
            return 0
        if how == "bottom":
            return len(t)
        if how == "wleft":
            while p and not (t[p - 1].isalnum() or t[p - 1] == "_"):
                p -= 1
            while p and (t[p - 1].isalnum() or t[p - 1] == "_"):
                p -= 1
            return p
        if how == "wright":
            while p < len(t) and not (t[p].isalnum() or t[p] == "_"):
                p += 1
            while p < len(t) and (t[p].isalnum() or t[p] == "_"):
                p += 1
            return p

    def move(self, how, select):
        for cur in self.cursors:
            a, h = cur
            if not select and a != h and how in ("left", "right"):
                h = min(a, h) if how == "left" else max(a, h)  # Auswahl aufheben, an ihren Rand springen
            else:
                h = self.target(how, h)
            cur[:] = [a if select else h, h]
        self.last = None
        self.merge()

    def merge(self):
        """Überlappende Cursor zusammenlegen; der Haupt-Cursor bleibt der letzte."""
        out = []
        for cur in sorted(self.cursors, key=min):
            prev = out[-1] if out else None
            if prev and (min(cur) < max(prev) or cur[1] == prev[1]):
                lo, hi = min(prev + cur), max(prev + cur)
                prev[:] = [lo, hi] if prev[0] <= prev[1] else [hi, lo]
            else:
                out.append(cur)
        main = next((c for c in out if c is self.cursors[-1]), out[-1])
        self.cursors = [c for c in out if c is not main] + [main]

    # --- Änderungen
    def edit(self, change, kind=None):
        """change(anker, kopf, i) -> (start, ende, einfügen) für jeden Cursor (i = Nr. von oben)."""
        if kind is None or kind != self.last:
            self.undo.append((self.text, [c[:] for c in self.cursors]))
            self.redo.clear()
        self.last = kind
        parts, prev, delta = [], 0, 0
        for i, cur in enumerate(sorted(self.cursors, key=min)):
            s, e, ins = change(*cur, i)
            s = max(s, prev)
            e = max(e, s)
            parts += [self.text[prev:s], ins]
            cur[:] = [s + delta + len(ins)] * 2
            delta += len(ins) - (e - s)
            prev = e
        parts.append(self.text[prev:])
        self.text = "".join(parts)
        self.merge()

    def insert(self, s, kind=None):
        self.edit(lambda a, h, i: (min(a, h), max(a, h), s), kind)

    def backspace(self):
        self.edit(lambda a, h, i: (min(a, h), max(a, h), "") if a != h else (max(0, h - 1), h, ""), "del")

    def delete(self):
        self.edit(lambda a, h, i: (min(a, h), max(a, h), "") if a != h else (h, min(len(self.text), h + 1), ""), "del")

    def selections(self):
        return [self.text[min(c):max(c)] for c in sorted(self.cursors, key=min) if c[0] != c[1]]

    def cut(self):
        self.edit(lambda a, h, i: (min(a, h), max(a, h), ""))

    def paste(self, clip):
        parts = clip.split("\n")
        if len(self.cursors) > 1 and len(parts) == len(self.cursors):
            self.edit(lambda a, h, i: (min(a, h), max(a, h), parts[i]))  # eine Zeile pro Cursor
        else:
            self.insert(clip)

    def select_all(self):
        self.cursors = [[0, len(self.text)]]

    def select_next(self):
        """Strg+J: Wort unter dem Cursor auswählen, danach jeweils das nächste Vorkommen dazunehmen."""
        a, h = self.cursors[-1]
        if a == h:
            m = next((m for m in WORD.finditer(self.text) if m.start() <= h <= m.end()), None)
            if m:
                self.cursors[-1][:] = [m.start(), m.end()]
            return
        needle = self.text[min(a, h):max(a, h)]
        taken = {min(c) for c in self.cursors}
        found, i = [], self.text.find(needle)
        while i >= 0:
            if i not in taken:
                found.append(i)
            i = self.text.find(needle, i + 1)
        if found:
            o = next((o for o in found if o >= max(a, h)), found[0])  # nach dem Haupt-Cursor, sonst von oben
            self.cursors.append([o, o + len(needle)])
            self.last = None
            self.merge()

    def undo_redo(self, back):
        src, dst = (self.undo, self.redo) if back else (self.redo, self.undo)
        if src:
            dst.append((self.text, [c[:] for c in self.cursors]))
            self.text, self.cursors = src.pop()
            self.last = None


# Tastenname -> (Bewegung, mit Auswahl)
MOVES = {
    "KEY_LEFT": ("left", False), "KEY_SLEFT": ("left", True),
    "KEY_RIGHT": ("right", False), "KEY_SRIGHT": ("right", True),
    "KEY_UP": ("up", False), "KEY_SR": ("up", True), "kUP": ("up", True),
    "KEY_DOWN": ("down", False), "KEY_SF": ("down", True), "kDN": ("down", True),
    "KEY_HOME": ("home", False), "KEY_SHOME": ("home", True),
    "KEY_END": ("end", False), "KEY_SEND": ("end", True),
    "kLFT5": ("wleft", False), "kLFT6": ("wleft", True),
    "kRIT5": ("wright", False), "kRIT6": ("wright", True),
    "kHOM5": ("top", False), "kHOM6": ("top", True),
    "kEND5": ("bottom", False), "kEND6": ("bottom", True),
}


def clip_copy(text):
    try:
        subprocess.run(["wl-copy"], input=text, text=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=2)
    except (OSError, subprocess.TimeoutExpired):
        pass


def clip_paste():
    try:
        return subprocess.run(["wl-paste", "-n"], capture_output=True, text=True, timeout=2).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def edit_note(scr, y, text):
    """Mehrzeiliger Editor ab Zeile y; Strg+S = speichern, Esc = abbrechen (None)."""
    ed, top, drag = Editor(text), 0, False
    curses.mousemask(curses.BUTTON1_PRESSED | curses.BUTTON1_RELEASED | curses.REPORT_MOUSE_POSITION)
    print("\033[?1002h", end="", flush=True)  # Mausbewegung bei gedrückter Taste melden (Ziehen = markieren)
    curses.curs_set(1)
    try:
        while True:
            lines = ed.text.split("\n")
            height = curses.LINES - y - 2
            pr, pc = ed.rc(ed.cursors[-1][1])
            top = min(max(top, pr - height + 1), pr)
            for i in range(y, curses.LINES):
                scr.move(i, 0)
                scr.clrtoeol()
            scr.addnstr(y, 0, "NOTIZ   ^S speichern  Esc abbrechen  ^C ^X ^V  ^A alles  ^J nächstes gleiches  ^Z ^Y",
                        curses.COLS - 1, curses.A_DIM)
            for i, line in enumerate(lines[top:top + height]):
                scr.addnstr(y + 1 + i, 4, line, curses.COLS - 5)
            # Auswahlen und Neben-Cursor invertiert darüberlegen
            for cur in ed.cursors:
                lo, hi = min(cur), max(cur)
                if lo == hi and cur is ed.cursors[-1]:
                    continue
                (r0, c0), (r1, c1) = ed.rc(lo), ed.rc(hi)
                for r in range(max(r0, top), min(r1, top + height - 1) + 1):
                    a = c0 if r == r0 else 0
                    b = c1 if r == r1 else len(lines[r]) + 1
                    n = min(max(b - a, 1), curses.COLS - 1 - (4 + a))
                    if n > 0:
                        scr.chgat(y + 1 + r - top, 4 + a, n, curses.A_REVERSE)
            scr.move(y + 1 + pr - top, min(4 + pc, curses.COLS - 1))

            k = scr.get_wch()
            name = curses.keyname(k).decode() if isinstance(k, int) else ""
            if k == "\x13":
                return ed.text.strip()
            if k == "\x1b":
                if len(ed.cursors) > 1:
                    ed.cursors = ed.cursors[-1:]
                elif ed.cursors[0][0] != ed.cursors[0][1]:
                    ed.cursors[0][0] = ed.cursors[0][1]
                else:
                    return None
            elif name in MOVES:
                ed.move(*MOVES[name])
            elif k == curses.KEY_MOUSE:
                try:
                    _, mx, my, _, bstate = curses.getmouse()
                except curses.error:
                    continue
                p = ed.pos(top + my - y - 1, mx - 4)
                if bstate & curses.BUTTON1_PRESSED and y < my:
                    ed.cursors, drag = [[p, p]], True
                elif bstate & curses.REPORT_MOUSE_POSITION and drag:
                    ed.cursors[-1][1] = p
                elif bstate & curses.BUTTON1_RELEASED:
                    drag = False
                ed.last = None
            elif k in ("\r", curses.KEY_ENTER):
                ed.insert("\n")
            elif k == "\n":  # Strg+J (Enter kommt dank nonl() als \r)
                ed.select_next()
            elif k in ("\x7f", "\b", curses.KEY_BACKSPACE):
                ed.backspace()
            elif k == curses.KEY_DC:
                ed.delete()
            elif k == "\t":
                ed.insert("    ")
            elif k == "\x01":
                ed.select_all()
            elif k in ("\x03", "\x18"):
                if ed.selections():
                    clip_copy("\n".join(ed.selections()))
                    if k == "\x18":
                        ed.cut()
            elif k == "\x16":
                ed.paste(clip_paste())
            elif k in ("\x1a", "\x19"):
                ed.undo_redo(k == "\x1a")
            elif isinstance(k, str) and k.isprintable():
                ed.insert(k, "type")
    finally:
        print("\033[?1002l", end="", flush=True)
        curses.mousemask(curses.BUTTON1_PRESSED)
        curses.curs_set(0)


# Farben aus `timer` (Kachel), dazu die SAOS-Tokens. Schlüssel = 256er-Index, der exakt umgefärbt wird
# oder, wenn das Terminal das nicht kann, als nächstliegende Farbe stehen bleibt.
PALETTE = {
    88: "7b1230",   # -red
    199: "ff5fa2",  # -pink
    154: "a6ff00",  # -green
    117: "89cff0",  # -blue
    16: "000000",
    231: "ffffff",
    53: "2a2a30",   # grid-ink: erledigte Zettel
    245: "8a8a94",  # color-text-muted
    171: "4d8dff",  # color-line: Rahmen um den gewählten Zettel
}
# Prio 1–5 -> (Papier, Schrift); fünf Prios, vier Timer-Farben: 4 und 5 teilen sich Babyblau
PAPER = {1: (88, 231), 2: (199, 16), 3: (154, 16), 4: (117, 16), 5: (117, 16)}
DONE_PAIR, LINE_PAIR, FOLD_PAIR = 6, 7, 10  # FOLD_PAIR + prio bzw. FOLD_PAIR für erledigte

CARD_W, CARD_H = 26, 9  # Mindestbreite, feste Höhe eines zugeklappten Zettels
MARGIN, GAP_X, GAP_Y = 2, 2, 1
LIST_Y = 2  # erste Bildschirmzeile der Zettel (0 Hilfe, 1 Eingabe)


def init_colors():
    curses.use_default_colors()
    if curses.can_change_color():
        for i, h in PALETTE.items():
            curses.init_color(i, *(int(h[n:n + 2], 16) * 1000 // 255 for n in (0, 2, 4)))
    for p, (paper, ink) in PAPER.items():
        curses.init_pair(p, ink, paper)
        curses.init_pair(FOLD_PAIR + p, paper, -1)
    curses.init_pair(DONE_PAIR, 245, 53)
    curses.init_pair(FOLD_PAIR, 53, -1)
    curses.init_pair(LINE_PAIR, 171, -1)


def clip(lines, width, count):
    """Höchstens count Zeilen; was nicht passt, endet auf …"""
    if len(lines) <= count:
        return lines
    return lines[:count - 1] + [lines[count - 1][:width - 1] + "…"]


def card_lines(t, width, is_open):
    """Inhalt eines Zettels ohne Rand: Liste aus (Text, Attribut, Step-Index oder None)."""
    title = textwrap.wrap(("✓ " if t["done"] else "") + t["title"], width) or [""]
    if not is_open:
        title = clip(title, width, 4)
    lines = [(f"{t['deadline']:>{width}}" if t["deadline"] else "", 0, None), ("", 0, None)]
    lines += [(line, curses.A_BOLD, None) for line in title]
    if not is_open:
        if t["steps"]:
            done = sum(1 for d, _ in t["steps"] if d)
            lines += [("", 0, None)] * (CARD_H - 3 - len(lines)) + [(f"{done}/{len(t['steps'])} Steps", 0, None)]
        return lines
    lines.append(("", 0, None))
    for par in t["note"].split("\n") if t["note"] else []:
        lines += [(line, 0, None) for line in textwrap.wrap(par, width) or [""]]
    if t["note"]:
        lines.append(("", 0, None))
    for j, (done, text) in enumerate(t["steps"]):
        wrapped = textwrap.wrap(text, width - 4) or [""]
        lines.append((f"[{'x' if done else ' '}] {wrapped[0]}", 0, j))
        lines += [("    " + more, 0, j) for more in wrapped[1:]]
    lines.append(("+ Step", 0, None))
    return lines


def layout(todos, opened, width):
    """Zettel in Spalten anordnen; der offene bekommt eine ganze Zeile. y zählt ab Listenanfang, ohne Scrollen."""
    columns = max(1, (width - 2 * MARGIN + GAP_X) // (CARD_W + GAP_X))
    w = (width - 2 * MARGIN - (columns - 1) * GAP_X) // columns
    cards, y, col = [], 1, 0  # Zeile 0 bleibt frei für den Auswahlrahmen
    for t in todos:
        if t["path"] == opened:
            if col:
                y, col = y + CARD_H + GAP_Y, 0
            full = width - 2 * MARGIN
            lines = card_lines(t, full - 4, True)
            h = len(lines) + 2
            cards.append({"t": t, "y": y, "x": MARGIN, "w": full, "h": h, "lines": lines})
            y += h + GAP_Y
            continue
        cards.append({"t": t, "y": y, "x": MARGIN + col * (w + GAP_X), "w": w, "h": CARD_H, "lines": card_lines(t, w - 4, False)})
        col += 1
        if col == columns:
            y, col = y + CARD_H + GAP_Y, 0
    return cards


def draw_card(put, c, step, selected):
    """step = Index des gewählten Steps auf diesem Zettel oder None."""
    t, y, x, w, h = c["t"], c["y"], c["x"], c["w"], c["h"]
    pair = curses.color_pair(DONE_PAIR if t["done"] else t["prio"])
    for i in range(h):
        put(y + i, x, " " * w, pair)
    for i, (text, attr, j) in enumerate(c["lines"][:h - 2]):
        if text:
            put(y + 1 + i, x + 2, text, pair | attr | (curses.A_REVERSE if j is not None and j == step else 0))
    put(y + 1, x + 2, f"P{t['prio']}", pair)
    # Eselsohr unten rechts: Papierfarbe auf Fenstergrund
    put(y + h - 1, x + w - 1, "◤", curses.color_pair(FOLD_PAIR + (0 if t["done"] else t["prio"])))
    if selected:
        line = curses.color_pair(LINE_PAIR)
        put(y - 1, x - 1, "┌" + "─" * w + "┐", line)
        put(y + h, x - 1, "└" + "─" * w + "┘", line)
        for i in range(h):
            put(y + i, x - 1, "│", line)
            put(y + i, x + w, "│", line)


def main(scr):
    curses.set_escdelay(25)
    curses.curs_set(0)
    curses.raw()  # Strg+S erreicht die App statt XOFF
    curses.nonl()  # Enter (\r) und Strg+J (\n) unterscheidbar
    init_colors()
    curses.mousemask(curses.BUTTON1_PRESSED)
    curses.mouseinterval(0)
    todos, opened, sel, top = load_all(), None, 0, 0

    def build():
        # Wählbar sind Zettel und die Steps des offenen Zettels: (Art, Todo, Step-Index)
        rows = []
        for t in todos:
            rows.append(("todo", t, None))
            if t["path"] == opened:
                rows += [("step", t, j) for j in range(len(t["steps"]))]
        return rows

    def changed(t, j=None):
        """Speichern, neu laden, Auswahl auf dasselbe Todo bzw. denselben Step setzen."""
        nonlocal todos, sel, rows
        save(t)
        todos = load_all()
        rows = build()
        sel = next((i for i, r in enumerate(rows) if r[1]["path"] == t["path"] and r[2] == j), 0)

    def anchors(cards):
        """Bildschirmunabhängige Position (y, x, Zettel) jeder wählbaren Zeile, parallel zu rows."""
        out = []
        for c in cards:
            out.append((c["y"], c["x"], c))
            seen = set()
            for i, (_, _, j) in enumerate(c["lines"]):
                if j is not None and j not in seen:
                    seen.add(j)
                    out.append((c["y"] + 1 + i, c["x"], c))
        return out

    rows = build()
    while True:
        height, width = scr.getmaxyx()
        cards = layout(todos, opened, width)
        where = anchors(cards)
        view = height - LIST_Y

        # Scrollen: gewählten Zettel samt Rahmen sichtbar halten, bei übergroßem die gewählte Zeile
        if where:
            ay, _, c = where[sel]
            lo, hi = c["y"] - 1, c["y"] + c["h"] + 1
            if hi - lo > view:
                lo, hi = ay - 1, ay + 2
            top = max(0, hi - view, min(top, lo)) if hi - view > top else max(0, min(top, lo))

        def put(y, x, s, attr=0):
            y += LIST_Y - top
            if LIST_Y <= y < height and x < width:
                try:
                    scr.addnstr(y, x, s, width - x, attr)
                except curses.error:  # letzte Zelle des Fensters
                    pass

        scr.erase()
        scr.addnstr(0, 0, "TODO   n neu  1-5 +/- prio  d deadline  e notiz  s step  ␣ abhaken  ⌫ löschen  q", width - 1, curses.A_DIM)
        chosen = where[sel][2] if where else None
        for c in cards:
            if c is not chosen:
                draw_card(put, c, None, False)
        if chosen:  # zuletzt, damit der Rahmen nicht übermalt wird
            draw_card(put, chosen, rows[sel][2], True)
        k = scr.get_wch()
        kind, t, j = rows[sel][:3] if rows else (None, None, None)
        if k in ("q", "\x1b"):
            return
        if k == curses.KEY_MOUSE:
            try:
                _, mx, my, _, _ = curses.getmouse()
            except curses.error:  # Loslassen der Taste: maskiert, aber trotzdem KEY_MOUSE
                continue
            vy = my - LIST_Y + top
            hit = next((c for c in cards if my >= LIST_Y and c["y"] <= vy < c["y"] + c["h"] and c["x"] <= mx < c["x"] + c["w"]), None)
            if hit:
                i = vy - hit["y"] - 1
                step = hit["lines"][i][2] if 0 <= i < len(hit["lines"]) else None
                sel = next(n for n, r in enumerate(rows) if r[1] is hit["t"] and r[2] == step)
                kind, t, j = rows[sel][:3]
                if kind == "todo":
                    k = "\n"
        if k in (curses.KEY_LEFT, curses.KEY_RIGHT) and rows:
            sel = max(0, min(len(rows) - 1, sel + (1 if k == curses.KEY_RIGHT else -1)))
        elif k in (curses.KEY_DOWN, curses.KEY_UP) and rows:
            # nächste Zeile in Pfeilrichtung, darin der Zettel mit der nächstliegenden Spalte
            sign = 1 if k == curses.KEY_DOWN else -1
            ay, ax, _ = where[sel]
            ahead = [n for n, w in enumerate(where) if (w[0] - ay) * sign > 0]
            if ahead:
                sel = min(ahead, key=lambda n: (abs(where[n][0] - ay), abs(where[n][1] - ax)))
        elif k in ("\n", "\r", curses.KEY_ENTER) and kind == "todo":
            opened = None if opened == t["path"] else t["path"]
            rows = build()
            sel = next(i for i, r in enumerate(rows) if r[0] == "todo" and r[1] is t)
        elif k == "n":
            title = ask(scr, 1, "Titel: ")
            p = title and ask(scr, 1, "Prio 1-5: ")
            if p in ("1", "2", "3", "4", "5"):
                changed(new(title, int(p)))
        elif not t:
            continue
        elif k in ("1", "2", "3", "4", "5"):
            t["prio"] = int(k)
            changed(t, j)
        elif k in ("+", "-"):
            t["prio"] = max(1, min(5, t["prio"] + (1 if k == "+" else -1)))
            changed(t, j)
        elif k == "d":
            d = ask(scr, 1, "Deadline (YYYY-MM-DD, leer = keine): ")
            if d is not None and re.fullmatch(r"(\d{4}-\d{2}-\d{2})?", d):
                t["deadline"] = d
                changed(t, j)
        elif k == "e":
            note = edit_note(scr, 1, t["note"])
            if note is not None:
                t["note"] = note
                changed(t, j)
        elif k == "s":
            text = ask(scr, 1, "+ Step: ")
            if text:
                t["steps"].append([False, text])
                opened = t["path"]
                changed(t, len(t["steps"]) - 1)
        elif k == " " and kind == "todo":
            t["done"] = not t["done"]
            pos = sel
            changed(t)
            sel = min(pos, len(rows) - 1)  # Auswahl bleibt an ihrer Stelle, das Todo rutscht weg
        elif k in ("\x7f", "\b", curses.KEY_BACKSPACE) and kind == "todo":
            if ask(scr, 1, f"„{t['title']}“ löschen? (j/n) ") in ("j", "J"):
                t["path"].unlink()
                if opened == t["path"]:
                    opened = None
                todos = load_all()
                rows = build()
                sel = min(sel, len(rows) - 1) if rows else 0
        elif k == " " and kind == "step":
            t["steps"][j][0] = not t["steps"][j][0]
            changed(t, j)
        elif k in ("\x7f", "\b", curses.KEY_BACKSPACE) and kind == "step":
            del t["steps"][j]
            changed(t, min(j, len(t["steps"]) - 1) if t["steps"] else None)


if __name__ == "__main__":
    curses.wrapper(main)
