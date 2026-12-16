# publishes the qt theme for the palette the renderer last wrote, or the fallback before its first render.
def main [theme: path] {
    let library = ($theme | path join "lib/skadi-qt-theme")
    let fallback = ($library | path join "fallback.json")
    let rendered = ($env.HOME | path join ".config/qt-theme/palette.json")
    let palette = (read-palette (if ($rendered | path exists) { $rendered } else { $fallback }) $fallback $qt_tokens)
    let files = (compose-qt $palette ($library | path join "Skadi.kvconfig"))
    publish-qt ($env.HOME | path join ".config") ($env.HOME | path join ".local/share") $files
}
