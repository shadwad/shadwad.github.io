set shell := ["bash", "-euo", "pipefail", "-c"]

# SITE_NAME and SITE_EMAIL come from the terminal or a git-ignored .env file (see .env.example)
set dotenv-load

tools := justfile_directory() / ".tools/bin"

export PATH := tools + ":" + env("PATH")

elm_version := "0.19.1"
elm_format_version := "0.8.7"
elm_json_version := "0.2.13"
esbuild_version := "0.28.2"

# SHA-256 of each unpacked binary. setup refuses a download that does not match.
elm_sha256 := "f8f12a61a61f64ac71a85d57284cc4d14fb81f1cbebb8b150839d9731034092e"
elm_format_sha256 := "9acdd1006b9e4720f48cdbbb12f16262625c2a56145d56239f9c7b9a50ed0db4"
elm_json_sha256 := "a6771c1a99359750b49b15d5113f8ab80ae7e0463300aad784edf95121837abd"

# The npm registry's integrity hash for the esbuild package tarball.
esbuild_integrity := "sha512-4xTZr1FUmSoQW4XIWmit3tzQrUTZM+N3P0XV8xROKYF50XfI7xeO90+1bZvNwxIufQ9hDQVRJH5YhgPVF8A/HQ=="

default:
    @just --list

# Fetch the pinned tools (no npm, no packages), verify their checksums, and check the project.
setup:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p "{{ tools }}"
    sha256_ok() { [ -f "$1" ] && echo "$2  $1" | sha256sum --check --quiet - 2>/dev/null; }
    require() { sha256_ok "$1" "$2" || { echo "checksum mismatch for $1; removed it" >&2; rm -f "$1"; exit 1; }; }
    if ! sha256_ok "{{ tools }}/elm" "{{ elm_sha256 }}"; then
      curl -fsSL "https://github.com/elm/compiler/releases/download/{{ elm_version }}/binary-for-linux-64-bit.gz" | gunzip > "{{ tools }}/elm"
      chmod +x "{{ tools }}/elm"
      require "{{ tools }}/elm" "{{ elm_sha256 }}"
    fi
    if ! sha256_ok "{{ tools }}/elm-format" "{{ elm_format_sha256 }}"; then
      curl -fsSL "https://github.com/avh4/elm-format/releases/download/{{ elm_format_version }}/elm-format-{{ elm_format_version }}-linux-x64.tgz" | tar xz -C "{{ tools }}"
      require "{{ tools }}/elm-format" "{{ elm_format_sha256 }}"
    fi
    if ! sha256_ok "{{ tools }}/elm-json" "{{ elm_json_sha256 }}"; then
      curl -fsSL "https://github.com/zwilias/elm-json/releases/download/v{{ elm_json_version }}/elm-json-v{{ elm_json_version }}-x86_64-unknown-linux-musl.tar.gz" | tar xz -C "{{ tools }}"
      require "{{ tools }}/elm-json" "{{ elm_json_sha256 }}"
    fi
    if [ "$(esbuild --version 2>/dev/null || true)" != "{{ esbuild_version }}" ]; then
      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT
      curl -fsSLo "$tmp/esbuild.tgz" "https://registry.npmjs.org/@esbuild/linux-x64/-/linux-x64-{{ esbuild_version }}.tgz"
      got="$(python3 -c 'import base64, hashlib, sys; print("sha512-" + base64.b64encode(hashlib.sha512(open(sys.argv[1], "rb").read()).digest()).decode())' "$tmp/esbuild.tgz")"
      [ "$got" = "{{ esbuild_integrity }}" ] || { echo "esbuild tarball integrity mismatch" >&2; exit 1; }
      tar xzf "$tmp/esbuild.tgz" -C "$tmp" package/bin/esbuild
      install -m 755 "$tmp/package/bin/esbuild" "{{ tools }}/esbuild"
    fi
    for t in dhall dhall-to-json python3 node elm elm-format elm-json esbuild; do
      command -v "$t" >/dev/null || { echo "missing: $t" >&2; exit 1; }
    done
    echo "elm $(elm --version), elm-json $(elm-json --version), esbuild $(esbuild --version)"
    just check

# Validate theme/tokens.dhall and compile it to build/theme.json.
theme-json:
    mkdir -p build
    dhall type --file theme/tokens.dhall > /dev/null
    dhall-to-json --file theme/tokens.dhall --output build/theme.json

# Regenerate src/Tokens.elm from theme/tokens.dhall.
tokens: theme-json
    python3 tools/build.py tokens build/theme.json | elm-format --stdin --elm-version=0.19 > build/Tokens.elm
    mv build/Tokens.elm src/Tokens.elm

# Compile the pure-Elm stylesheets into build/styles.json without modifying src/.
styles: theme-json
    elm make src/CssBuild.elm --output=build/css.js
    node tools/css.cjs build/css.js > build/styles.json

# Type-check the tokens, confirm src/Tokens.elm is current, check formatting, compile.
check: theme-json
    #!/usr/bin/env bash
    set -euo pipefail
    python3 tools/build.py tokens build/theme.json | elm-format --stdin --elm-version=0.19 | diff -u src/Tokens.elm - \
      || { echo "src/Tokens.elm is out of date with theme/tokens.dhall: run 'just tokens'" >&2; exit 1; }
    elm-format --validate src/
    elm make src/Main.elm --output=/dev/null
    elm make src/CssBuild.elm --output=build/css.js
    node tools/css.cjs build/css.js > build/styles.json
    python3 tools/build.py html --allow-placeholders static/index.html build/theme.json build/styles.json index > /dev/null
    python3 tools/build.py html --allow-placeholders static/404.html build/theme.json build/styles.json notFound > /dev/null
    python3 tools/build.py icon build/apple-touch-icon.png

# Build the site into dist/: optimised, minified Elm plus the static files.
build: styles
    #!/usr/bin/env bash
    set -euo pipefail
    command -v esbuild >/dev/null || { echo "missing esbuild: run 'just setup'" >&2; exit 1; }
    rm -rf dist
    mkdir -p dist build
    elm make src/Main.elm --optimize --output=build/elm.js
    # Elm's curried-call helpers (F2..F9, A2..A9) are pure, so unused calls can go.
    esbuild build/elm.js --minify --target=es2020 --log-level=warning --outfile=dist/elm.js \
      $(for n in 2 3 4 5 6 7 8 9; do printf -- '--pure:F%s --pure:A%s ' "$n" "$n"; done)
    cp -r static/. dist/
    python3 tools/build.py html static/index.html build/theme.json build/styles.json index > dist/index.html
    python3 tools/build.py html static/404.html build/theme.json build/styles.json notFound > dist/404.html
    python3 tools/build.py icon dist/apple-touch-icon.png
    python3 tools/build.py report dist

serve: build
    python3 tools/serve.py dist 8000
