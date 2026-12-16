port module Main exposing (main)

{-| Personal page view, theme/contrast state, and clipboard interaction.
-}

import Array
import Bitwise
import Browser
import Browser.Events
import Config exposing (Lang(..))
import Graphics.Backdrop as Backdrop
import Graphics.Params as Params exposing (Params)
import Graphics.Svg
import Graphics.Texture as Texture
import Html exposing (Html)
import Html.Attributes as HA
import Html.Events as HE
import Html.Lazy
import Json.Decode as D
import Process
import Svg
import Svg.Attributes as SA
import Task
import Theme exposing (Theme)


{-| Copy text to the clipboard; completion is reported on `copied`.
-}
port copyText : String -> Cmd msg


{-| Signalled by index.html on the first trusted user input.
-}
port humanSeen : (Bool -> msg) -> Sub msg


port copied : (Bool -> msg) -> Sub msg


type alias RootClasses =
    { light : Bool
    , hc : Bool
    , bn : Bool
    , pa : Bool
    , pb : Bool
    }


{-| Sync root `<html>` classes, `theme-color`, and `sessionStorage` in index.html.
-}
port syncRoot : RootClasses -> Cmd msg



-- MODEL


type alias Flags =
    { prefersLight : Bool
    , highContrast : Bool
    , bangla : Bool
    , humanSeen : Bool
    , name : String
    , nameBn : String
    , emailCipher : List Int
    , emailKey : List Int
    , seed : Int
    , viewport : { width : Int, height : Int }
    }


type Mode
    = Dark
    | Light


type Photon
    = PhotonOff
    | PhotonA
    | PhotonB


type CopyPhase
    = Idle
    | Copying
    | Leaving


type alias Model =
    { width : Float
    , height : Float
    , params : Params
    , seed : Int
    , mode : Mode
    , contrast : Bool
    , lang : Lang
    , photon : Photon
    , photonFlip : Bool
    , copyPhase : CopyPhase
    , copyClicks : Int
    , copyStatus : String
    , email : Maybe String -- Nothing until trusted user input arrives
    , emailCipher : List Int
    , emailKey : List Int
    , name : String -- injected at build time via SITE_NAME
    , nameBn : String -- injected at build time via SITE_NAME_BN
    }


type Msg
    = Resized Int Int
    | ToggleMode
    | ToggleContrast
    | ToggleLang
    | HumanSeen
    | CopyClicked
    | Copied Bool
    | CopyLeave Int
    | CopyReset Int


init : Flags -> ( Model, Cmd Msg )
init flags =
    let
        w =
            toFloat flags.viewport.width

        h =
            toFloat flags.viewport.height

        initialMode =
            if flags.prefersLight then
                Light

            else
                Dark

        initialLang =
            if flags.bangla then
                Bn

            else
                En

        initialEmail =
            if flags.humanSeen then
                Just (decodeEmail flags.emailCipher flags.emailKey)

            else
                Nothing
    in
    ( { width = w
      , height = h
      , params = Params.fromSeed flags.seed { width = w, height = h }
      , seed = flags.seed
      , mode = initialMode
      , contrast = flags.highContrast
      , lang = initialLang
      , photon = PhotonOff
      , photonFlip = False
      , copyPhase = Idle
      , copyClicks = 0
      , copyStatus = ""
      , email = initialEmail
      , emailCipher = flags.emailCipher
      , emailKey = flags.emailKey
      , name = flags.name
      , nameBn = flags.nameBn
      }
    , Cmd.none
    )


other : Mode -> Mode
other mode =
    case mode of
        Dark ->
            Light

        Light ->
            Dark


isLight : Mode -> Bool
isLight mode =
    case mode of
        Dark ->
            False

        Light ->
            True


decodeEmail : List Int -> List Int -> String
decodeEmail cipher key =
    let
        keys =
            Array.fromList key

        keyLen =
            Array.length keys

        decodeByte i byte =
            Array.get (modBy keyLen i) keys
                |> Maybe.withDefault 0
                |> Bitwise.xor byte
                |> Char.fromCode
    in
    if keyLen == 0 then
        ""

    else
        cipher
            |> List.indexedMap decodeByte
            |> String.fromList


