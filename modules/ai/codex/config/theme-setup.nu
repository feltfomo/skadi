def main [] {
    if not (home | path join ".codex/themes/reactive.tmTheme" | path exists) { return }
    let path = (home | path join ".codex/config.toml")
    let text = (read-text $path)
    let data = if ($text | is-empty) { {} } else { $text | from toml }
    let tui = ($data | get --optional tui | default {} | upsert theme "reactive")
    publish $path ($data | upsert tui $tui | to toml)
}
