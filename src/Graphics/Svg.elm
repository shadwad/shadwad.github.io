module Graphics.Svg exposing (channel, num, point, segment)

{-| Shared SVG formatting helpers.
-}

import Svg exposing (Svg)
import Svg.Attributes as SA


num : Float -> String
num x =
    String.fromFloat (toFloat (round (x * 10)) / 10)


channel : Float -> String
channel v =
    String.fromFloat (toFloat (round (v * 255)) / 255)


point : ( Float, Float ) -> String
point ( x, y ) =
    num x ++ "," ++ num y


segment : ( Float, Float ) -> ( Float, Float ) -> Svg msg
segment ( x1, y1 ) ( x2, y2 ) =
    Svg.line [ SA.x1 (num x1), SA.y1 (num y1), SA.x2 (num x2), SA.y2 (num y2) ] []
