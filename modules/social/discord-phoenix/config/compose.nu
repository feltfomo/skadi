# writes sunbird's theme from the rendered palette. sunbird drops color-mix() values, so every
# color goes out as a finished hex.

const discord_tokens = [
    primary on_primary surface surface_container_low surface_container surface_container_high
    on_surface on_surface_variant outline_variant
]
# sunbird's theme variables and the material each one takes.
const variables = [
    [bg-tertiary well]
    [bg-primary shell]
    [bg-secondary panel]
    [bg-elevated raised]
    [accent-color primary]
    [text-normal on_surface]
    [text-muted on_surface_variant]
    [ui-border-color border]
]
# discord's main and code families, both drawn in the skadi font.
const families = ["gg sans" "gg sans mono"]
const font = "Maple Mono NF"
# scales every corner under 24px, avatars included.
const radius_scale = "0.5"

def main [fallback: path] {
    let rendered = ($env.HOME | path join ".config/discord-phoenix-theme/palette.json")
    let r = (materials (read-palette (if ($rendered | path exists) { $rendered } else { $fallback }) $fallback $discord_tokens))
    let lines = ($variables | each {|row| $"  --($row.0): ($r | get $row.1);\n" } | str join)
    let faces = ($families | each {|family| $"\n@font-face {\n  font-family: \"($family)\";\n  src: local\(\"($font)\");\n}\n" } | str join)
    let theme = $":root {\n($lines)  --radius-scale: ($radius_scale);\n}\n($faces)"
    publish ($env.HOME | path join ".local/share/discord-phoenix/sunbird/themes/reactive.theme.css") $theme
}
