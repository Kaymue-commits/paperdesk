#!/usr/bin/env python3
"""Builds the PaperDesk demo video headlessly: real headless-Chrome screenshots of the live gnoweb pages,
real terminal output captured from the testnet, captions, stitched with ffmpeg. No audio.

  python3 scripts/make-video.py <workdir> <raw-terminal-log> [test-output.txt]
Needs: google-chrome, ffmpeg, Pillow. The pages are public; nothing is logged in to.
"""
import os, shutil, subprocess, sys, textwrap
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080
FPS = 10
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
PKG = open(os.path.join(ROOT, "docs", "DEPLOYED_PATH.txt")).read().strip()
NS = PKG[len("gno.land/r/"):]
BASE = "https://onyx.testnets.gno.land/r/" + NS
work = os.path.abspath(sys.argv[1]); rawlog = sys.argv[2]
testlog = sys.argv[3] if len(sys.argv) > 3 else None
os.makedirs(work, exist_ok=True)
SANS = "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf"
SANSB = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
F = lambda p, s: ImageFont.truetype(p, s)
BG, FG, ACC, DIM = (13, 17, 23), (230, 237, 243), (63, 185, 80), (139, 148, 158)
segments = []


def shot(name, path, w=1500, h=1500, wait=9000):
    out = os.path.join(work, name + ".png")
    url = BASE + path
    subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=2",
                    f"--window-size={w},{h}", f"--virtual-time-budget={wait}", f"--screenshot={out}", url],
                   check=True, capture_output=True, timeout=120)
    return out


def caption_bar(im, text, sub=None):
    d = ImageDraw.Draw(im)
    d.rectangle([0, H - 120, W, H], fill=(22, 27, 34))
    d.rectangle([0, H - 120, 14, H], fill=ACC)
    d.text((48, H - 104), text, font=F(SANSB, 40), fill=FG)
    if sub:
        d.text((48, H - 52), sub, font=F(SANS, 28), fill=DIM)


def still(name, im, secs):
    p = os.path.join(work, name + ".png"); im.save(p)
    seg = os.path.join(work, name + ".mp4")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-loop", "1", "-framerate", str(FPS), "-i", p, "-t", str(secs),
                    "-vf", "fade=t=in:st=0:d=0.3,fade=t=out:st=%s:d=0.3" % (secs - 0.3), "-c:v", "libx264", "-pix_fmt", "yuv420p", seg], check=True)
    segments.append(seg)


