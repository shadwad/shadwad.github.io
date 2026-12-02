#!/usr/bin/env python3
"""Build helpers. Standard library only; called from the justfile.

  build.py tokens THEME_JSON                                print src/Tokens.elm (unformatted) to stdout
  build.py html [--allow-placeholders] INDEX_HTML THEME_JSON STYLES_JSON STYLE_KEY
                                                            print HTML with tokens and styles filled
  build.py icon OUT_PNG                                     write 180x180 apple-touch-icon PNG
  build.py report DIR                                       print raw and gzip sizes of a built site

`THEME_JSON` is `dhall-to-json` output for theme/tokens.dhall. Dhall stays the
single source of truth: Elm gets the tokens as compile-time constants (so a
renamed or missing token is a compile error, not a silent fallback), and the
HTML gets the two ground colours it must paint before any script runs.
"""

import base64
import gzip
import hashlib
from html import escape as html_escape
import json
import math
import os
import re
import struct
import sys
import zlib


def elm_value(value, indent):
    """Render a JSON value as an Elm expression (records, numbers, strings)."""
    pad = "    " * indent
    if isinstance(value, bool):
        return "True" if value else "False"
    if isinstance(value, (int, float)):
        # Elm infers `number` for literals, so Int and Float tokens both work.
        text = repr(value)
        return f"({text})" if value < 0 else text
    if isinstance(value, str):
        return json.dumps(value)
    if isinstance(value, dict):
        if not value:
            return "{}"
        fields = [f"{key} = {elm_value(value[key], indent + 1)}" for key in sorted(value)]
        inner = f"\n{pad}    , ".join(fields)
        return f"\n{pad}    {{ {inner}\n{pad}    }}"
    raise SystemExit(f"tokens: unsupported JSON value {value!r}")


def tokens(theme_path):
    theme = json.load(open(theme_path))
    names = sorted(theme)
    for name in names:
        if not re.fullmatch(r"[a-z][A-Za-z0-9]*", name):
            raise SystemExit(f"tokens: {name!r} is not a valid Elm name")
    out = [
        f"module Tokens exposing ({', '.join(names)})",
        "",
        "{-| GENERATED from theme/tokens.dhall by `just tokens`. Do not edit.",
        "-}",
        "",
    ]
    for name in names:
        out += ["", f"{name} ="] + [f"    {line}" if line else "" for line in elm_value(theme[name], 0).strip("\n").splitlines()]
        out.append("")
    sys.stdout.write("\n".join(out))


def css_oklch(token):
    alpha = "" if token["a"] == 1 else f" / {token['a']}"
    return f"oklch({token['l']} {token['c']} {token['h']}{alpha})"


def content_security_policy(page):
    """A strict policy for a static page, as a <meta> tag (GitHub Pages cannot set headers).

    Scripts and styles may come from the site itself or be the exact inline blocks this page has: each
    is allowed by its SHA-256, so nothing injected into the page could run. Inline style *attributes*
    are allowed (Elm writes them); they cannot run code. Everything else is shut: no other origins, no
    plugins, no forms, no <base>.
    """

    def hashes(tag):
        found = re.finditer(r"<%s(?![^>]*\bsrc=)[^>]*>(.*?)</%s>" % (tag, tag), page, re.S)
        return ["'sha256-%s'" % base64.b64encode(hashlib.sha256(m.group(1).encode()).digest()).decode() for m in found]

    return "; ".join([
        "default-src 'none'",
        " ".join(["script-src 'self'"] + hashes("script")),
        " ".join(["style-src 'self'"] + hashes("style")),
        "style-src-attr 'unsafe-inline'",
        "img-src 'self' data:",
        "font-src 'self'",
        "base-uri 'none'",
        "form-action 'none'",
        "object-src 'none'",
    ])


def html(index_path, theme_path, styles_path, style_key, allow_placeholders=False):
    with open(theme_path) as f:
        theme = json.load(f)
    with open(styles_path) as f:
        styles = json.load(f)
    with open(index_path) as f:
        page = f.read()
    if style_key not in styles:
        raise SystemExit(f"html: missing style key {style_key!r}")
    # The name and the email address come from the environment (SITE_NAME, SITE_EMAIL; `just` also reads
    # them from a git-ignored .env file), so they are never in the source or the repository.
    fills = {"{{styles}}": styles[style_key]}
    if "{{name}}" in page or "{{name-js}}" in page or "{{name-bn-js}}" in page:
        name = os.environ.get("SITE_NAME", "").strip()
        if not name:
            if not allow_placeholders:
                raise SystemExit("html: SITE_NAME is not set (set it in .env or the environment)")
            name = "[NAME]"
        name_bn = os.environ.get("SITE_NAME_BN", "").strip() or name
        fills["{{name}}"] = html_escape(name)
        # for the script: a JSON string, with < escaped so a name can never close the tag
        fills["{{name-js}}"] = json.dumps(name).replace("<", "\\u003c")
        fills["{{name-bn-js}}"] = json.dumps(name_bn).replace("<", "\\u003c")
    if "{{email-cipher}}" in page:
        # The address (SITE_EMAIL) is never written into the page or the bundle in the clear: it is
        # XOR-ed with a fresh random key each build, passed as byte arrays to Elm, and decoded there
        # only once trusted human input has been observed.
        email = os.environ.get("SITE_EMAIL", "").strip()
        if not email:
            if not allow_placeholders:
                raise SystemExit("html: SITE_EMAIL is not set (set it in .env or the environment)")
            email = "[your.email@domain.com]"
        if not email.isascii():
            raise SystemExit("html: SITE_EMAIL must be ASCII")
        key = os.urandom(16)
        cipher = bytes(ch ^ key[i % len(key)] for i, ch in enumerate(email.encode()))
        fills["{{email-cipher}}"] = json.dumps(list(cipher))
        fills["{{email-key}}"] = json.dumps(list(key))
    for mode in ("dark", "light"):
        fills["{{ground-%s}}" % mode] = css_oklch(theme["modes"][mode]["ground"])
    for key, value in fills.items():
        page = page.replace(key, value)
    # last, once every inline block has its final text: the policy that hashes them
    page = page.replace("{{csp}}", content_security_policy(page))
    left = re.findall(r"\{\{[a-z-]+\}\}", page)
    if left:
        raise SystemExit(f"html: unfilled placeholders {sorted(set(left))}")
    sys.stdout.write(page)


