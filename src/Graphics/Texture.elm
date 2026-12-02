module Graphics.Texture exposing (view)

{-| Static mezzotint noise tile and pointillist dab overlay.
-}

import Graphics.Svg exposing (channel, num)
import Html exposing (Html)
import Html.Attributes as HA
import Random exposing (Generator)
import Svg exposing (Svg)
import Svg.Attributes as SA
import Svg.Lazy
import Theme exposing (Theme, Token)


type alias Config =
    { width : Float
    , height : Float
    , seed : Int
    , theme : Theme
    }


view : Config -> Html msg
view c =
    let
        t =
            c.theme
    in
    Html.div
        [ HA.style "position" "absolute"
        , HA.style "left" "0"
        , HA.style "top" "0"
        , HA.style "width" "100%"
        , HA.style "height" "100%"
        , HA.style "pointer-events" "none"
        ]
        [ burr
            c.seed
            t.primaryInk
            0.2
        , Svg.Lazy.lazy7 pointillism
            (round c.width)
            (round c.height)
            c.seed
            (Theme.hex t.harmonicSecondary)
            (Theme.hex t.harmonicTertiary)
            (Theme.hex t.primaryInk)
            (Theme.hex t.acidPrimary)
        ]



-- MEZZOTINT


burr : Int -> Token -> Float -> Html msg
burr seed colour opacity =
    let
        tile =
            256

        -- noise -> grey -> ink colour with noise as alpha
        svg =
            "<svg xmlns='http://www.w3.org/2000/svg' width='"
                ++ String.fromInt tile
                ++ "' height='"
                ++ String.fromInt tile
                ++ "'><filter id='n' x='0' y='0' width='100%' height='100%' color-interpolation-filters='sRGB'>"
                ++ "<feTurbulence type='fractalNoise' baseFrequency='0.62' numOctaves='2' seed='"
                ++ String.fromInt (modBy 997 seed)
                ++ "' stitchTiles='stitch'/>"
                ++ "<feColorMatrix type='matrix' values='1 0 0 0 0  1 0 0 0 0  1 0 0 0 0  0 0 0 0 1'/>"
                ++ "<feColorMatrix type='matrix' values='0 0 0 0 "
                ++ channel colour.r
                ++ "  0 0 0 0 "
                ++ channel colour.g
                ++ "  0 0 0 0 "
                ++ channel colour.b
                ++ "  9 0 0 0 -5.6'/></filter>"
                ++ "<rect width='100%' height='100%' filter='url(%23n)'/></svg>"
    in
    Html.div
        [ HA.style "position" "absolute"
        , HA.style "left" "0"
        , HA.style "top" "0"
        , HA.style "width" "100%"
        , HA.style "height" "100%"
        , HA.style "opacity" (String.fromFloat opacity)
        , HA.style "background-image" ("url(\"data:image/svg+xml," ++ svg ++ "\")")
        , HA.style "background-size" (String.fromInt tile ++ "px " ++ String.fromInt tile ++ "px")
        ]
        []



-- POINTILLISM


type alias Dab =
    { a : Float
    , b : Float
    , radius : Float
    , colour : Int
    , alpha : Float
    }


andMap : Generator a -> Generator (a -> b) -> Generator b
andMap =
    Random.map2 (|>)


dab : Generator Dab
dab =
    Random.constant Dab
        |> andMap (Random.float 0 1)
        |> andMap (Random.float 0 1)
        |> andMap (Random.float 0.8 2.6)
        |> andMap (Random.weighted ( 4, 0 ) [ ( 4, 1 ), ( 3, 2 ), ( 0.5, 3 ) ])
        |> andMap (Random.float 0.25 0.65)


pointillism : Int -> Int -> Int -> String -> String -> String -> String -> Svg msg
pointillism iw ih seed secondary tertiary ink acid =
    let
        w =
            toFloat iw

        h =
            toFloat ih

        count =
            clamp 200 650 (round (w * h / 2600))

        ( dabs, _ ) =
            Random.step (Random.list count dab) (Random.initialSeed (seed + 17))

        colourOf i =
            case i of
                0 ->
                    secondary

                1 ->
                    tertiary

                2 ->
                    ink

                _ ->
                    acid

        circle d =
            Svg.circle
                [ SA.cx (num (d.a * w))
                , SA.cy (num (d.b * h))
                , SA.r (num d.radius)
                , SA.fill (colourOf d.colour)
                , SA.fillOpacity (String.fromFloat (toFloat (round (d.alpha * 100)) / 100))
                ]
                []
    in
    Svg.svg
        [ SA.width "100%"
        , SA.height "100%"
        , SA.style "position:absolute;left:0;top:0"
        ]
        (List.map circle dabs)
