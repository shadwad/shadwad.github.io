module Config exposing (avatarHcSrc, avatarSrc, body, greeting, intro, reachOut)

{-| The page's fixed text. The name and the email address are not here: they come
from the terminal at build time (SITE\_NAME, SITE\_EMAIL), so they never enter
the source or the repository.
-}


greeting : String
greeting =
    "Hello, friend."


intro : String
intro =
    "I’m"


body : String
body =
    "This nook of the internet is quiet for now. Things will appear slowly, in no particular order."


reachOut : String
reachOut =
    "I’d like to hear from you. Write to me."


avatarSrc : String
avatarSrc =
    "avatar.webp"


avatarHcSrc : String
avatarHcSrc =
    "avatar-hc.webp"
