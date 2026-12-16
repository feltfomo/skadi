# kvantum's svg, drawn from the materials.

const states = [normal focused pressed toggled disabled]

# a whole float keeps its ".0", as the svg has always written it.
def num [value: any] {
    if ($value | describe) == "float" and ($value | math round) == $value {
        $"($value | into int).0"
    } else {
        $value | into string
    }
}

def el [tag: string, attributes: list, children: string = ""] {
    let rendered = ($attributes | each {|pair| $' ($pair.0)="($pair.1)"' } | str join)
    if $children == "" { $"<($tag)($rendered) />" } else { $"<($tag)($rendered)>($children)</($tag)>" }
}

def group [name: string, children: string] { el g [[id $name]] $children }

def rect [width: any, height: any, fill: string, extra: list = []] {
    el rect ([[width (num $width)] [height (num $height)] [fill $fill]] | append $extra)
}

def stroke [data: string, color: string, width: float = 1.5] {
    el path [[d $data] [fill none] [stroke $color] [stroke-width (num $width)] [stroke-linecap round] [stroke-linejoin round]]
}

# a nine-slice frame. a focus ring adds its inner ink to each edge and corner.
def panel [name: string, fill: string, border: string, radius: int = 3, width: int = 1, inner: string = ""] {
    let inset = ($width | into float) / 2
    let arc = $radius - $inset
    let edges = [
        [top 16 $radius ""]
        [bottom 16 $radius $"translate\(0 ($radius)) scale\(1 -1)"]
        [left 16 $radius "translate(0 16) rotate(-90)"]
        [right 16 $radius $"translate\(($radius) 0) rotate\(90)"]
    ] | each {|edge|
        let ring = if $inner == "" { "" } else { rect 16 1 $inner [[y 1]] }
        group $"($name)-($edge.0)" (el g [[transform $edge.3]] ((rect $edge.1 $edge.2 $fill) + (rect $edge.1 $width $border) + $ring))
    }
    let corners = [
        [topleft ""]
        [topright $"translate\(($radius) 0) scale\(-1 1)"]
        [bottomleft $"translate\(0 ($radius)) scale\(1 -1)"]
        [bottomright $"translate\(($radius) ($radius)) scale\(-1 -1)"]
    ] | each {|corner|
        let ring = if $inner == "" { "" } else {
            let inner_arc = $radius - 1.5
            el path [[fill none] [stroke $inner] [d $"M 1.5 ($radius) A (num $inner_arc) (num $inner_arc) 0 0 1 ($radius) 1.5"] [stroke-width 1] [stroke-linecap butt]]
        }
        let body = (
            (el path [[fill $fill] [d $"M ($radius) 0 A ($radius) ($radius) 0 0 0 0 ($radius) H ($radius) Z"]])
            + (el path [[fill none] [stroke $border] [d $"M (num $inset) ($radius) A (num $arc) (num $arc) 0 0 1 ($radius) (num $inset)"] [stroke-width (num $width)] [stroke-linecap butt]])
            + $ring
        )
        group $"($name)-($corner.0)" (el g [[transform $corner.1]] $body)
    }
    ([(group $name (rect 16 16 $fill))] | append $edges | append $corners | str join)
}

def focus [name: string, outer: string, inner: string, radius: int = 3] {
    panel $name none $outer $radius 2 $inner
}

def indicator [name: string, data: string, color: string, background: string = "none", extra: string = ""] {
    group $name ((rect 16 16 $background [[rx 3]]) + (stroke $data $color) + $extra)
}

def blank [name: string] { group $name (rect 16 16 none) }

def circle [cx: any, cy: any, r: any, fill: string, extra: list = []] {
    el circle ([[cx (num $cx)] [cy (num $cy)] [r (num $r)] [fill $fill]] | append $extra)
}

def two-places [value: float] {
    let scaled = ($value * 100 | math round) / 100
    $scaled | into string --decimals 2
}

def dial [r: record] {
    # kvantum puts the handle centre at 0.3 of the dial width with a 0.2-wide handle, so in this
    # 64 box the face reaches the outer handle edge and the notches use the last tenth.
    # a non-wrapping dial sweeps 300 degrees, from 240 down to -60.
    let notches = (0..10 | each {|step|
        let angle = (240 - $step * 30)
        let x = ($angle | into float | math cos --degrees)
        let y = 0 - ($angle | into float | math sin --degrees)
        stroke $"M (two-places (32 + 27.5 * $x)) (two-places (32 + 27.5 * $y)) L (two-places (32 + 31 * $x)) (two-places (32 + 31 * $y))" $r.border 1.5
    } | str join)
    [
        (group dial ((rect 64 64 none) + (circle 32 32 25.5 $r.field [[stroke $r.border] [stroke-width 1]])))
        (group dial-focus ((rect 64 64 none) + (circle 32 32 25 none [[stroke $r.primary] [stroke-width 2]])))
        (group dial-handle (circle 8 8 7.5 $r.primary [[stroke $r.border] [stroke-width 1]]))
        (group dial-notches ((rect 64 64 none) + $notches))
    ] | str join
}