isBangla : Lang -> Bool
isBangla lang =
    case lang of
        En ->
            False

        Bn ->
            True


otherLang : Lang -> Lang
otherLang lang =
    case lang of
        En ->
            Bn

        Bn ->
            En


rootPayload : Model -> RootClasses
rootPayload model =
    { light = isLight model.mode
    , hc = model.contrast
    , bn = isBangla model.lang
    , pa = model.photon == PhotonA
    , pb = model.photon == PhotonB
    }



-- UPDATE


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        Resized w h ->
            ( { model | width = toFloat w, height = toFloat h }, Cmd.none )

        ToggleMode ->
            let
                flip =
                    not model.photonFlip

                next =
                    { model
                        | mode = other model.mode
                        , photonFlip = flip
                        , photon =
                            if flip then
                                PhotonA

                            else
                                PhotonB
                    }
            in
            ( next, syncRoot (rootPayload next) )

        ToggleContrast ->
            let
                next =
                    { model
                        | contrast = not model.contrast
                        , photon = PhotonOff
                    }
            in
            ( next, syncRoot (rootPayload next) )

        ToggleLang ->
            let
                next =
                    { model
                        | lang = otherLang model.lang
                        , photon = PhotonOff
                    }
            in
            ( next, syncRoot (rootPayload next) )

        HumanSeen ->
            case model.email of
                Just _ ->
                    ( model, Cmd.none )

                Nothing ->
                    ( { model | email = Just (decodeEmail model.emailCipher model.emailKey) }, Cmd.none )

        CopyClicked ->
            case model.email of
                Just address ->
                    ( model, copyText address )

                Nothing ->
                    let
                        t =
                            Config.copy model.lang
                    in
                    ( { model | copyPhase = Idle, copyStatus = t.statusReveal }
                    , Cmd.none
                    )

        Copied True ->
            let
                n =
                    model.copyClicks + 1

                t =
                    Config.copy model.lang
            in
            ( { model | copyPhase = Copying, copyClicks = n, copyStatus = t.statusCopied }
            , Process.sleep 1900 |> Task.perform (\_ -> CopyLeave n)
            )

        Copied False ->
            -- index.html selects the address text on failure for manual copying
            let
                t =
                    Config.copy model.lang
            in
            ( { model | copyPhase = Idle, copyStatus = t.statusManual }
            , Cmd.none
            )

        CopyLeave n ->
            -- ignore stale timer if clicked again before settling
            if n == model.copyClicks then
                -- animationend normally resets to Idle; timer is fallback when animations are disabled
                ( { model | copyPhase = Leaving }
                , Process.sleep 2000 |> Task.perform (\_ -> CopyReset n)
                )

            else
                ( model, Cmd.none )

        CopyReset n ->
            if n == model.copyClicks && model.copyPhase == Leaving then
                ( { model | copyPhase = Idle, copyStatus = "" }, Cmd.none )

            else
                ( model, Cmd.none )


subscriptions : Model -> Sub Msg
subscriptions _ =
    Sub.batch
        [ Browser.Events.onResize Resized
        , copied Copied
        , humanSeen (\_ -> HumanSeen)
        ]



-- VIEW


view : Model -> Html Msg
view model =
    Html.div [ HA.class "site" ]
        [ Html.Lazy.lazy4 artwork model.width model.height model.params model.seed
        , Html.Lazy.lazy8 page model.params model.lang model.name model.nameBn model.email model.copyClicks model.copyPhase model.copyStatus
        , Html.Lazy.lazy3 controls model.mode model.contrast model.lang
        ]


artwork : Float -> Float -> Params -> Int -> Html msg
artwork w h params seed =
    Html.div [ HA.class "art", HA.attribute "aria-hidden" "true" ]
        [ Html.Lazy.lazy4 Backdrop.figure w h params Theme.art
        , Texture.view { width = w, height = h, seed = seed, theme = Theme.art }
        ]


