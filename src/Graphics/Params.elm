module Graphics.Params exposing (Chords, Curve, Params, figures, fromSeed, segments)

{-| Every free choice in the background, drawn from one integer seed. Same
seed, same picture; `?seed=N` in the URL pins it.

The choices are random but not unconstrained: three string-art figures are laid
out so the union of their chords has to cover the window. `fromSeed` measures
that coverage and moves on to the next seed if a candidate leaves a large gap.

-}

import Random exposing (Generator)


type alias Size =
    { width : Float, height : Float }


type alias Curve =
    { start : ( Float, Float )
    , end : ( Float, Float )
    , c1 : ( Float, Float )
    , c2 : ( Float, Float )
    , phase : Float
    , ink : Bool
    }


type alias Params =
    { radius : Float -- of figure A, as a multiple of the window's half-diagonal
    , chordsA : Int
    , chordsB : Int
    , kBase : Float
    , kSwing : Float
    , ratioB : Float
    , kOffsetB : Float
    , center : ( Float, Float )
    , curves : List Curve
    , swirlX : Float
    , swirlY : Float
    , swirlFrom : Float
    , swirl2X : Float
    , swirl2Y : Float
    , swirl2From : Float
    , centerC : ( Float, Float ) -- figure C's centre, as an offset from the middle
    , radiusC : Float
    , kC : Float
    , chordsC : Int
    }


{-| One string-art figure: chords joining angle a to angle `mult * a` on a
circle.
-}
type alias Chords =
    { cx : Float
    , cy : Float
    , radius : Float
    , count : Int
    , mult : Float
    }



-- GEOMETRY (shared by the renderer and the coverage check)


{-| The three figures for a window. Figure A's circle encloses the whole window
(so the corners are never empty), B sits inside it, and C has its own centre and
a different multiplier, so it crosses the places where A and B are hollow.
-}
figures : Size -> Params -> { a : Chords, b : Chords, c : Chords }
figures size p =
    let
        half =
            0.5 * sqrt (size.width * size.width + size.height * size.height)

        cx =
            size.width * (0.5 + Tuple.first p.center)

        cy =
            size.height * (0.5 + Tuple.second p.center)

        k =
            p.kBase + p.kSwing * 0.5
    in
    { a = { cx = cx, cy = cy, radius = half * p.radius, count = p.chordsA, mult = k }
    , b = { cx = cx, cy = cy, radius = half * p.radius * p.ratioB, count = p.chordsB, mult = k + p.kOffsetB }
    , c =
        { cx = size.width * (0.5 + Tuple.first p.centerC)
        , cy = size.height * (0.5 + Tuple.second p.centerC)
        , radius = half * p.radiusC
        , count = p.chordsC
        , mult = p.kC
        }
    }


segments : Chords -> List ( ( Float, Float ), ( Float, Float ) )
segments f =
    List.range 0 (f.count - 1)
        |> List.map
            (\i ->
                let
                    a =
                        2 * pi * toFloat i / toFloat f.count

                    b =
                        f.mult * a
                in
                ( ( f.cx + f.radius * cos a, f.cy + f.radius * sin a )
                , ( f.cx + f.radius * cos b, f.cy + f.radius * sin b )
                )
            )


distanceToSegment : ( Float, Float ) -> ( ( Float, Float ), ( Float, Float ) ) -> Float
distanceToSegment ( px, py ) ( ( ax, ay ), ( bx, by ) ) =
    let
        dx =
            bx - ax

        dy =
            by - ay

        len2 =
            dx * dx + dy * dy

        t =
            if len2 < 0.0001 then
                0

            else
                clamp 0 1 (((px - ax) * dx + (py - ay) * dy) / len2)

        qx =
            ax + t * dx

        qy =
            ay + t * dy
    in
    sqrt ((px - qx) ^ 2 + (py - qy) ^ 2)


