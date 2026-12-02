module Styles exposing (indexCss, notFoundCss)

{-| Build-time CSS generator for index.html and 404.html. Compiled via
`CssBuild` during `just check` and `just build`, then hashed into the page's
strict Content Security Policy.
-}

import Tokens


type Block
    = Rule String (List ( String, String ))
    | AtRule String (List Block)
    | FontFace (List ( String, String ))
    | Keyframes String (List ( String, List ( String, String ) ))


type alias Oklch =
    { a : Float
    , c : Float
    , h : Float
    , l : Float
    }


rule : String -> List ( String, String ) -> Block
rule =
    Rule


media : String -> List Block -> Block
media cond =
    AtRule ("@media " ++ cond)


fontFace : List ( String, String ) -> Block
fontFace =
    FontFace


keyframes : String -> List ( String, List ( String, String ) ) -> Block
keyframes =
    Keyframes


woff2 : String -> String -> String -> Block
woff2 family path weight =
    fontFace
        [ ( "font-family", "'" ++ family ++ "'" )
        , ( "src", "url(" ++ path ++ ") format('woff2')" )
        , ( "font-weight", weight )
        , ( "font-style", "normal" )
        , ( "font-display", "swap" )
        ]


bengaliRange : String
bengaliRange =
    "U+0964-0965, U+0980-09FF, U+200C-200D, U+25CC"


woff2Range : String -> String -> String -> String -> Block
woff2Range family path weight range =
    fontFace
        [ ( "font-family", "'" ++ family ++ "'" )
        , ( "src", "url(" ++ path ++ ") format('woff2')" )
        , ( "font-weight", weight )
        , ( "font-style", "normal" )
        , ( "font-display", "swap" )
        , ( "unicode-range", range )
        ]


oklch : Oklch -> String
oklch t =
    let
        alpha =
            if t.a == 1 then
                ""

            else
                " / " ++ String.fromFloat t.a
    in
    "oklch("
        ++ String.fromFloat t.l
        ++ " "
        ++ String.fromFloat t.c
        ++ " "
        ++ String.fromFloat t.h
        ++ alpha
        ++ ")"


renderDecls : List ( String, String ) -> String
renderDecls decls =
    decls
        |> List.map (\( prop, val ) -> prop ++ ":" ++ val)
        |> String.join ";"


renderBlock : Block -> String
renderBlock block =
    case block of
        Rule selector decls ->
            selector ++ "{" ++ renderDecls decls ++ "}"

        AtRule header blocks ->
            header ++ "{" ++ renderSheet blocks ++ "}"

        FontFace decls ->
            "@font-face{" ++ renderDecls decls ++ "}"

        Keyframes name frames ->
            let
                renderFrame ( stop, decls ) =
                    stop ++ "{" ++ renderDecls decls ++ "}"
            in
            "@keyframes " ++ name ++ "{" ++ String.concat (List.map renderFrame frames) ++ "}"


renderSheet : List Block -> String
renderSheet blocks =
    String.concat (List.map renderBlock blocks)


px : Int -> String
px n =
    String.fromInt n ++ "px"


groundDark : String
groundDark =
    oklch Tokens.modes.dark.ground


groundLight : String
groundLight =
    oklch Tokens.modes.light.ground


inkDark : String
inkDark =
    oklch Tokens.modes.dark.ink


inkLight : String
inkLight =
    oklch Tokens.modes.light.ink


cardDark : String
cardDark =
    oklch Tokens.modes.dark.card


cardLight : String
cardLight =
    oklch Tokens.modes.light.card


acidDark : String
acidDark =
    oklch Tokens.modes.dark.acid


acidLight : String
acidLight =
    oklch Tokens.modes.light.acid


indexCss : String
indexCss =
    List.concat
        [ fontBlocks
        , baseAndStateBlocks
        , layerBlocks
        , pageAndCardBlocks
        , cardControlBlocks
        , cornerControlBlocks
        , responsiveBlocks
        , banglaBlocks
        , contrastOverrideBlocks
        , copyAnimationBlocks
        , reducedMotionBlocks
        , printBlocks
        ]
        |> renderSheet


notFoundCss : String
notFoundCss =
    renderSheet
        [ woff2 "Space Grotesk" "/fonts/grotesk-600.woff2" "600"
        , woff2 "Fraunces" "/fonts/fraunces-var.woff2" "100 900"
        , rule "html" [ ( "background", groundDark ), ( "color", inkDark ) ]
        , media "(prefers-color-scheme: light)" [ rule "html" [ ( "background", groundLight ), ( "color", inkLight ) ] ]
        , media "(prefers-contrast: more)" [ rule "html" [ ( "background", "#000" ), ( "color", "#fff" ) ] ]
        , media "(prefers-contrast: more) and (prefers-color-scheme: light)" [ rule "html" [ ( "background", "#fff" ), ( "color", "#000" ) ] ]
        , rule "body"
            [ ( "margin", "0" )
            , ( "min-height", "100vh" )
            , ( "min-height", "100svh" )
            , ( "display", "grid" )
            , ( "place-content", "center" )
            , ( "text-align", "center" )
            , ( "padding", "24px" )
            , ( "box-sizing", "border-box" )
            , ( "font", "400 20px/1.5 'Fraunces', Georgia, serif" )
            ]
        , rule "h1"
            [ ( "font", "600 40px/1.15 'Space Grotesk', 'Helvetica Neue', Arial, sans-serif" )
            , ( "letter-spacing", "-0.5px" )
            , ( "margin", "0 0 12px" )
            ]
        , rule "a" [ ( "color", "inherit" ) ]
        ]