page : Params -> Lang -> String -> String -> Maybe String -> Int -> CopyPhase -> String -> Html Msg
page params lang name nameBn email clicks phase status =
    let
        t =
            Config.copy lang
    in
    Html.main_ [ HA.class "page" ]
        [ Html.div [ HA.class "card", HA.id "card" ]
            [ Html.div [ HA.class "cf cf-dark" ] []
            , Html.div [ HA.class "cf cf-light" ] []
            , Html.div [ HA.class "cf cf-hc" ] []
            , Html.div [ HA.class "cf cf-hcl" ] []
            , Html.div [ HA.class "card-plate" ]
                [ Html.div [ HA.class "card-matte", HA.style "background-image" cardMatte ] []
                , Html.Lazy.lazy swirl params
                , Html.div [ HA.class "card-body" ]
                    [ messageView lang name nameBn email clicks phase
                    , photoView t.portraitAlt
                    ]
                ]
            , Html.div [ HA.class "card-frame" ] []
            , Html.div [ HA.class "card-frame frame-hcd" ] []
            , Html.div [ HA.class "card-frame frame-hcl" ] []
            ]
        , Html.div [ HA.class "sr-only", HA.attribute "role" "status" ] [ Html.text status ]
        ]



-- CARD SURFACE


cardMatte : String
cardMatte =
    matte Theme.art


matte : Theme -> String
matte t =
    let
        ch =
            Graphics.Svg.channel

        svg =
            "<svg xmlns='http://www.w3.org/2000/svg' width='180' height='180'>"
                ++ "<filter id='n' x='0' y='0' width='100%' height='100%'>"
                ++ "<feTurbulence type='fractalNoise' baseFrequency='.85' numOctaves='2' stitchTiles='stitch'/>"
                ++ "<feColorMatrix values='0 0 0 0 "
                ++ ch t.cardInk.r
                ++ " 0 0 0 0 "
                ++ ch t.cardInk.g
                ++ " 0 0 0 0 "
                ++ ch t.cardInk.b
                ++ " 0 0 0 0.26 0'/></filter>"
                ++ "<rect width='100%' height='100%' filter='url(%23n)'/></svg>"
    in
    String.join ", "
        [ "url(\"data:image/svg+xml," ++ svg ++ "\")"
        , "radial-gradient(46% 70% at 82% 14%, " ++ Theme.rgba 0.22 t.harmonicSecondary ++ ", transparent 72%)"
        , "radial-gradient(52% 80% at 14% 92%, " ++ Theme.rgba 0.24 t.harmonicTertiary ++ ", transparent 72%)"
        , "linear-gradient(118deg, "
            ++ Theme.rgba 0.34 t.harmonicSecondary
            ++ " 0%, "
            ++ Theme.rgba 0.14 t.canvasBase
            ++ " 34%, "
            ++ Theme.rgba 0.1 t.harmonicSecondary
            ++ " 52%, "
            ++ Theme.rgba 0.34 t.harmonicTertiary
            ++ " 84%, "
            ++ Theme.rgba 0.4 t.harmonicTertiary
            ++ " 100%)"
        ]