{-| The share of the window that lies further than `reach` from every chord,
measured on a coarse grid. 0 means the window is covered.
-}
gapFraction : Size -> Params -> Float
gapFraction size p =
    let
        f =
            figures size p

        lines =
            segments f.a ++ segments f.b ++ segments f.c

        reach =
            0.06 * min size.width size.height

        cols =
            30

        rows =
            18

        points =
            List.concatMap
                (\i ->
                    List.map
                        (\j ->
                            ( size.width * (toFloat i + 0.5) / cols
                            , size.height * (toFloat j + 0.5) / rows
                            )
                        )
                        (List.range 0 (rows - 1))
                )
                (List.range 0 (cols - 1))

        covered pt =
            List.any (\s -> distanceToSegment pt s <= reach) lines

        empty =
            List.length (List.filter (not << covered) points)
    in
    toFloat empty / toFloat (cols * rows)



-- SELECTION


{-| Draw candidates from successive seeds until one covers the window; if none
of a dozen does, keep the one with the smallest gap.
-}
fromSeed : Int -> Size -> Params
fromSeed seed size =
    let
        search attempt best =
            if attempt >= 12 then
                Tuple.first best

            else
                let
                    candidate =
                        draw (seed + attempt * 104729)

                    gap =
                        gapFraction size candidate
                in
                if gap <= 0.015 then
                    candidate

                else if gap < Tuple.second best then
                    search (attempt + 1) ( candidate, gap )

                else
                    search (attempt + 1) best

        first =
            draw seed
    in
    search 1 ( first, gapFraction size first )


draw : Int -> Params
draw seed =
    Random.step generator (Random.initialSeed seed) |> Tuple.first


andMap : Generator a -> Generator (a -> b) -> Generator b
andMap =
    Random.map2 (|>)


range : Float -> Float -> Generator Float
range =
    Random.float


pair : Generator Float -> Generator Float -> Generator ( Float, Float )
pair =
    Random.map2 Tuple.pair


generator : Generator Params
generator =
    Random.constant Params
        |> andMap (range 1.0 1.25)
        |> andMap (Random.int 100 150)
        |> andMap (Random.int 60 100)
        |> andMap (range 1.6 3.2)
        |> andMap (range 0.2 0.9)
        |> andMap (range 0.5 0.82)
        |> andMap (Random.uniform 1 [ 2, -1, 0.5 ])
        |> andMap (pair (range -0.06 0.06) (range -0.06 0.06))
        |> andMap (Random.int 2 3 |> Random.andThen (\n -> Random.list n curve))
        |> andMap (range 12 88)
        |> andMap (range 12 88)
        |> andMap (range 0 360)
        |> andMap (range 12 88)
        |> andMap (range 12 88)
        |> andMap (range 0 360)
        |> andMap (pair (range -0.3 0.3) (range -0.3 0.3))
        |> andMap (range 0.8 1.1)
        |> andMap (range 1.7 3.6)
        |> andMap (Random.int 70 110)
        |> Random.map tidy


tidy : Params -> Params
tidy p =
    { p
        | curves = List.indexedMap (\i c -> { c | ink = i == 0 }) p.curves

        -- keep the two swirl centres well apart so they read as two
        , swirl2X =
            if abs (p.swirl2X - p.swirlX) < 32 then
                if p.swirlX < 50 then
                    p.swirlX + 38

                else
                    p.swirlX - 38

            else
                p.swirl2X

        -- figure C must differ from A, or it would only double its hollows
        , kC =
            if abs (p.kC - (p.kBase + p.kSwing * 0.5)) < 0.45 then
                p.kC + 0.9

            else
                p.kC
    }


curve : Generator Curve
curve =
    Random.constant Curve
        |> andMap (pair (range 0.02 0.06) (range 0.05 0.95))
        |> andMap (pair (range 0.94 0.98) (range 0.05 0.95))
        |> andMap (pair (range 0.15 0.4) (range -0.15 1.15))
        |> andMap (pair (range 0.55 0.85) (range -0.15 1.15))
        |> andMap (range 0 6.28)
        |> andMap (Random.constant False)
