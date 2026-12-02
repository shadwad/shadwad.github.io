module Theme exposing
    ( Theme
    , Token
    , art
    , hex
    , rgba
    )

{-| Design tokens from `Tokens.art`, converted from OKLCH to gamut-mapped sRGB.
-}

import Tokens


type alias Oklch =
    { l : Float, c : Float, h : Float, a : Float }


type alias Token =
    { oklch : Oklch
    , r : Float
    , g : Float
    , b : Float
    , a : Float
    }


type alias Theme =
    { canvasBase : Token
    , cardInk : Token
    , primaryInk : Token
    , acidPrimary : Token
    , harmonicSecondary : Token
    , harmonicTertiary : Token
    , onAcid : Token
    }


art : Theme
art =
    let
        p =
            Tokens.art
    in
    { canvasBase = toToken p.canvasBase
    , cardInk = toToken p.cardInk
    , primaryInk = toToken p.primaryInk
    , acidPrimary = toToken p.acidPrimary
    , harmonicSecondary = toToken p.harmonicSecondary
    , harmonicTertiary = toToken p.harmonicTertiary
    , onAcid = toToken p.onAcid
    }



-- COLOUR MATH


toToken : Oklch -> Token
toToken ok =
    let
        ( r, g, b ) =
            oklchToSrgb ok
    in
    { oklch = ok, r = r, g = g, b = b, a = ok.a }


{-| OKLCH -> OKLab -> linear sRGB -> sRGB. Out-of-gamut colours are mapped in by
reducing chroma at constant lightness and hue (24 steps of bisection).
-}
oklchToSrgb : Oklch -> ( Float, Float, Float )
oklchToSrgb ok =
    let
        fit lo hi n =
            if n <= 0 then
                lo

            else
                let
                    mid =
                        (lo + hi) / 2
                in
                if inGamut (linear { ok | c = mid * ok.c }) then
                    fit mid hi (n - 1)

                else
                    fit lo mid (n - 1)

        direct =
            linear ok

        ( lr, lg, lb ) =
            if inGamut direct then
                direct

            else
                linear { ok | c = fit 0 1 24 * ok.c }
    in
    ( encode lr, encode lg, encode lb )


linear : Oklch -> ( Float, Float, Float )
linear { l, c, h } =
    let
        hr =
            degrees h

        a =
            c * cos hr

        b =
            c * sin hr

        l_ =
            l + 0.3963377774 * a + 0.2158037573 * b

        m_ =
            l - 0.1055613458 * a - 0.0638541728 * b

        s_ =
            l - 0.0894841775 * a - 1.291485548 * b

        lc =
            l_ * l_ * l_

        mc =
            m_ * m_ * m_

        sc =
            s_ * s_ * s_
    in
    ( 4.0767416621 * lc - 3.3077115913 * mc + 0.2309699292 * sc
    , -1.2684380046 * lc + 2.6097574011 * mc - 0.3413193965 * sc
    , -0.0041960863 * lc - 0.7034186147 * mc + 1.707614701 * sc
    )


inGamut : ( Float, Float, Float ) -> Bool
inGamut ( r, g, b ) =
    let
        ok v =
            v >= -0.0005 && v <= 1.0005
    in
    ok r && ok g && ok b


encode : Float -> Float
encode v =
    let
        x =
            clamp 0 1 v
    in
    if x <= 0.0031308 then
        12.92 * x

    else
        1.055 * (x ^ (1 / 2.4)) - 0.055



-- OUTPUT


byte : Float -> Int
byte v =
    round (clamp 0 1 v * 255)


hex : Token -> String
hex t =
    "#" ++ hex2 (byte t.r) ++ hex2 (byte t.g) ++ hex2 (byte t.b)


hex2 : Int -> String
hex2 n =
    String.fromChar (hexDigit (n // 16)) ++ String.fromChar (hexDigit (modBy 16 n))


hexDigit : Int -> Char
hexDigit n =
    Char.fromCode
        (if n < 10 then
            48 + n

         else
            87 + n
        )


{-| CSS `rgba(...)` string with an explicit alpha (rounded to 3 places).
-}
rgba : Float -> Token -> String
rgba alpha t =
    "rgba("
        ++ String.fromInt (byte t.r)
        ++ ","
        ++ String.fromInt (byte t.g)
        ++ ","
        ++ String.fromInt (byte t.b)
        ++ ","
        ++ String.fromFloat (toFloat (round (clamp 0 1 alpha * 1000)) / 1000)
        ++ ")"
