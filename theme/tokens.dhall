-- Design tokens compiled to JSON and src/Tokens.elm via `just tokens`.

let Oklch = { l : Double, c : Double, h : Double, a : Double }

let degrees = \(n : Natural) -> Integer/toDouble (Natural/toInteger n)

let mk =
      \(l : Double) ->
      \(c : Double) ->
      \(h : Natural) ->
      \(a : Double) ->
        { l, c, h = degrees h, a } : Oklch

let Mode = { ground : Oklch, ink : Oklch, card : Oklch, acid : Oklch }

let modes =
      { dark =
          { ground = mk 0.14 0.028 265 1.0
          , ink = mk 0.96 0.008 85 1.0
          , card = mk 0.22 0.036 265 1.0
          , acid = mk 0.80 0.132 196 1.0
          } : Mode
      , light =
          { ground = mk 0.968 0.008 85 1.0
          , ink = mk 0.20 0.035 265 1.0
          , card = mk 0.925 0.010 85 1.0
          , acid = mk 0.53 0.105 202 1.0
          } : Mode
      }

let art =
      { canvasBase = mk 0.14 0.028 265 1.0
      , cardInk = mk 0.96 0.008 85 1.0
      , primaryInk = mk 0.62 0.024 265 1.0
      , acidPrimary = mk 0.80 0.132 196 1.0
      , harmonicSecondary = mk 0.73 0.122 198 1.0
      , harmonicTertiary = mk 0.56 0.200 15 1.0
      , onAcid = mk 0.14 0.028 265 1.0
      }

let unit = 4

let space =
      { xs = unit * 2
      , s = unit * 4
      , m = unit * 6
      , l = unit * 8
      , xl = unit * 12
      , xxl = unit * 16
      }

let chrome = { border = 1, hairline = 1 }

in  { modes, art, space, chrome }
