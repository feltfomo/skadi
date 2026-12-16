# file helpers for the theme setup scripts. a write is atomic, keeps the file's mode and skips
# a file that wouldn't change.

def home [] { $env.HOME }

def config-home [] { $env.XDG_CONFIG_HOME? | default ($env.HOME | path join ".config") }

def read-text [path: path] {
    if ($path | path type) == "symlink" {
        error make { msg: $"refusing to replace symlink ($path)" }
    }
    if ($path | path exists) { open --raw $path } else { "" }
}

def publish [path: path, content: string] {
    if ($path | path exists) and (open --raw $path) == $content { return }
    if ($path | path type) == "symlink" {
        error make { msg: $"refusing to replace symlink ($path)" }
    }
    let directory = ($path | path dirname)
    mkdir $directory
    let mode = if ($path | path exists) { ^stat -c %a $path | str trim } else { "600" }
    let temporary = (mktemp --tmpdir-path $directory)
    $content | save --force --raw $temporary
    ^chmod $mode $temporary
    ^sync $temporary
    mv --force $temporary $path
}

def json-preferences [path: path, values: record] {
    let text = (read-text $path)
    let data = if ($text | is-empty) { {} } else { $text | from json }
    if ($data | describe | str starts-with "record") == false {
        error make { msg: $"expected an object in ($path)" }
    }
    if ($values | columns | all {|key| ($data | get --optional $key) == ($values | get $key) }) {
        return
    }
    publish $path (($data | merge $values | to json --indent 2) + "\n")
}

def css-import [path: path, source: path] {
    let content = (read-text $path)
    let line = '@import url("file://' + $source + '");'
    if $line in ($content | lines) { return }
    let charset = ($content | parse --regex '^(?<line>@charset\s+"[^"]+";[^\n]*\n)')
    let head = if ($charset | is-empty) { "" } else { $charset.0.line }
    let tail = ($content | str replace $head "")
    publish $path ($head + $line + "\n" + $tail)
}
