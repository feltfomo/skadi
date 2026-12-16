const values = { Theme: "org.skadi.Reactive", AutoReload: "true" }

def main [] {
    if not (config-home | path join "obs-studio/themes/Reactive.ovt" | path exists) { return }
    let path = (config-home | path join "obs-studio/user.ini")
    let lines = (read-text $path | lines)
    let pairs = ($values | transpose key value | each {|row| $"($row.key)=($row.value)" })
    let start = ($lines | enumerate | where {|row| $row.item =~ '^\[Appearance\][ \t]*\r?$' } | get --optional 0.index)
    if $start == null {
        let kept = ($lines | reverse | skip while {|line| $line == "" } | reverse)
        publish $path (($kept | append "[Appearance]" | append $pairs | str join "\n") + "\n")
        return
    }
    let rest = ($lines | skip ($start + 1))
    let length = ($rest | enumerate | where {|row| $row.item starts-with "[" } | get --optional 0.index | default ($rest | length))
    mut body = ($rest | first $length)
    for row in ($values | transpose key value) {
        let pattern = '^' + $row.key + '[ \t]*='
        let line = $"($row.key)=($row.value)"
        if ($body | any {|item| $item =~ $pattern }) {
            $body = ($body | each {|item| if $item =~ $pattern { $line } else { $item } })
        } else {
            $body = ($body | reverse | skip while {|item| $item == "" } | reverse | append $line)
        }
    }
    let content = ($lines | first ($start + 1) | append $body | append ($rest | skip $length))
    publish $path (($content | str join "\n") + "\n")
}
