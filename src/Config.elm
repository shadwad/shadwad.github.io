module Config exposing (Copy, Lang(..), avatarHcSrc, avatarSrc, copy)

{-| The page's fixed text in English and Bangla. Names and the email address are
not here: they come from the terminal at build time (SITE\_NAME, SITE\_NAME\_BN,
SITE\_EMAIL), so they never enter the source or the repository.
-}


type Lang
    = En
    | Bn


type alias Copy =
    { greeting : String
    , intro : String
    , namePeriod : String
    , body : String
    , reachOut : String
    , portraitAlt : String
    , hiddenEmailLabel : String
    , copyButton : String
    , copiedButton : String
    , copyAriaLabel : String
    , statusReveal : String
    , statusCopied : String
    , statusManual : String
    , controlsLabel : String
    , modeToLight : String
    , modeToDark : String
    , contrastLabel : String
    , contrastOn : String
    , contrastOff : String
    , switchLangLabel : String
    }


copy : Lang -> Copy
copy lang =
    case lang of
        En ->
            en

        Bn ->
            bn


en : Copy
en =
    { greeting = "Hello, friend."
    , intro = "I’m"
    , namePeriod = "."
    , body = "This nook of the internet is quiet for now. Things will appear slowly, in no particular order."
    , reachOut = "I’d like to hear from you. Write to me."
    , portraitAlt = "Portrait"
    , hiddenEmailLabel = "Email address, shown once you interact with the page"
    , copyButton = "Copy"
    , copiedButton = "Copied"
    , copyAriaLabel = "Copy email address"
    , statusReveal = "Interact with the page to reveal the email address"
    , statusCopied = "Email address copied"
    , statusManual = "Could not copy automatically; the address is selected"
    , controlsLabel = "Display settings"
    , modeToLight = "Excite to light mode"
    , modeToDark = "Relax to dark mode"
    , contrastLabel = "High contrast (black and white)"
    , contrastOn = "High contrast: on"
    , contrastOff = "High contrast: off"
    , switchLangLabel = "বাংলায় পড়ুন"
    }


bn : Copy
bn =
    { greeting = "হ্যালো, বন্ধু।"
    , intro = "আমি"
    , namePeriod = "।"
    , body = "এখানে আপাতত তেমন কিছু নেই। সময়ের সাথে সাথে আরও জিনিস যোগ করার ইচ্ছে আছে।"
    , reachOut = "তোমার খবর জানতে ভালো লাগবে। চিঠি দিয়ো।"
    , portraitAlt = "প্রতিকৃতি"
    , hiddenEmailLabel = "পৃষ্ঠায় সাড়া দিলে ইমেইল ঠিকানা দেখা যাবে"
    , copyButton = "কপি"
    , copiedButton = "কপি হলো"
    , copyAriaLabel = "ইমেইল ঠিকানা কপি করো"
    , statusReveal = "ইমেইল ঠিকানা দেখতে পৃষ্ঠায় সাড়া দাও"
    , statusCopied = "ইমেইল ঠিকানা কপি হয়েছে"
    , statusManual = "স্বয়ংক্রিয়ভাবে কপি করা যায়নি; ঠিকানাটি নির্বাচন করা আছে"
    , controlsLabel = "প্রদর্শন সেটিংস"
    , modeToLight = "দিনের আলোয় যাও"
    , modeToDark = "রাতের আঁধারে ফেরো"
    , contrastLabel = "উচ্চ কনট্রাস্ট (সাদাকালো)"
    , contrastOn = "উচ্চ কনট্রাস্ট: চালু"
    , contrastOff = "উচ্চ কনট্রাস্ট: বন্ধ"
    , switchLangLabel = "Read in English"
    }


avatarSrc : String
avatarSrc =
    "avatar.webp"


avatarHcSrc : String
avatarHcSrc =
    "avatar-hc.webp"