fontBlocks : List Block
fontBlocks =
    [ woff2 "Space Grotesk" "fonts/grotesk-300.woff2" "300"
    , woff2 "Space Grotesk" "fonts/grotesk-600.woff2" "600"
    , woff2 "Space Grotesk" "fonts/grotesk-700.woff2" "700"
    , woff2 "Fraunces" "fonts/fraunces-var.woff2" "100 900"
    , woff2 "Space Mono" "fonts/space-mono-400.woff2" "400"
    , woff2Range "Noto Sans Bengali" "fonts/noto-sans-bengali-300.woff2" "300" bengaliRange
    , woff2Range "Noto Sans Bengali" "fonts/noto-sans-bengali-600.woff2" "600" bengaliRange
    , woff2Range "Noto Sans Bengali" "fonts/noto-sans-bengali-700.woff2" "700" bengaliRange
    , woff2Range "Noto Serif Bengali" "fonts/noto-serif-bengali-400.woff2" "400" bengaliRange
    ]


baseAndStateBlocks : List Block
baseAndStateBlocks =
    [ rule "html"
        [ ( "background", groundDark )
        , ( "--o-light", "0" )
        , ( "--o-hcd", "0" )
        , ( "--o-hcl", "0" )
        , ( "--o-vign-d", "1" )
        , ( "--o-vign-l", "0" )
        , ( "--o-normal", "1" )
        , ( "--o-hc", "0" )
        ]
    , rule "html.light"
        [ ( "background", groundLight )
        , ( "--o-light", "1" )
        , ( "--o-hcd", "0" )
        , ( "--o-hcl", "0" )
        , ( "--o-vign-d", "0" )
        , ( "--o-vign-l", "1" )
        , ( "--o-normal", "1" )
        , ( "--o-hc", "0" )
        ]
    , rule "html.hc"
        [ ( "background", "#000" )
        , ( "--o-light", "0" )
        , ( "--o-hcd", "1" )
        , ( "--o-hcl", "0" )
        , ( "--o-vign-d", "0" )
        , ( "--o-vign-l", "0" )
        , ( "--o-normal", "0" )
        , ( "--o-hc", "1" )
        ]
    , rule "html.hc.light"
        [ ( "background", "#fff" )
        , ( "--o-light", "1" )
        , ( "--o-hcd", "0" )
        , ( "--o-hcl", "1" )
        , ( "--o-vign-d", "0" )
        , ( "--o-vign-l", "0" )
        , ( "--o-normal", "0" )
        , ( "--o-hc", "1" )
        ]
    , rule "body" [ ( "margin", "0" ) ]
    , rule ".site"
        [ ( "--canvas", oklch Tokens.art.canvasBase )
        , ( "--card-ink", oklch Tokens.art.cardInk )
        , ( "--acid", acidDark )
        , ( "--sec", oklch Tokens.art.harmonicSecondary )
        , ( "--ter", oklch Tokens.art.harmonicTertiary )
        , ( "--on-acid", oklch Tokens.art.onAcid )
        , ( "--space-xs", px Tokens.space.xs )
        , ( "--space-s", px Tokens.space.s )
        , ( "--space-m", px Tokens.space.m )
        , ( "--space-l", px Tokens.space.l )
        , ( "--space-xl", px Tokens.space.xl )
        , ( "--space-xxl", px Tokens.space.xxl )
        , ( "--border", px Tokens.chrome.border )
        , ( "--hairline", px Tokens.chrome.hairline )
        ]
    , rule ".noscript"
        [ ( "position", "fixed" )
        , ( "inset", "0" )
        , ( "margin", "0" )
        , ( "display", "grid" )
        , ( "place-content", "center" )
        , ( "padding", "24px" )
        , ( "text-align", "center" )
        , ( "font", "18px/1.5 Georgia, serif" )
        , ( "color", inkDark )
        , ( "background", groundDark )
        ]
    , media "(prefers-color-scheme: light)"
        [ rule ".noscript" [ ( "color", inkLight ), ( "background", groundLight ) ] ]
    , media "(prefers-contrast: more)"
        [ rule ".noscript" [ ( "color", "#fff" ), ( "background", "#000" ) ] ]
    , media "(prefers-contrast: more) and (prefers-color-scheme: light)"
        [ rule ".noscript" [ ( "color", "#000" ), ( "background", "#fff" ) ] ]
    ]