def check [name: string, fill: string, border: string, mark: any, radio: bool, tristate: bool] {
    let body = if $radio {
        (circle 8 8 6.5 $fill [[stroke $border] [stroke-width 1]]) + (if $mark == null { "" } else { circle 8 8 3 $mark })
    } else {
        let tick = if $mark == null { "" } else {
            stroke (if $tristate { "M 4.5 8 H 11.5" } else { "M 4.5 8 L 7 10.5 L 11.5 5.5" }) $mark 1.8
        }
        (rect 13 13 $fill [[x 1.5] [y 1.5] [rx 3] [stroke $border] [stroke-width 1]]) + $tick
    }
    group $name ((rect 16 16 none) + $body)
}

def fills [r: record, overrides: record] {
    { normal: $r.panel, focused: $r.hover, pressed: $r.pressed, toggled: $r.primary, disabled: $r.panel } | merge $overrides
}

def every [color: string] { $states | each {|state| { $state: $color } } | into record }

def svg [r: record] {
    let selected = { normal: none, focused: $r.hover, pressed: $r.primary, toggled: $r.primary, disabled: none }
    let panels = [
        [button (fills $r {}) 3]
        [toolbutton (fills $r { normal: none }) 3]
        [tab ($selected | merge { normal: $r.panel }) 3]
        [item $selected 3]
        [menuitem ($selected | merge { focused: $r.primary }) 3]
        [field (every $r.field) 3]
        [panel (every $r.panel) 3]
        [header (fills $r { toggled: $r.hover }) 3]
        [card (every $r.panel) 5]
        [popup (every $r.panel) 6]
        [tooltip (every $r.panel) 3]
        [shell (every $r.shell) 3]
        [groove (fills $r { normal: $r.field, toggled: $r.primary }) 3]
        [handle (fills $r { normal: $r.primary, focused: $r.primary, pressed: $r.selected_pressed }) 3]
        [progress (every $r.primary) 3]
        [scrollbar (fills $r { normal: $r.border, focused: $r.strong_border, pressed: $r.primary, toggled: $r.primary }) 3]
    ]
    let quiet = [toolbutton item menuitem shell]
    let framed = ($panels | each {|row|
        let element = $row.0
        let radius = $row.2
        let frames = ($states | each {|state|
            let fill = ($row.1 | get $state)
            mut border = if $element in $quiet { "none" } else { $r.border }
            if $state == "focused" and $element not-in $quiet { $border = $r.strong_border }
            if $state in [pressed toggled] and $fill == $r.primary { $border = $r.primary }
            if $element == "tooltip" { $border = $r.strong_border }
            let border = $border
            ["" "-inactive"] | each {|inactive| panel $"($element)-($state)($inactive)" $fill $border $radius }
        } | flatten)
        # the inner ink ring remains visible when the focused control is selected.
        $frames | append (focus $"($element)-focus" $r.primary $r.on_primary $radius) | str join
    } | str join)
    # the strong default frame already marks the button, and the blank hides kvantum's corner badge.
    let defaults = ((panel button-default none $r.strong_border 3) + (blank button-default-indicator) + (focus focus $r.primary $r.on_primary 2))

    let arrows = { up: "M 4 10 L 8 6 L 12 10", down: "M 4 6 L 8 10 L 12 6", left: "M 10 4 L 6 8 L 10 12", right: "M 6 4 L 10 8 L 6 12" }
    let spin = { plus: "M 4 8 H 12 M 8 4 V 12", minus: "M 4 8 H 12" }
    let symbols = {
        close: "M 5 5 L 11 11 M 11 5 L 5 11"
        maximize: "M 4.5 4.5 H 11.5 V 11.5 H 4.5 Z"
        minimize: "M 4.5 11 H 11.5"
        restore: "M 4 6 H 10 V 12 H 4 Z M 6 4 H 12 V 10"
        shade: "M 4 10 L 8 6 L 12 10"
    }
    let indicators = ($states | each {|state|
        let text = if $state == "disabled" { $r.disabled_text } else { $r.on_surface }
        ["" "-inactive"] | each {|inactive|
            let ink = if $inactive != "" { $r.on_surface_variant } else { $text }
            let directional = ($arrows | transpose direction data | each {|arrow|
                (
                    (indicator $"arrow-($arrow.direction)-($state)($inactive)" $arrow.data (if $state == "toggled" { $r.on_primary } else { $ink }))
                    + (indicator $"menuitem-($arrow.direction)-($state)($inactive)" $arrow.data (if $state in [focused pressed toggled] { $r.on_primary } else { $ink }))
                )
            } | str join)
            # plus and minus spin boxes ask the arrow family for these symbols.
            let spinners = ($spin | transpose symbol data | each {|row|
                indicator $"arrow-($row.symbol)-($state)($inactive)" $row.data (if $state == "toggled" { $r.on_primary } else { $ink })
            } | str join)
            let tree = ([[plus $arrows.right] [minus $arrows.down]] | each {|row|
                # kvantum uses the same hover state on selected and ordinary branches.
                let hover = if $state == "focused" { stroke $row.1 $r.on_primary 0.8 } else { "" }
                indicator $"tree-($row.0)-($state)($inactive)" $row.1 (if $state == "pressed" { $r.on_primary } else { $ink }) none $hover
            } | str join)
            let windows = ($symbols | transpose symbol data | each {|row|
                indicator $"mdi-($row.symbol)-($state)($inactive)" $row.data $ink (if $state == "focused" { $r.hover } else { "none" })
            } | str join)
            let close = (indicator $"tab-close-($state)($inactive)" $symbols.close (if $state == "toggled" { $r.on_primary } else { $ink }) (if $state == "focused" { $r.hover } else { "none" }))
            let grips = (
                (indicator $"sizegrip-($state)($inactive)" "M 5 12 L 12 5 M 9 12 L 12 9" $ink)
                + (indicator $"splitter-($state)($inactive)" "M 8 4 V 5 M 8 8 V 9 M 8 12 V 13" $r.border)
            )
            let checks = (["" "menu-" "item-"] | each {|prefix|
                [checkbox radio] | each {|kind|
                    ["" "checked-" "tristate-"] | each {|check_state|
                        let checked = $check_state != ""
                        # menu and item focused indicators sit on the selected background.
                        let context = $prefix != "" and $state == "focused"
                        let fill = if $context { $r.selected_hover } else if $checked { $r.primary } else { $r.field }
                        let border = if $context { $r.on_primary } else if $checked or $state == "focused" { $r.primary } else { $r.border }
                        let mark = if $checked { $r.on_primary } else { null }
                        check $"($prefix)($kind)-($check_state)($state)($inactive)" $fill $border $mark ($kind == "radio") ($check_state == "tristate-")
                    }
                }
            } | flatten | flatten | str join)
            $directional + $spinners + $tree + $windows + $close + $grips + $checks
        }
    } | flatten | str join)
    let toggled_close = ([[toggledFocused $r.selected_hover] [toggledPressed $r.selected_pressed]] | each {|row|
        ["" "-inactive"] | each {|inactive| indicator $"tab-close-($row.0)($inactive)" $symbols.close $r.on_primary $row.1 }
    } | flatten | str join)
    # scrollbar sliders stay plain; without these kvantum paints its default grip on them.
    let grips = ($states | each {|state| blank $"scrollbar-grip-($state)" } | str join)
    # kvantum stretches <slider interior>-tick-normal over a 5x1 strip, so it's a solid bar, and the
    # -inactive request falls back to it.
    let tick = (group groove-tick-normal (rect 5 1 $r.strong_border))
    let tearoff = ([normal focused] | each {|state|
        indicator $"menuitem-tearoff-($state)" "M 1 8 H 5 M 7 8 H 11 M 13 8 H 15" (if $state == "focused" { $r.on_primary } else { $r.on_surface_variant })
    } | str join)
    let tail = (
        (dial $r)
        + (indicator toolbar-handle "M 6 4 V 12 M 10 4 V 12" $r.border)
        + (indicator toolbar-separator "M 8 2 V 14" $r.border none)
        + (indicator menuitem-separator "M 1 8 H 15" $r.border none)
        + (indicator tab-tear "M 8 1 V 15" $r.border none)
        + $tearoff
    )
    let body = $framed + $defaults + $indicators + $toggled_close + $grips + $tick + $tail
    (el svg [[xmlns "http://www.w3.org/2000/svg"] [width 32] [height 32] [viewBox "0 0 32 32"]] $body) + "\n"
}
