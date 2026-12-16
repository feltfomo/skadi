# writes the packaged kvantum theme from the fallback palette.
def main [kvconfig: path, fallback: path, output: path] {
    let files = (compose-qt (read-palette $fallback $fallback $qt_tokens) $kvconfig)
    mkdir $output
    for name in ["Skadi.svg" "Skadi.kvconfig" "qtct.conf"] {
        $files | get $name | save --raw ($output | path join $name)
    }
}
