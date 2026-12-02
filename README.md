# shadwad.github.io

Source for [shadwad.github.io](https://shadwad.github.io) — a bilingual (English / Bangla) static personal card built with Elm 0.19.1, Dhall design tokens, build-time CSS generation, and a strict SHA-256 Content Security Policy. Zero third-party requests, trackers, or client-side fingerprinting.

## Prerequisites

`dhall`, `dhall-to-json`, `just`, `python3`, `node`.

`just setup` fetches and SHA-256-verifies `elm`, `elm-format`, `elm-json`, and `esbuild` into `.tools/`.

## Local usage

```sh
cp .env.example .env   # set SITE_NAME, SITE_EMAIL, and optional SITE_NAME_BN (git-ignored)
just setup             # install pinned tools and run checks
just serve             # build dist/ and serve at http://localhost:8000
```

Other recipes:

- `just check` — verify `src/Tokens.elm` sync, `elm-format`, Elm/CSS compilation, HTML templates, and icon generation
- `just tokens` — regenerate `src/Tokens.elm` after editing `theme/tokens.dhall`
- `just build` — produce the optimized site in `dist/`

Append `?seed=N` to the URL to pin a specific generative backdrop.

## Layout

- `theme/tokens.dhall` — OKLCH colors, spacing, and chrome tokens
- `src/` — Elm app (`Main.elm`, `Config.elm`, `Theme.elm`, `Graphics/`), generated `Tokens.elm`, and build-time CSS (`Styles.elm`, `CssBuild.elm`)
- `static/` — HTML templates, fonts, portraits (`avatar.webp`, `avatar-hc.webp`), `favicon.svg`, `.nojekyll`, `robots.txt`
- `tools/` — HTML/CSP/icon builder (`build.py`), CSS worker runner (`css.cjs`), local server (`serve.py`)

## Deployment (GitHub Pages)

1. **Settings → Pages → Source:** select **GitHub Actions**.
2. **Settings → Secrets and variables → Actions → Repository secrets:** add `SITE_NAME`, `SITE_EMAIL`, and optional `SITE_NAME_BN` (repository secrets, not environment secrets).
3. Push to `main` (or trigger `.github/workflows/deploy.yml` manually). None of these values are committed to git.