swirl : Params -> Html msg
swirl params =
    let
        t =
            Theme.art

        wavelength =
            100 + 65.3 * params.kSwing

        reach =
            720

        source x y phase colour strength =
            let
                cx =
                    String.fromFloat (x / 100 * 920)

                cy =
                    String.fromFloat (y / 100 * 440)

                ring i =
                    let
                        r =
                            wavelength * (toFloat i + phase)
                    in
                    Svg.circle
                        [ SA.cx cx
                        , SA.cy cy
                        , SA.r (String.fromFloat (max 1 r))
                        , SA.fill "none"
                        , SA.stroke (Theme.rgba (strength * max 0 (1 - r / reach)) colour)
                        , SA.strokeWidth (String.fromFloat (wavelength * 0.5))
                        ]
                        []
            in
            List.map ring (List.range 0 (ceiling (reach / wavelength) - 1))
    in
    Svg.svg
        [ SA.class "card-swirl"
        , SA.viewBox "0 0 920 440"
        , SA.preserveAspectRatio "xMidYMid slice"
        , HA.attribute "aria-hidden" "true"
        ]
        [ Svg.defs []
            [ Svg.filter [ SA.id "waveBlur", SA.x "-20%", SA.y "-20%", SA.width "140%", SA.height "140%" ]
                [ Svg.feGaussianBlur [ SA.stdDeviation (String.fromFloat (wavelength * 0.277)) ] [] ]
            ]
        , Svg.g [ SA.filter "url(#waveBlur)" ]
            (source params.swirlX params.swirlY (params.swirlFrom / 360) t.harmonicSecondary 0.307
                ++ source params.swirl2X params.swirl2Y (params.swirl2From / 360) t.harmonicTertiary 0.35
            )
        ]



-- CARD CONTENTS


photoView : String -> Html msg
photoView altText =
    Html.div [ HA.class "photo" ]
        [ Html.img
            [ HA.src Config.avatarSrc
            , HA.alt altText
            , HA.width 800
            , HA.height 800
            , HA.attribute "decoding" "async"
            ]
            []
        , Html.img
            [ HA.class "photo-hc"
            , HA.src Config.avatarHcSrc
            , HA.alt ""
            , HA.width 800
            , HA.height 800
            , HA.attribute "aria-hidden" "true"
            , HA.attribute "decoding" "async"
            , HA.attribute "fetchpriority" "low"
            ]
            []
        , Html.div [ HA.class "photo-edge" ] []
        , Html.div [ HA.class "photo-edge edge-hcd" ] []
        , Html.div [ HA.class "photo-edge edge-hcl" ] []
        ]


{-| Both languages share one grid cell, so the card is always as tall as the taller of
the two and switching language never resizes it. The inactive copy is only hidden
(`visibility: hidden` also drops it from the accessibility tree and the tab order).
The email address and the copy button exist once, below the stack.
-}
messageView : Lang -> String -> String -> Maybe String -> Int -> CopyPhase -> Html Msg
messageView lang name nameBn email clicks phase =
    Html.div [ HA.class "msg" ]
        [ Html.div [ HA.class "msg-stack" ]
            [ messageText En (lang == En) name
            , messageText Bn (lang == Bn) nameBn
            ]
        , Html.div [ HA.class "actions" ]
            [ mailLink (Config.copy lang) email
            , copyButton (Config.copy lang) clicks phase
            ]
        ]


messageText : Lang -> Bool -> String -> Html msg
messageText lang active name =
    let
        t =
            Config.copy lang
    in
    Html.div
        [ HA.classList
            [ ( "msg-text", True )
            , ( "msg-bn", isBangla lang )
            , ( "msg-off", not active )
            ]
        , HA.lang
            (if isBangla lang then
                "bn"

             else
                "en"
            )
        ]
        [ Html.div [ HA.class "msg-head" ]
            [ Html.h1 [ HA.class "headline" ]
                [ Html.span [ HA.class "greet-line" ]
                    [ Html.span [ HA.class "greet" ] [ Html.text t.greeting ] ]
                , Html.text " "
                , Html.span [ HA.class "name-line" ]
                    [ Html.span [ HA.class "greet" ] [ Html.text (t.intro ++ "\u{00A0}") ]
                    , Html.span [ HA.class "name" ] [ Html.text name ]
                    , Html.span [ HA.class "greet" ] [ Html.text t.namePeriod ]
                    ]
                ]
            , Html.div [ HA.class "rule" ] []
            , Html.p [ HA.class "body" ] [ Html.text t.body ]
            ]
        , Html.p [ HA.class "cta" ] [ Html.text t.reachOut ]
        ]


