port module CssBuild exposing (main)

{-| Build-time worker that emits the static stylesheets for index.html and
404.html. Executed once during `just build` / `just check`; never shipped to
the browser.
-}

import Json.Encode as E
import Styles


port emit : E.Value -> Cmd msg


init : () -> ( (), Cmd msg )
init _ =
    ( ()
    , emit
        (E.object
            [ ( "index", E.string Styles.indexCss )
            , ( "notFound", E.string Styles.notFoundCss )
            ]
        )
    )


main : Program () () ()
main =
    Platform.worker
        { init = init
        , update = \_ model -> ( model, Cmd.none )
        , subscriptions = \_ -> Sub.none
        }
