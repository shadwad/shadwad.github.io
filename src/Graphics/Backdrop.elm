module Graphics.Backdrop exposing (figure)

{-| Static SVG geometry (string-art chords, rings, and cubic Bézier curves).
-}

import Graphics.Params as Params exposing (Curve, Params)
import Graphics.Svg exposing (num, point, segment)
import Html exposing (Html)
import Html.Attributes as HA
import Svg exposing (Svg)
import Svg.Attributes as SA
import Theme exposing (Theme)


layer : Float -> Float -> List (Svg msg) -> Html msg
layer w h children =
    Svg.svg
        [ SA.viewBox ("0 0 " ++ num w ++ " " ++ num h)
        , SA.width "100%"
        , SA.height "100%"
        , SA.preserveAspectRatio "xMidYMid slice"
        , SA.style "position:absolute;left:0;top:0"
        , SA.fill "none"
        ]
        children


figure : Float -> Float -> Params -> Theme -> Html msg
figure w h p t =
    let
        f =
            Params.figures { width = w, height = h } p

        a =
            Chords (Params.segments f.a)

        b =
            Chords (Params.segments f.b)

        c =
            Chords (Params.segments f.c)

        dots dash width colour mark =
            { dash = dash, width = width, colour = colour, mark = mark }

        draw strokes =
            figureLayer w h strokes
    in
    Html.div
        [ HA.style "position" "absolute"
        , HA.style "left" "0"
        , HA.style "top" "0"
        , HA.style "width" "100%"
        , HA.style "height" "100%"
        ]
        [ draw
            [ dots "0.01 8" "1.5" (Theme.rgba 0.45 t.primaryInk) (Ring f.a.cx f.a.cy f.a.radius)
            , dots "0.01 7.4" "1.5" (Theme.rgba 0.8 t.harmonicSecondary) a
            , dots "0.01 12.5" "2.4" (Theme.rgba 0.75 t.harmonicSecondary) a
            ]
        , draw
            [ dots "0.01 8" "1.6" (Theme.rgba 0.85 t.harmonicTertiary) b
            , dots "0.01 13" "2.6" (Theme.rgba 0.8 t.harmonicTertiary) b
            ]
        , draw
            [ dots "0.01 8.4" "1.5" (Theme.rgba 0.7 t.harmonicSecondary) c
            , dots "0.01 14" "2.3" (Theme.rgba 0.65 t.harmonicTertiary) c
            ]
        , layer w h (List.map (bezier w h t) p.curves ++ List.map (rider w h t) p.curves)
        ]


type Mark
    = Chords (List ( ( Float, Float ), ( Float, Float ) ))
    | Ring Float Float Float


type alias Stroke =
    { dash : String
    , width : String
    , colour : String
    , mark : Mark
    }


figureLayer : Float -> Float -> List Stroke -> Html msg
figureLayer w h strokes =
    let
        path s =
            case s.mark of
                Chords segments ->
                    List.map (\( p, q ) -> "M" ++ point p ++ "L" ++ point q) segments |> String.concat

                Ring cx cy radius ->
                    circlePath cx cy radius

        dotted s =
            Svg.path
                [ SA.d (path s)
                , SA.stroke s.colour
                , SA.strokeWidth s.width
                , SA.strokeLinecap "round"
                , SA.strokeDasharray s.dash
                ]
                []
    in
    layer w h (List.map dotted strokes)


circlePath : Float -> Float -> Float -> String
circlePath cx cy r =
    "M"
        ++ point ( cx + r, cy )
        ++ "A"
        ++ num r
        ++ " "
        ++ num r
        ++ " 0 1 0 "
        ++ point ( cx - r, cy )
        ++ "A"
        ++ num r
        ++ " "
        ++ num r
        ++ " 0 1 0 "
        ++ point ( cx + r, cy )


type alias Geometry =
    { p0 : ( Float, Float )
    , p1 : ( Float, Float )
    , p2 : ( Float, Float )
    , p3 : ( Float, Float )
    }


geometry : Float -> Float -> Curve -> Geometry
geometry w h c =
    let
        scale ( x, y ) =
            ( x * w, y * h )
    in
    { p0 = scale c.start, p1 = scale c.c1, p2 = scale c.c2, p3 = scale c.end }


curvePath : Geometry -> String
curvePath g =
    "M" ++ point g.p0 ++ "C" ++ point g.p1 ++ " " ++ point g.p2 ++ " " ++ point g.p3


evalCubic : Float -> Geometry -> ( Float, Float )
evalCubic u g =
    let
        s =
            1 - u

        w0 =
            s * s * s

        w1 =
            3 * s * s * u

        w2 =
            3 * s * u * u

        w3 =
            u * u * u

        ( x0, y0 ) =
            g.p0

        ( x1, y1 ) =
            g.p1

        ( x2, y2 ) =
            g.p2

        ( x3, y3 ) =
            g.p3
    in
    ( w0 * x0 + w1 * x1 + w2 * x2 + w3 * x3
    , w0 * y0 + w1 * y1 + w2 * y2 + w3 * y3
    )


bezier : Float -> Float -> Theme -> Curve -> Svg msg
bezier w h t c =
    let
        g =
            geometry w h c

        colour =
            if c.ink then
                Theme.rgba 0.85 t.primaryInk

            else
                Theme.rgba 0.75 t.harmonicSecondary

        hollow ( x, y ) =
            Svg.circle
                [ SA.cx (num x)
                , SA.cy (num y)
                , SA.r "4.5"
                , SA.stroke (Theme.rgba 0.8 t.primaryInk)
                ]
                []

        solid ( x, y ) =
            Svg.circle
                [ SA.cx (num x)
                , SA.cy (num y)
                , SA.r "2.8"
                , SA.fill (Theme.rgba 0.9 t.primaryInk)
                , SA.stroke "none"
                ]
                []
    in
    Svg.g [ SA.strokeWidth "1" ]
        [ Svg.g [ SA.stroke (Theme.rgba 0.5 t.harmonicTertiary), SA.strokeDasharray "3 4" ]
            [ segment g.p0 g.p1, segment g.p3 g.p2 ]
        , Svg.path [ SA.d (curvePath g), SA.stroke colour, SA.strokeOpacity "0.28" ] []
        , Svg.path
            [ SA.d (curvePath g)
            , SA.stroke colour
            , SA.strokeWidth "2.2"
            , SA.strokeLinecap "round"
            , SA.strokeDasharray "0.01 6"
            ]
            []
        , hollow g.p1
        , hollow g.p2
        , solid g.p0
        , solid g.p3
        ]


rider : Float -> Float -> Theme -> Curve -> Svg msg
rider w h t c =
    let
        f =
            fractionOf c.phase

        along =
            f * f * (3 - 2 * f)

        ( x, y ) =
            evalCubic along (geometry w h c)
    in
    Svg.circle
        [ SA.cx (num x)
        , SA.cy (num y)
        , SA.r "3.5"
        , SA.fill (Theme.hex t.acidPrimary)
        ]
        []


fractionOf : Float -> Float
fractionOf phase =
    let
        f =
            phase / (2 * pi)
    in
    f - toFloat (floor f)