mailLink : Config.Copy -> Maybe String -> Html msg
mailLink t email =
    case email of
        Just address ->
            Html.a [ HA.class "mail", HA.href ("mailto:" ++ address) ]
                [ Html.span [ HA.class "mail-line" ] (spaceAt address) ]

        Nothing ->
            Html.span
                [ HA.class "mail"
                , HA.attribute "role" "img"
                , HA.attribute "aria-label" t.hiddenEmailLabel
                ]
                [ Html.span [ HA.class "mail-line" ] [ Html.text (String.repeat 22 "•") ] ]


{-| Render `@` in its own span for visual spacing without altering copied text.
-}
spaceAt : String -> List (Html msg)
spaceAt address =
    case String.split "@" address of
        [ local, domain ] ->
            [ Html.text local, Html.span [ HA.class "at" ] [ Html.text "@" ], Html.text domain ]

        _ ->
            [ Html.text address ]


copyButton : Config.Copy -> Int -> CopyPhase -> Html Msg
copyButton t clicks phase =
    Html.button
        [ HA.type_ "button"
        , HA.class
            (case phase of
                Idle ->
                    "copy-btn fill-host"

                Copying ->
                    "copy-btn fill-host ph-copying"

                Leaving ->
                    "copy-btn fill-host ph-leaving"
            )
        , HA.attribute "aria-label" t.copyAriaLabel
        , HE.onClick CopyClicked
        , HE.on "animationend"
            (D.field "animationName" D.string
                |> D.andThen
                    (\name ->
                        if name == "fill-out" then
                            D.succeed (CopyReset clicks)

                        else
                            D.fail "not the wipe-out"
                    )
            )
        ]
        [ Html.span [ HA.class "fillw" ] []
        , Html.span [ HA.class "lab lab-copy" ] [ Html.text t.copyButton ]
        , Html.span [ HA.class "lab lab-copied", HA.attribute "aria-hidden" "true" ] [ Html.text t.copiedButton ]
        ]



-- CONTROLS


controls : Mode -> Bool -> Lang -> Html Msg
controls mode contrast lang =
    let
        t =
            Config.copy lang

        modeLabel =
            case mode of
                Dark ->
                    t.modeToLight

                Light ->
                    t.modeToDark

        faces looks glyph =
            List.map
                (\look -> Html.span [ HA.class ("face face-" ++ look), HA.attribute "aria-hidden" "true" ] [ glyph ])
                looks
    in
    Html.aside [ HA.class "controls", HA.attribute "aria-label" t.controlsLabel ]
        [ Html.button
            [ HA.type_ "button"
            , HA.class "ctl lang-btn"
            , HA.attribute "aria-label" t.switchLangLabel
            , HA.attribute "aria-pressed"
                (if isBangla lang then
                    "true"

                 else
                    "false"
                )
            , HA.title t.switchLangLabel
            , HE.onClick ToggleLang
            ]
            (faces [ "dark", "light", "hcd", "hcl" ] langGlyph)
        , Html.button
            [ HA.type_ "button"
            , HA.class "ctl contrast-btn"
            , HA.attribute "aria-label" t.contrastLabel
            , HA.attribute "aria-pressed"
                (if contrast then
                    "true"

                 else
                    "false"
                )
            , HA.title
                (if contrast then
                    t.contrastOn

                 else
                    t.contrastOff
                )
            , HE.onClick ToggleContrast
            ]
            (faces [ "dark", "light", "hcd", "hcl" ] contrastGlyph)
        , Html.button
            [ HA.type_ "button"
            , HA.class "ctl mode-btn"
            , HA.attribute "aria-label" modeLabel
            , HA.title modeLabel
            , HE.onClick ToggleMode
            ]
            (faces [ "dark", "light", "hcd", "hcl" ] twoLevelGlyph)
        ]


