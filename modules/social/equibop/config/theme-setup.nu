def main [] {
    let theme = (config-home | path join "equibop/themes/reactive.theme.css")
    if not ($theme | path exists) { return }
    let path = (config-home | path join "equibop/settings/settings.json")
    let text = (read-text $path)
    let enabled = if ($text | is-empty) { [] } else { $text | from json | get --optional enabledThemes | default [] }
    if ($enabled | describe | str starts-with "list") == false {
        error make { msg: $"expected enabledThemes to be a list of names in ($path)" }
    }
    let name = ($theme | path basename)
    if $name not-in $enabled {
        json-preferences $path { enabledThemes: ($enabled | append $name) }
    }
}