def report(directory):
    total_raw = total_gz = 0
    rows = []
    for root, _, files in os.walk(directory):
        for name in sorted(files):
            path = os.path.join(root, name)
            with open(path, "rb") as f:
                data = f.read()
            gz = len(gzip.compress(data, 9))
            total_raw += len(data)
            total_gz += gz
            rows.append((os.path.relpath(path, directory), len(data), gz))
    for path, raw, gz in sorted(rows):
        print(f"  {path:<28} {raw:>9,} B  {gz:>8,} B gzip")
    print(f"  {'total':<28} {total_raw:>9,} B  {total_gz:>8,} B gzip")


def icon(out_path):
    """Render static/favicon.svg as an antialiased 180x180 PNG for apple-touch-icon."""
    size = 180
    scale = size / 32.0
    bg = (5, 9, 21)
    frame_rgb = (244, 241, 236)
    star_rgb = (33, 215, 217)
    segs = []
    for ax, ay, bx, by in (
        (16.0, 9.5, 16.0, 22.5),
        (9.5, 16.0, 22.5, 16.0),
        (11.4, 11.4, 20.6, 20.6),
        (20.6, 11.4, 11.4, 20.6),
    ):
        dx, dy = bx - ax, by - ay
        length = math.hypot(dx, dy)
        segs.append((ax, ay, dx / length, dy / length, length))

    def star_dist(vx, vy):
        best = 1e9
        for ax, ay, ux, uy, length in segs:
            rx, ry = vx - ax, vy - ay
            da = abs(rx * ux + ry * uy - 0.5 * length) - 0.5 * length
            dp = abs(-rx * uy + ry * ux) - 1.1
            d = math.hypot(max(da, 0.0), max(dp, 0.0)) + min(max(da, dp), 0.0)
            if d < best:
                best = d
        return best

    def cov(dist):
        return max(0.0, min(1.0, 0.5 - dist * scale))

    rows = []
    for py in range(size):
        row = bytearray([0])
        for px in range(size):
            r = g = b = 0.0
            for oy in (0.25, 0.75):
                vy = (py + oy) / scale
                for ox in (0.25, 0.75):
                    vx = (px + ox) / scale
                    cf = cov(abs(max(abs(vx - 16.0), abs(vy - 16.0)) - 11.0) - 1.2)
                    cs = cov(star_dist(vx, vy))
                    sr = bg[0] * (1.0 - cf) + frame_rgb[0] * cf
                    sg = bg[1] * (1.0 - cf) + frame_rgb[1] * cf
                    sb = bg[2] * (1.0 - cf) + frame_rgb[2] * cf
                    r += sr * (1.0 - cs) + star_rgb[0] * cs
                    g += sg * (1.0 - cs) + star_rgb[1] * cs
                    b += sb * (1.0 - cs) + star_rgb[2] * cs
            row.extend((round(r * 0.25), round(g * 0.25), round(b * 0.25)))
        rows.append(bytes(row))

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"".join([
        b"\x89PNG\r\n\x1a\n",
        chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)),
        chunk(b"IDAT", zlib.compress(b"".join(rows), 9)),
        chunk(b"IEND", b""),
    ])
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(png)


if __name__ == "__main__":
    args = sys.argv[1:]
    allow_placeholders = False
    if "--allow-placeholders" in args:
        allow_placeholders = True
        args = [a for a in args if a != "--allow-placeholders"]
    commands = {
        "tokens": (tokens, 1),
        "html": (lambda i, t, s, k: html(i, t, s, k, allow_placeholders=allow_placeholders), 4),
        "icon": (icon, 1),
        "report": (report, 1),
    }
    if not args or args[0] not in commands or len(args) - 1 != commands[args[0]][1]:
        raise SystemExit(__doc__)
    command, _ = commands[args[0]]
    command(*args[1:])