langGlyph : Html msg
langGlyph =
    Html.span [ HA.class "lang-glyph" ]
        [ Html.span [ HA.class "lang-face lang-to-bn" ]
            [ Html.span [ HA.class "lang-mark lang-mark-bn" ] [ Html.text "ক্ষ" ]
            , Html.span [ HA.class "lang-sup lang-sup-bn" ] [ Html.text "বাং" ]
            ]
        , Html.span [ HA.class "lang-face lang-to-en" ]
            [ Html.span [ HA.class "lang-mark lang-mark-en" ] [ Html.text "&" ]
            , Html.span [ HA.class "lang-sup lang-sup-en" ] [ Html.text "EN" ]
            ]
        ]


twoLevelGlyph : Html msg
twoLevelGlyph =
    let
        high =
            9

        low =
            35

        level cls y =
            Svg.line
                [ SA.class cls
                , SA.x1 "4"
                , SA.y1 (String.fromFloat y)
                , SA.x2 "30"
                , SA.y2 (String.fromFloat y)
                , SA.strokeWidth "2"
                ]
                []

        site y =
            Svg.circle
                [ SA.cx "17", SA.cy (String.fromFloat y), SA.r "3.4", SA.strokeWidth "1", SA.strokeOpacity "0.45" ]
                []
    in
    Svg.svg
        [ SA.viewBox "0 0 34 44"
        , SA.width "34"
        , SA.height "44"
        , SA.fill "none"
        , SA.stroke "currentColor"
        , SA.style "display:block"
        ]
        [ level "level lv-high" high
        , level "level lv-low" low
        , site high
        , site low
        , Svg.path [ SA.class "photon", SA.d photonPath, SA.strokeWidth "1.2", SA.strokeDasharray "4 3" ] []
        , Svg.circle [ SA.class "dot", SA.cx "17", SA.cy (String.fromFloat low), SA.r "3.4", SA.strokeWidth "1.2" ] []
        ]


photonPath : String
photonPath =
    List.range 0 24
        |> List.map
            (\i ->
                (if i == 0 then
                    "M"

                 else
                    "L"
                )
                    ++ String.fromFloat (26 + 2.6 * sin (toFloat i * 0.9))
                    ++ " "
                    ++ String.fromFloat (14 + toFloat i * 16 / 24)
            )
        |> String.join " "


contrastGlyph : Html msg
contrastGlyph =
    let
        -- f(E) = 1 / (e^((E - mu) / kT) + 1), mu = 17, drawn from y = 12 to y = 32
        smooth =
            List.range 0 56
                |> List.map
                    (\i ->
                        let
                            x =
                                3 + toFloat i * 0.5
                        in
                        ( x, 32 - 20 / (e ^ ((x - 17) / 3.2) + 1) )
                    )
                |> List.indexedMap
                    (\i ( x, y ) ->
                        (if i == 0 then
                            "M"

                         else
                            "L"
                        )
                            ++ Graphics.Svg.num x
                            ++ " "
                            ++ Graphics.Svg.num y
                    )
                |> String.join " "
    in
    Svg.svg
        [ SA.viewBox "0 0 34 44"
        , SA.width "34"
        , SA.height "44"
        , SA.fill "none"
        , SA.stroke "currentColor"
        , SA.style "display:block"
        ]
        [ Svg.g [ SA.class "wave" ]
            [ Svg.path [ SA.d "M3 32 H31", SA.strokeWidth "1", SA.style "opacity:.35" ] []
            , Svg.path [ SA.d smooth, SA.strokeWidth "1.8", SA.strokeLinejoin "round", SA.strokeLinecap "round" ] []
            ]
        , Svg.g [ SA.class "spike" ]
            [ Svg.path [ SA.d "M3 32 H31", SA.strokeWidth "1", SA.style "opacity:.35" ] []
            , Svg.path [ SA.d "M3 12 H17 V32 H31", SA.strokeWidth "2", SA.strokeLinejoin "miter" ] []
            ]
        ]



-- MAIN


main : Program Flags Model Msg
main =
    Browser.element
        { init = init
        , view = view
        , update = update
        , subscriptions = subscriptions
        }