def page_scene(name, png, caption, sub, secs, crop=None):
    shot_im = Image.open(png).convert("RGB")
    if crop:
        shot_im = shot_im.crop(crop)
    box_h = H - 120 - 30
    r = min((W - 60) / shot_im.width, box_h / shot_im.height)
    shot_im = shot_im.resize((int(shot_im.width * r), int(shot_im.height * r)), Image.LANCZOS)
    im = Image.new("RGB", (W, H), BG)
    im.paste(shot_im, ((W - shot_im.width) // 2, 15))
    caption_bar(im, caption, sub)
    still(name, im, secs)


def text_scene(name, title, lines, secs, sub=None, size=44):
    im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
    d.text((120, 150), title, font=F(SANSB, 84), fill=FG)
    d.rectangle([120, 262, 420, 270], fill=ACC)
    y = 330
    for ln in lines:
        for part in textwrap.wrap(ln, 70) or [""]:
            d.text((120, y), part, font=F(SANS, size), fill=FG if not ln.startswith("  ") else DIM)
            y += size + 14
        y += 14
    if sub:
        d.text((120, H - 110), sub, font=F(SANS, 30), fill=DIM)
    still(name, im, secs)


def terminal_scene(name, steps, caption, sub, hold=3.0, cps=45):
    """steps: list of ('cmd'|'out', text). Commands are typed, outputs appear at once."""
    fsz = 21; lh = 28; cols = 128
    lines_final = []
    for kind, text in steps:
        for part in (textwrap.wrap(text, cols - 2, break_long_words=True, break_on_hyphens=False) or [""]) if kind == "cmd" else [text[:cols]]:
            lines_final.append((kind, part))
    rows = (H - 120 - 100) // lh
    frames = []
    shown = []  # list of (kind, text)

    def render(extra=None):
        im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
        d.rounded_rectangle([40, 24, W - 40, H - 140], radius=14, fill=(1, 4, 9), outline=(48, 54, 61))
        d.rectangle([41, 25, W - 41, 62], fill=(22, 27, 34))
        for i, c in enumerate([(255, 95, 86), (255, 189, 46), (39, 201, 63)]):
            d.ellipse([60 + i * 30, 36, 76 + i * 30, 52], fill=c)
        d.text((190, 32), "bash — real output from the Onyx testnet", font=F(MONO, 18), fill=DIM)
        vis = (shown + ([extra] if extra else []))[-rows:]
        y = 80
        for kind, t in vis:
            if kind == "cmd":
                d.text((70, y), "$ ", font=F(MONO, fsz), fill=ACC); d.text((106, y), t, font=F(MONO, fsz), fill=FG)
            else:
                col = ACC if t.startswith("OK!") else FG
                d.text((70, y), t, font=F(MONO, fsz), fill=col)
            y += lh
        caption_bar(im, caption, sub)
        return im
    n = 0
    fdir = os.path.join(work, name + "_frames"); shutil.rmtree(fdir, ignore_errors=True); os.makedirs(fdir)
    def emit(im, count=1):
        nonlocal n
        for _ in range(count):
            im.save(os.path.join(fdir, "f%05d.png" % n)); n += 1
    per = max(1, int(cps / FPS))
    for kind, text in lines_final:
        if kind == "cmd":
            for i in range(per, len(text) + per, per):
                emit(render(("cmd", text[:i])))
            shown.append(("cmd", text)); emit(render(), 3)
        else:
            shown.append((kind, text))
            if len(shown) % 4 == 0:
                emit(render())
    emit(render(), int(hold * FPS))
    seg = os.path.join(work, name + ".mp4")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(FPS), "-i", os.path.join(fdir, "f%05d.png"),
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", seg], check=True)
    segments.append(seg)


def arch_scene():
    im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
    d.text((100, 60), "How it works", font=F(SANSB, 64), fill=FG)
    def box(x, y, w, h, title, lines, col):
        d.rounded_rectangle([x, y, x + w, y + h], radius=16, outline=col, width=4, fill=(22, 27, 34))
        d.text((x + 24, y + 18), title, font=F(SANSB, 34), fill=col)
        for i, l in enumerate(lines):
            d.text((x + 24, y + 70 + i * 38), l, font=F(SANS, 28), fill=FG)
    def arrow(x1, y1, x2, y2, label=""):
        d.line([x1, y1, x2, y2], fill=DIM, width=5)
        d.polygon([(x2, y2), (x2 - 18, y2 - 11), (x2 - 18, y2 + 11)] if x2 > x1 else [(x2, y2), (x2 + 18, y2 - 11), (x2 + 18, y2 + 11)], fill=DIM)
        if label:
            d.text(((x1 + x2) // 2 - 130, y1 - 46), label, font=F(SANS, 26), fill=DIM)
    box(80, 230, 430, 190, "CoinGecko", ["public prices,", "no API key"], DIM)
    box(80, 560, 430, 220, "Players", ["gnoweb $help forms,", "Adena wallet, gnokey"], ACC)
    box(700, 200, 1140, 700, "Realm  paperdesk/v2  (Gno, onyx-1)", [
        "Join · Open · Close   (crossing functions, cur realm)",
        "PostPrice / PostPrices   (feeder or admin only)",
        "state: avl trees  series · players · activity feed",
        "integer fixed-point maths (micro-USD), no floats",
        "guards: staleness 12 h, jump limit 50 %, loss ≤ collateral",
        "bounded: 120 prices · 50 trades · 10 positions · 20 events",
        "sanitised markdown: notes cannot inject links or headings",
        "Render(path)  →  home · u/handle · s/SYMBOL · rules",
        "events: Joined · Opened · Closed · PricePosted"], (88, 166, 255))
    arrow(510, 325, 700, 325, "PostPrices"); arrow(510, 670, 700, 670, "Join/Open/Close")
    caption_bar(im, "The chain is the whole app", "No server, no database, no JavaScript front end: Render() returns the page.")
    still("arch", im, 9)


def cmdline(row):
    t, chain, key, call, height, h, cost, st = (row + [""] * 8)[:8]
    return t, key, call, height, h, st


# ---- scenes -----------------------------------------------------------
im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
d.text((120, 330), "PaperDesk", font=F(SANSB, 170), fill=FG)
d.rectangle([124, 535, 700, 545], fill=ACC)
d.text((124, 590), "An on-chain paper-trading league", font=F(SANS, 64), fill=FG)
d.text((124, 690), "Gno.land realm · Onyx testnet · Gnome Tavern hackathon", font=F(SANS, 40), fill=DIM)
d.text((124, 940), "Paper money only. No real funds. Live on testnet.", font=F(SANS, 32), fill=DIM)
still("title", im, 5)

text_scene("idea", "Why PaperDesk", [
    "Trading journals are easy to fake and easy to hide.",
    "PaperDesk puts the journal on a chain: every position, entry, exit and the reason written at entry time is public and verifiable.",
    "$100,000 of paper money. Long or short BTC, ETH, SOL at public prices. A public note on every trade.",
    "And it shows what is special about Gno: the realm's Render() function is the entire front end."], 12)

home = shot("home", "", h=1500)
page_scene("home1", home, "Live on Onyx testnet: the realm renders its own front end",
           "Prices with change and trend, leaderboard by equity, activity feed", 9, crop=(0, 0, 3000, 1400))
page_scene("home2", home, "Leaderboard and activity feed, straight from chain state",
           "Equity = cash + collateral + unrealised P&L at the latest price", 9, crop=(0, 1380, 3000, 2800))

helpp = shot("help_open", "$help&func=Open", h=1100)
page_scene("help", helpp, "Play from the browser: every function gets a form",
           "Connect a Gno wallet such as Adena, fill in symbol, side, size and your reason", 8, crop=(0, 0, 3000, 2200))

raw = open(rawlog).read().splitlines()
steps = []
for ln in raw:
    if ln.startswith("$ "):
        steps.append(("cmd", ln[2:]))
    elif ln.strip() and not ln.startswith(("GAS WANTED", "INFO", "EVENTS", "Enter password")):
        steps.append(("out", ln))
terminal_scene("term_tx", steps[:40], "Real transactions, real hashes", "gnokey maketx call: Open and Close on onyx-1, testnet GNOT only", hold=4)

pl = shot("player", ":u/demo_trend", h=900)
page_scene("player", pl, "Per-player page: rank, equity, positions, trade journal",
           "Open positions are marked to market; every trade keeps the note written at entry", 10, crop=(0, 0, 3000, 1750))

sy = shot("symbol", ":s/BTC", h=850)
page_scene("symbol", sy, "Price page: text chart and the last 30 points with feeder address",
           "Prices come from a whitelisted feeder, with source and age shown on every page", 7, crop=(0, 0, 3000, 1700))

arch_scene()

if testlog and os.path.exists(testlog):
    tl = [("cmd", "cd realm && gno test -v .")]
    for ln in open(testlog).read().splitlines():
        if ln.startswith(("=== RUN", "--- GAS")):
            continue
        tl.append(("out", ln))
    terminal_scene("term_test", tl[:60], "23 tests: maths, access control, limits, staleness, rendering",
                   "Including a property test for P&L and a markdown-injection test", hold=7, cps=60)

ev = [cmdline(r.rstrip("\n").split("\t")) for r in open(os.path.join(ROOT, "docs", "tx-log.tsv")) if r.strip()]
lines = ["%d transactions on onyx-1 so far, every one verifiable on the public RPC." % len(ev),
         "Full list with one-click verification links: docs/TESTNET.md in the repo.",
         "", "Realm: gno.land/r/" + NS.split("/")[0][:10] + "…/" + NS.split("/", 1)[1],
         "Players: demo_trend, demo_fade and demo_hodl are demo accounts run by the author."]
text_scene("evidence", "Evidence", lines, 9)

im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
d.text((120, 260), "Try it", font=F(SANSB, 120), fill=FG); d.rectangle([124, 410, 500, 418], fill=ACC)
for i, (a, b) in enumerate([("Live", BASE.replace("https://", "")), ("Code", "github.com/Kaymue-commits/paperdesk"),
                            ("Faucet", "faucet.gno.land"), ("Wallet", "adena.app")]):
    d.text((124, 480 + i * 90), a, font=F(SANSB, 44), fill=ACC); d.text((380, 480 + i * 90), b, font=F(MONO, 34), fill=FG)
d.text((124, 900), "PaperDesk is a game: no real money, no investment advice.", font=F(SANS, 34), fill=DIM)
still("outro", im, 7)

listf = os.path.join(work, "list.txt")
open(listf, "w").write("".join("file '%s'\n" % s for s in segments))
out = os.path.join(work, "paperdesk-demo.mp4")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", listf, "-c", "copy", out], check=True)
print(out)
