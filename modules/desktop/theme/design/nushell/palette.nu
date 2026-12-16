# reads a rendered palette and computes the materials from it, for themes whose toolkit can't mix
# colors itself. the amounts restate scss/skadi/_recipes.scss.

def read-palette [path: path, fallback: path, tokens: list<string>] {
    let palette = (open --raw $path | from json)
    if ($palette | describe | str starts-with "record") == false or ($palette | columns | any {|token| $token not-in $tokens }) {
        error make { msg: $"expected palette tokens: ($tokens | str join ', ')" }
    }
    # roles an older render lacks come from the fallback until the next render.
    let palette = if $path == $fallback { $palette } else { open --raw $fallback | from json | merge $palette }
    for row in ($palette | transpose token value) {
        if ($row.value | describe) != "string" or $row.value !~ '^#[0-9a-fA-F]{6}$' {
            error make { msg: $"invalid palette color ($row.token): ($row.value)" }
        }
    }
    $palette | items {|token, value| { $token: ($value | str lowercase) } } | into record
}

# a half rounds to the even neighbour, as the materials always have.
def round-even [value: float] {
    let floor = ($value | math floor)
    let rest = $value - $floor
    if $rest > 0.5 { $floor + 1 } else if $rest < 0.5 { $floor } else if $floor mod 2 == 0 { $floor } else { $floor + 1 }
}

const digits = "0123456789abcdef"

def hex-byte [value: int] {
    ($digits | str substring ($value // 16)..($value // 16)) + ($digits | str substring ($value mod 16)..($value mod 16))
}

# the colors are validated lowercase #rrggbb by now.
def channels [color: string] {
    $color | str substring 1.. | split chars | chunks 2 | each {|pair|
        ($digits | str index-of $pair.0) * 16 + ($digits | str index-of $pair.1)
    }
}

def mix [base: string, tint: string, amount: float] {
    let pairs = (channels $tint | zip (channels $base))
    "#" + ($pairs | each {|pair| hex-byte (round-even ($pair.0 * $amount + $pair.1 * (1 - $amount))) } | str join)
}

def materials [palette: record] {
    let primary = $palette.primary
    let r = ($palette | merge {
        shell: (mix $palette.surface_container_low $primary 0.08)
        panel: (mix $palette.surface_container $primary 0.06)
        field: (mix $palette.surface_container_high $primary 0.04)
        well: (mix $palette.surface $primary 0.04)
        raised: (mix $palette.surface_container_high $primary 0.06)
        border: (mix $palette.outline_variant $primary 0.35)
        border_strong: (mix $palette.outline_variant $primary 0.65)
        accent_hover: (mix $primary $palette.on_primary 0.12)
        accent_pressed: (mix $primary $palette.on_primary 0.22)
    })
    $r | merge { hover: (mix $r.panel $primary 0.12), pressed: (mix $r.panel $primary 0.22) }
}