layerBlocks : List Block
layerBlocks =
    [ rule ".g, .v"
        [ ( "position", "fixed" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        , ( "pointer-events", "none" )
        , ( "will-change", "opacity" )
        , ( "transition", "opacity 1s ease-in-out" )
        ]
    , rule ".g" [ ( "z-index", "-3" ) ]
    , rule ".g-dark" [ ( "background", groundDark ) ]
    , rule ".g-light" [ ( "background", groundLight ), ( "opacity", "var(--o-light)" ) ]
    , rule ".g-hcd" [ ( "background", "#000" ), ( "opacity", "var(--o-hcd)" ) ]
    , rule ".g-hcl" [ ( "background", "#fff" ), ( "opacity", "var(--o-hcl)" ) ]
    , rule ".v" [ ( "z-index", "-1" ) ]
    , rule ".v-dark"
        [ ( "background", "radial-gradient(72% 72% at 50% 50%, transparent 45%, color-mix(in srgb, " ++ groundDark ++ " 95%, transparent) 100%)" )
        , ( "opacity", "var(--o-vign-d)" )
        ]
    , rule ".v-light"
        [ ( "background", "radial-gradient(72% 72% at 50% 50%, transparent 45%, color-mix(in srgb, " ++ groundLight ++ " 95%, transparent) 100%)" )
        , ( "opacity", "var(--o-vign-l)" )
        ]
    , rule ".art"
        [ ( "position", "fixed" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        , ( "z-index", "-2" )
        , ( "pointer-events", "none" )
        , ( "opacity", "var(--o-normal)" )
        , ( "visibility", "visible" )
        , ( "transition", "opacity 1s ease-in-out, visibility 0s linear 0s" )
        ]
    , rule ".hc .art, .hc .card-matte, .hc .card-swirl"
        [ ( "visibility", "hidden" )
        , ( "transition", "opacity 1s ease-in-out, visibility 0s linear 1s" )
        ]
    , rule ".art > div"
        [ ( "position", "absolute" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        ]
    ]


pageAndCardBlocks : List Block
pageAndCardBlocks =
    [ rule ".page"
        [ ( "--fs-head", "clamp(2.125rem, 4.2vw, 3rem)" )
        , ( "--fs-text", "1.25rem" )
        , ( "--fs-small", "1rem" )
        , ( "position", "relative" )
        , ( "display", "flex" )
        , ( "flex-direction", "column" )
        , ( "box-sizing", "border-box" )
        , ( "min-height", "100vh" )
        , ( "min-height", "100svh" )
        , ( "padding", "max(var(--space-xxl), env(safe-area-inset-top)) max(var(--space-xl), env(safe-area-inset-right)) max(var(--space-xxl), env(safe-area-inset-bottom)) max(var(--space-xl), env(safe-area-inset-left))" )
        , ( "font-family", "'Noto Serif Bengali', 'Fraunces', 'Georgia', serif" )
        , ( "font-size", "var(--fs-text)" )
        , ( "line-height", "1" )
        , ( "color", "var(--card-ink)" )
        , ( "transition", "color 1s ease-in-out" )
        ]
    , rule ".card"
        [ ( "position", "relative" )
        , ( "width", "100%" )
        , ( "max-width", "920px" )
        , ( "margin", "auto" )
        ]
    , rule ".cf"
        [ ( "position", "absolute" )
        , ( "inset", "0" )
        , ( "transition", "opacity 1s ease-in-out" )
        , ( "will-change", "opacity" )
        ]
    , rule ".cf-dark" [ ( "background", cardDark ) ]
    , rule ".cf-light" [ ( "background", cardLight ), ( "opacity", "var(--o-light)" ) ]
    , rule ".cf-hc" [ ( "background", "#000" ), ( "opacity", "var(--o-hcd)" ) ]
    , rule ".cf-hcl" [ ( "background", "#fff" ), ( "opacity", "var(--o-hcl)" ) ]
    , rule ".card-plate"
        [ ( "position", "relative" )
        , ( "border", "var(--border) solid transparent" )
        , ( "padding", "var(--space-xl)" )
        ]
    , rule ".card-matte, .card-swirl"
        [ ( "position", "absolute" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        , ( "pointer-events", "none" )
        , ( "opacity", "var(--o-normal)" )
        , ( "visibility", "visible" )
        , ( "transition", "opacity 1s ease-in-out, visibility 0s linear 0s" )
        ]
    , rule ".card-swirl" [ ( "overflow", "hidden" ) ]
    , rule ".card-frame"
        [ ( "position", "absolute" )
        , ( "inset", "0" )
        , ( "pointer-events", "none" )
        , ( "transition", "opacity 1s ease-in-out" )
        , ( "border", "var(--border) solid transparent" )
        , ( "border-image", "linear-gradient(135deg, var(--sec), var(--ter)) 1" )
        , ( "box-shadow", "10px 10px 0 0 var(--ter)" )
        ]
    , rule ".card-frame:not(.frame-hcd):not(.frame-hcl)" [ ( "opacity", "var(--o-normal)" ) ]
    , rule ".frame-hcd, .frame-hcl"
        [ ( "border", "2px solid #fff" )
        , ( "border-image", "none" )
        , ( "box-shadow", "10px 10px 0 0 #fff" )
        ]
    , rule ".frame-hcd" [ ( "opacity", "var(--o-hcd)" ) ]
    , rule ".frame-hcl"
        [ ( "border-color", "#000" )
        , ( "box-shadow", "10px 10px 0 0 #000" )
        , ( "opacity", "var(--o-hcl)" )
        ]
    , rule ".card-body"
        [ ( "position", "relative" )
        , ( "display", "flex" )
        , ( "align-items", "center" )
        , ( "gap", "var(--space-xl)" )
        ]
    , rule ".msg"
        [ ( "flex", "1 0 0%" )
        , ( "box-sizing", "border-box" )
        , ( "min-height", "clamp(240px, 28vw, 340px)" )
        , ( "padding-top", "3px" )
        , ( "display", "flex" )
        , ( "flex-direction", "column" )
        , ( "gap", "var(--space-m)" )
        ]
    , rule ".msg-head"
        [ ( "display", "flex" )
        , ( "flex-direction", "column" )
        , ( "gap", "var(--space-m)" )
        ]
    , rule ".photo"
        [ ( "position", "relative" )
        , ( "flex", "none" )
        , ( "box-sizing", "border-box" )
        , ( "width", "clamp(240px, 28vw, 340px)" )
        , ( "aspect-ratio", "1" )
        , ( "align-self", "center" )
        , ( "border", "var(--border) solid transparent" )
        , ( "background", "var(--canvas)" )
        ]
    , rule ".photo img"
        [ ( "display", "block" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        , ( "object-fit", "cover" )
        ]
    , rule ".photo .photo-hc"
        [ ( "position", "absolute" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "opacity", "var(--o-hc)" )
        , ( "pointer-events", "none" )
        , ( "will-change", "opacity" )
        , ( "transition", "opacity 1s ease-in-out" )
        ]
    , rule ".hc .photo .photo-hc" [ ( "pointer-events", "auto" ) ]
    , rule ".photo-edge"
        [ ( "position", "absolute" )
        , ( "inset", "calc(-1 * var(--border))" )
        , ( "pointer-events", "none" )
        , ( "border", "var(--border) solid transparent" )
        , ( "border-image", "linear-gradient(135deg, var(--sec), var(--ter)) 1" )
        , ( "transition", "opacity 1s ease-in-out" )
        ]
    , rule ".photo-edge:not(.edge-hcd):not(.edge-hcl)" [ ( "opacity", "var(--o-normal)" ) ]
    , rule ".edge-hcd, .edge-hcl"
        [ ( "border", "2px solid #fff" )
        , ( "border-image", "none" )
        ]
    , rule ".edge-hcd" [ ( "opacity", "var(--o-hcd)" ) ]
    , rule ".edge-hcl"
        [ ( "border-color", "#000" )
        , ( "opacity", "var(--o-hcl)" )
        ]
    , rule ".headline, .body"
        [ ( "margin", "0" )
        , ( "overflow-wrap", "break-word" )
        ]
    , rule ".headline::before, .headline::after, .body::before, .body::after"
        [ ( "content", "''" )
        , ( "display", "block" )
        , ( "width", "0" )
        , ( "height", "0" )
        ]
    , rule ".headline"
        [ ( "font-family", "'Noto Sans Bengali', 'Space Grotesk', 'Helvetica Neue', 'Arial', sans-serif" )
        , ( "font-size", "var(--fs-head)" )
        , ( "font-weight", "400" )
        , ( "letter-spacing", "-0.5px" )
        , ( "line-height", "calc(1em + 2px)" )
        ]
    , rule ".headline::before" [ ( "margin-bottom", "-1px" ) ]
    , rule ".headline::after" [ ( "margin-top", "-1px" ) ]
    , rule ".headline .greet, .headline .name" [ ( "line-height", "1" ) ]
    , rule ".greet-line" [ ( "display", "block" ) ]
    , rule ".greet" [ ( "font-weight", "300" ) ]
    , rule ".name" [ ( "font-weight", "700" ) ]
    , rule ".rule"
        [ ( "position", "relative" )
        , ( "width", "56px" )
        , ( "height", "2px" )
        , ( "background", "linear-gradient(90deg, var(--ter), var(--sec) 55%, " ++ acidDark ++ ")" )
        ]
    , rule ".rule::before, .rule::after"
        [ ( "content", "\"\"" )
        , ( "position", "absolute" )
        , ( "inset", "0" )
        , ( "pointer-events", "none" )
        , ( "transition", "opacity 1s ease-in-out" )
        ]
    , rule ".rule::before" [ ( "background", "#fff" ), ( "opacity", "var(--o-hcd)" ) ]
    , rule ".rule::after" [ ( "background", "#000" ), ( "opacity", "var(--o-hcl)" ) ]
    , rule ".body"
        [ ( "font-size", "var(--fs-text)" )
        , ( "line-height", "calc(1em + 10px)" )
        , ( "color", "color-mix(in srgb, var(--card-ink) 90%, transparent)" )
        , ( "transition", "color 1s ease-in-out" )
        ]
    , rule ".body::before" [ ( "margin-bottom", "-5px" ) ]
    , rule ".body::after" [ ( "margin-top", "-5px" ) ]
    ]


cardControlBlocks : List Block
cardControlBlocks =
    [ rule ".msg-foot"
        [ ( "margin-top", "auto" )
        , ( "display", "flex" )
        , ( "flex-direction", "column" )
        , ( "gap", "var(--space-s)" )
        ]
    , rule ".cta"
        [ ( "margin", "0" )
        , ( "font-size", "var(--fs-text)" )
        , ( "line-height", "1.3" )
        , ( "color", "color-mix(in srgb, var(--card-ink) 85%, transparent)" )
        , ( "transition", "color 1s ease-in-out" )
        ]
    , rule ".actions"
        [ ( "display", "flex" )
        , ( "flex-wrap", "wrap" )
        , ( "align-items", "center" )
        , ( "gap", "var(--space-s)" )
        ]
    , rule ".mail"
        [ ( "display", "flex" )
        , ( "flex-direction", "column" )
        , ( "max-width", "100%" )
        , ( "overflow-wrap", "anywhere" )
        , ( "font-family", "'Space Mono', 'ui-monospace', 'Menlo', monospace" )
        , ( "font-size", "var(--fs-small)" )
        , ( "color", "var(--card-ink)" )
        , ( "text-decoration", "none" )
        , ( "transition", "color 1s ease-in-out" )
        ]
    , rule ".mail-line"
        [ ( "padding-bottom", "3px" )
        , ( "border-bottom", "2px solid var(--acid)" )
        , ( "transition", "border-color 1s ease-in-out" )
        ]
    , rule ".mail:hover .mail-line"
        [ ( "border-bottom-color", "currentColor" )
        , ( "transition-duration", ".2s" )
        ]
    , rule ".at" [ ( "margin", "0 0.3em" ) ]
    , rule ".mail:focus-visible" [ ( "outline", "2px solid var(--card-ink)" ), ( "outline-offset", "4px" ) ]
    , rule ".copy-btn"
        [ ( "appearance", "none" )
        , ( "margin", "0" )
        , ( "font", "inherit" )
        , ( "border-radius", "0" )
        , ( "cursor", "pointer" )
        , ( "position", "relative" )
        , ( "display", "block" )
        , ( "box-sizing", "border-box" )
        , ( "width", "7rem" )
        , ( "align-self", "stretch" )
        , ( "padding", "14px 0" )
        , ( "overflow", "hidden" )
        , ( "font-family", "'Noto Sans Bengali', 'Space Grotesk', 'Helvetica Neue', 'Arial', sans-serif" )
        , ( "font-size", "var(--fs-small)" )
        , ( "font-weight", "600" )
        , ( "line-height", "1" )
        , ( "color", "var(--card-ink)" )
        , ( "background", "color-mix(in srgb, var(--card-ink) 6%, transparent)" )
        , ( "border", "var(--border) solid color-mix(in srgb, var(--card-ink) 55%, transparent)" )
        , ( "box-shadow", "inset 0 0 0 0 transparent" )
        , ( "transition", "color 1s ease-in-out, background-color 1s ease-in-out, border-color 1s ease-in-out, box-shadow 1s ease-in-out" )
        ]
    , rule ".copy-btn::-moz-focus-inner" [ ( "padding", "0" ), ( "border", "0" ) ]
    , rule ".copy-btn.ph-copying" [ ( "border-color", "var(--acid)" ) ]
    , rule ".copy-btn:hover, .copy-btn:active"
        [ ( "border-color", "var(--acid)" )
        , ( "transition-duration", ".2s" )
        ]
    , rule ".copy-btn:focus-visible"
        [ ( "outline", "2px solid var(--card-ink)" )
        , ( "outline-offset", "3px" )
        , ( "border-color", "var(--card-ink)" )
        ]
    , rule ".lab"
        [ ( "position", "relative" )
        , ( "display", "flex" )
        , ( "align-items", "center" )
        , ( "justify-content", "center" )
        , ( "height", "1em" )
        ]
    , rule ".lab-copy"
        [ ( "color", "var(--card-ink)" )
        , ( "transition", "color 1s ease-in-out" )
        ]
    , rule ".lab-copied"
        [ ( "position", "absolute" )
        , ( "left", "0" )
        , ( "right", "0" )
        , ( "top", "14px" )
        , ( "color", "var(--on-acid)" )
        , ( "transition", "color 1s ease-in-out" )
        ]
    , rule ".fillw"
        [ ( "position", "absolute" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        , ( "background", "var(--acid)" )
        , ( "pointer-events", "none" )
        , ( "transition", "background-color 1s ease-in-out" )
        ]
    , rule ".sr-only"
        [ ( "position", "absolute" )
        , ( "width", "1px" )
        , ( "height", "1px" )
        , ( "margin", "-1px" )
        , ( "padding", "0" )
        , ( "overflow", "hidden" )
        , ( "clip-path", "inset(50%)" )
        , ( "white-space", "nowrap" )
        , ( "border", "0" )
        ]
    ]


cornerControlBlocks : List Block
cornerControlBlocks =
    [ rule ".controls"
        [ ( "position", "fixed" )
        , ( "top", "0" )
        , ( "right", "0" )
        , ( "z-index", "20" )
        , ( "padding", "max(var(--space-s), env(safe-area-inset-top)) max(var(--space-s), env(safe-area-inset-right)) var(--space-s) var(--space-s)" )
        , ( "display", "flex" )
        , ( "gap", "var(--space-xs)" )
        , ( "align-items", "flex-start" )
        ]
    , rule ".ctl"
        [ ( "appearance", "none" )
        , ( "margin", "0" )
        , ( "padding", "0" )
        , ( "border", "0" )
        , ( "background", "none" )
        , ( "font", "inherit" )
        , ( "border-radius", "0" )
        , ( "cursor", "pointer" )
        , ( "position", "relative" )
        , ( "display", "block" )
        ]
    , rule ".ctl::-moz-focus-inner" [ ( "padding", "0" ), ( "border", "0" ) ]
    , rule ".face"
        [ ( "display", "block" )
        , ( "padding", "8px 10px" )
        , ( "color", "var(--ink)" )
        , ( "background", "var(--ground)" )
        , ( "border", "var(--hairline) solid color-mix(in srgb, var(--ink) 55%, transparent)" )
        ]
    , rule ".face-dark" [ ( "--ground", groundDark ), ( "--ink", inkDark ), ( "--acid", acidDark ) ]
    , rule ".face-light" [ ( "--ground", groundLight ), ( "--ink", inkLight ), ( "--acid", acidLight ) ]
    , rule ".face-hcd"
        [ ( "--ground", "#000" )
        , ( "--ink", "#fff" )
        , ( "--acid", "#fff" )
        , ( "background", "#000" )
        , ( "border-color", "#fff" )
        ]
    , rule ".face-hcl"
        [ ( "--ground", "#fff" )
        , ( "--ink", "#000" )
        , ( "--acid", "#000" )
        , ( "background", "#fff" )
        , ( "border-color", "#000" )
        ]
    , rule ".face + .face"
        [ ( "position", "absolute" )
        , ( "left", "0" )
        , ( "top", "0" )
        , ( "width", "100%" )
        , ( "height", "100%" )
        , ( "box-sizing", "border-box" )
        , ( "opacity", "0" )
        , ( "will-change", "opacity" )
        , ( "transition", "opacity 1s ease-in-out" )
        ]
    , rule ".ctl .face-light" [ ( "opacity", "var(--o-light)" ) ]
    , rule ".ctl .face-hcd" [ ( "opacity", "var(--o-hcd)" ) ]
    , rule ".ctl .face-hcl" [ ( "opacity", "var(--o-hcl)" ) ]
    , rule ".ctl:hover .face" [ ( "border-color", "var(--ink)" ) ]
    , rule ".ctl:focus-visible" [ ( "outline", "none" ) ]
    , rule ".ctl:focus-visible .face" [ ( "outline", "2px solid var(--ink)" ), ( "outline-offset", "2px" ) ]
    , rule ".level" [ ( "transition", "opacity 1s ease-in-out" ) ]
    , rule ".lv-high" [ ( "opacity", ".3" ) ]
    , rule ".lv-low" [ ( "opacity", "1" ) ]
    , rule ".light .lv-high" [ ( "opacity", "1" ) ]
    , rule ".light .lv-low" [ ( "opacity", ".3" ) ]
    , rule ".dot" [ ( "fill", "var(--acid)" ) ]
    , rule ".light .dot" [ ( "transform", "translateY(-26px)" ) ]
    , rule ".photon" [ ( "opacity", "0" ), ( "stroke", "var(--acid)" ) ]
    , rule ".pa:not(.light):not(.hc) .face-dark .photon, .pa.light:not(.hc) .face-light .photon, .pa.hc:not(.light) .face-hcd .photon, .pa.hc.light .face-hcl .photon"
        [ ( "animation", "photon-a 1s ease-out both" ) ]
    , rule ".pb:not(.light):not(.hc) .face-dark .photon, .pb.light:not(.hc) .face-light .photon, .pb.hc:not(.light) .face-hcd .photon, .pb.hc.light .face-hcl .photon"
        [ ( "animation", "photon-b 1s ease-out both" ) ]
    , photonKeyframes "photon-a"
    , photonKeyframes "photon-b"
    , rule ".wave" [ ( "opacity", "1" ), ( "transition", "opacity 1s ease-in-out" ) ]
    , rule ".spike"
        [ ( "opacity", "0" )
        , ( "transform", "translateY(3px)" )
        , ( "transition", "opacity 1s ease-in-out, transform 1s ease-in-out" )
        ]
    , rule ".hc .wave" [ ( "opacity", "0" ) ]
    , rule ".hc .spike" [ ( "opacity", "1" ), ( "transform", "none" ) ]
    , rule ".lang-glyph"
        [ ( "position", "relative" )
        , ( "display", "block" )
        , ( "width", "34px" )
        , ( "height", "44px" )
        , ( "line-height", "1" )
        , ( "white-space", "nowrap" )
        , ( "user-select", "none" )
        ]
    , rule ".lang-face"
        [ ( "position", "absolute" )
        , ( "inset", "0" )
        , ( "transition", "opacity 1s ease-in-out, transform 1s ease-in-out" )
        ]
    , rule ".lang-to-bn" [ ( "opacity", "1" ), ( "transform", "none" ) ]
    , rule ".lang-to-en" [ ( "opacity", "0" ), ( "transform", "translateY(3px)" ) ]
    , rule ".bn .lang-to-bn" [ ( "opacity", "0" ), ( "transform", "translateY(-3px)" ) ]
    , rule ".bn .lang-to-en" [ ( "opacity", "1" ), ( "transform", "none" ) ]
    , rule ".lang-mark"
        [ ( "position", "absolute" )
        , ( "line-height", "1" )
        , ( "font-weight", "400" )
        ]
    , rule ".lang-mark-bn"
        [ ( "left", "0" )
        , ( "bottom", "1px" )
        , ( "font-family", "'Noto Serif Bengali', serif" )
        , ( "font-size", "30px" )
        ]
    , rule ".lang-mark-en"
        [ ( "left", "2px" )
        , ( "bottom", "4px" )
        , ( "font-family", "'Fraunces', Georgia, serif" )
        , ( "font-size", "26px" )
        ]
    , rule ".lang-sup"
        [ ( "position", "absolute" )
        , ( "right", "0" )
        , ( "line-height", "1" )
        , ( "font-weight", "600" )
        , ( "color", "var(--acid)" )
        ]
    , rule ".lang-sup-bn"
        [ ( "top", "2px" )
        , ( "font-family", "'Noto Sans Bengali', sans-serif" )
        , ( "font-size", "9.5px" )
        ]
    , rule ".lang-sup-en"
        [ ( "top", "3px" )
        , ( "font-family", "'Space Grotesk', sans-serif" )
        , ( "font-size", "8.5px" )
        , ( "letter-spacing", "0.04em" )
        ]
    ]


photonKeyframes : String -> Block
photonKeyframes name =
    keyframes name
        [ ( "0%", [ ( "opacity", "0" ), ( "transform", "translateY(-5px)" ) ] )
        , ( "30%", [ ( "opacity", "1" ) ] )
        , ( "100%", [ ( "opacity", "0" ), ( "transform", "translateY(5px)" ) ] )
        ]


responsiveBlocks : List Block
responsiveBlocks =
    let
        compactShadows =
            [ rule ".card-frame" [ ( "box-shadow", "6px 6px 0 0 var(--ter)" ) ]
            , rule ".frame-hcd" [ ( "box-shadow", "6px 6px 0 0 #fff" ) ]
            , rule ".frame-hcl" [ ( "box-shadow", "6px 6px 0 0 #000" ) ]
            ]

        landscape =
            [ rule ".page"
                [ ( "--fs-head", "clamp(1.75rem, 3.8vw, 2.125rem)" )
                , ( "--fs-text", "1rem" )
                , ( "--fs-small", "0.875rem" )
                , ( "padding", "max(84px, calc(74px + env(safe-area-inset-top))) max(var(--space-m), env(safe-area-inset-right)) max(var(--space-m), env(safe-area-inset-bottom)) max(var(--space-m), env(safe-area-inset-left))" )
                ]
            , rule ".controls"
                [ ( "position", "absolute" )
                , ( "padding", "max(12px, env(safe-area-inset-top)) max(12px, env(safe-area-inset-right)) 12px 12px" )
                ]
            , rule ".card" [ ( "max-width", "720px" ) ]
            , rule ".card-plate" [ ( "padding", "var(--space-m)" ) ]
            , rule ".card-body" [ ( "gap", "var(--space-m)" ) ]
            , rule ".msg"
                [ ( "min-height", "0" )
                , ( "padding-top", "0" )
                , ( "gap", "var(--space-s)" )
                ]
            , rule ".msg-head" [ ( "gap", "var(--space-s)" ) ]
            , rule ".photo" [ ( "width", "clamp(150px, 23vw, 200px)" ) ]
            ]

        portrait =
            [ rule ".page"
                [ ( "--fs-head", "2rem" )
                , ( "--fs-text", "1.125rem" )
                , ( "--fs-small", "0.875rem" )
                , ( "padding", "max(92px, calc(78px + env(safe-area-inset-top))) max(20px, env(safe-area-inset-right)) max(var(--space-l), env(safe-area-inset-bottom)) max(var(--space-s), env(safe-area-inset-left))" )
                ]
            , rule ".controls" [ ( "position", "absolute" ) ]
            , rule ".card" [ ( "max-width", "520px" ) ]
            , rule ".card-plate" [ ( "padding", "var(--space-m)" ) ]
            , rule ".card-body"
                [ ( "flex-direction", "column" )
                , ( "align-items", "stretch" )
                , ( "gap", "var(--space-l)" )
                ]
            , rule ".msg"
                [ ( "flex", "none" )
                , ( "min-height", "0" )
                , ( "padding-top", "0" )
                ]
            , rule ".photo"
                [ ( "order", "-1" )
                , ( "width", "clamp(160px, 32vw, 220px)" )
                , ( "align-self", "center" )
                ]
            , rule ".greet-line" [ ( "display", "inline" ) ]
            , rule ".name-line" [ ( "display", "inline-block" ), ( "max-width", "100%" ) ]
            ]
    in
    [ media "(max-width: 1239.98px)"
        [ rule ".page" [ ( "padding-top", "max(96px, calc(78px + env(safe-area-inset-top)))" ) ] ]
    , media "(min-width: 600px) and (max-height: 599.98px), (min-width: 640px) and (max-width: 839.98px) and (min-aspect-ratio: 1/1)"
        (landscape ++ compactShadows)
    , media "(max-width: 599.98px), (max-width: 639.98px) and (min-height: 600px), (max-width: 900px) and (max-aspect-ratio: 9999/10000)"
        (portrait ++ compactShadows)
    ]


banglaBlocks : List Block
banglaBlocks =
    [ rule ".bn .headline"
        [ ( "letter-spacing", "0" )
        , ( "line-height", "1.12" )
        , ( "min-height", "calc(2 * var(--fs-head) + 2px)" )
        ]
    , rule ".bn .headline::before" [ ( "margin-bottom", "-3px" ) ]
    , rule ".bn .headline::after" [ ( "margin-top", "-7px" ) ]
    , rule ".bn .headline .greet, .bn .headline .name" [ ( "line-height", "1.12" ) ]
    , rule ".bn .body" [ ( "min-height", "calc(3 * var(--fs-text) + 20px)" ) ]
    , rule ".bn .cta" [ ( "min-height", "calc(var(--fs-text) * 1.3)" ) ]
    , media "(max-width: 599.98px), (max-width: 639.98px) and (min-height: 600px), (max-width: 900px) and (max-aspect-ratio: 9999/10000)"
        [ rule ".bn .headline, .bn .body, .bn .cta" [ ( "min-height", "0" ) ] ]
    ]


contrastOverrideBlocks : List Block
contrastOverrideBlocks =
    [ rule ".light .site"
        [ ( "--card-ink", inkLight )
        , ( "--acid", acidLight )
        , ( "--on-acid", inkDark )
        ]
    , rule ".hc .site"
        [ ( "--acid", "#fff" )
        , ( "--on-acid", "#000" )
        , ( "--canvas", "#000" )
        , ( "--card-ink", "#fff" )
        ]
    , rule ".hc .body, .hc .cta" [ ( "color", "#fff" ) ]
    , rule ".hc .copy-btn"
        [ ( "background", "#000" )
        , ( "border-color", "#fff" )
        , ( "box-shadow", "inset 0 0 0 1px #fff" )
        ]
    , rule ".hc.light .site"
        [ ( "--card-ink", "#000" )
        , ( "--acid", "#000" )
        , ( "--on-acid", "#fff" )
        , ( "--canvas", "#fff" )
        ]
    , rule ".hc.light .body, .hc.light .cta" [ ( "color", "#000" ) ]
    , rule ".hc.light .copy-btn"
        [ ( "background", "#fff" )
        , ( "border-color", "#000" )
        , ( "box-shadow", "inset 0 0 0 1px #000" )
        ]
    ]


copyAnimationBlocks : List Block
copyAnimationBlocks =
    [ rule ".fill-host" [ ( "isolation", "isolate" ) ]
    , rule ".fillw" [ ( "transform", "scaleX(0)" ), ( "transform-origin", "0 50%" ) ]
    , rule ".lab-copy" [ ( "clip-path", "inset(-12px 0)" ) ]
    , rule ".lab-copied" [ ( "clip-path", "inset(-12px 100% -12px 0)" ) ]
    , rule ".ph-copying .fillw" [ ( "transform", "scaleX(1)" ), ( "animation", "fill-in .5s cubic-bezier(.65,0,.2,1) both" ) ]
    , rule ".ph-copying .lab-copy" [ ( "clip-path", "inset(-12px 0 -12px 100%)" ), ( "animation", "copy-hide .5s cubic-bezier(.65,0,.2,1) both" ) ]
    , rule ".ph-copying .lab-copied" [ ( "clip-path", "inset(-12px 0)" ), ( "animation", "copied-show .5s cubic-bezier(.65,0,.2,1) both" ) ]
    , rule ".ph-leaving .fillw" [ ( "transform-origin", "100% 50%" ), ( "animation", "fill-out .5s cubic-bezier(.65,0,.2,1) both" ) ]
    , rule ".ph-leaving .lab-copy" [ ( "animation", "copy-show .5s cubic-bezier(.65,0,.2,1) both" ) ]
    , rule ".ph-leaving .lab-copied" [ ( "animation", "copied-hide .5s cubic-bezier(.65,0,.2,1) both" ) ]
    , keyframes "fill-in"
        [ ( "from", [ ( "transform", "scaleX(0)" ) ] )
        , ( "to", [ ( "transform", "scaleX(1)" ) ] )
        ]
    , keyframes "fill-out"
        [ ( "from", [ ( "transform", "scaleX(1)" ) ] )
        , ( "to", [ ( "transform", "scaleX(0)" ) ] )
        ]
    , keyframes "copy-hide"
        [ ( "from", [ ( "clip-path", "inset(-12px 0)" ) ] )
        , ( "to", [ ( "clip-path", "inset(-12px 0 -12px 100%)" ) ] )
        ]
    , keyframes "copied-show"
        [ ( "from", [ ( "clip-path", "inset(-12px 100% -12px 0)" ) ] )
        , ( "to", [ ( "clip-path", "inset(-12px 0)" ) ] )
        ]
    , keyframes "copy-show"
        [ ( "from", [ ( "clip-path", "inset(-12px 100% -12px 0)" ) ] )
        , ( "to", [ ( "clip-path", "inset(-12px 0)" ) ] )
        ]
    , keyframes "copied-hide"
        [ ( "from", [ ( "clip-path", "inset(-12px 0)" ) ] )
        , ( "to", [ ( "clip-path", "inset(-12px 0 -12px 100%)" ) ] )
        ]
    ]


reducedMotionBlocks : List Block
reducedMotionBlocks =
    [ media "(prefers-reduced-motion: reduce)"
        [ rule "*, *::before, *::after"
            [ ( "transition", "none !important" )
            , ( "animation", "none !important" )
            ]
        ]
    ]


printBlocks : List Block
printBlocks =
    [ media "print"
        [ rule "html, body"
            [ ( "background", "#fff !important" )
            , ( "color", "#000 !important" )
            ]
        , rule ".site"
            [ ( "--card-ink", "#000 !important" )
            , ( "--acid", "#000 !important" )
            , ( "--on-acid", "#fff !important" )
            , ( "--canvas", "#fff !important" )
            ]
        , rule ".controls, .g, .v, .art, .cf, .card-matte, .card-swirl, .copy-btn, .frame-hcd, .frame-hcl, .edge-hcd, .edge-hcl, .photo-hc, .rule::before, .rule::after"
            [ ( "display", "none !important" ) ]
        , rule ".page"
            [ ( "min-height", "auto" )
            , ( "padding", "0" )
            , ( "color", "#000 !important" )
            ]
        , rule ".card"
            [ ( "max-width", "none" )
            , ( "margin", "0" )
            ]
        , rule ".card-frame, .photo-edge"
            [ ( "opacity", "1 !important" )
            , ( "border", "1px solid #000" )
            , ( "border-image", "none" )
            , ( "box-shadow", "none" )
            ]
        , rule ".rule" [ ( "background", "#000 !important" ) ]
        , rule ".body, .cta" [ ( "color", "#000 !important" ) ]
        , rule ".mail-line" [ ( "border-bottom-color", "#000 !important" ) ]
        ]
    ]
