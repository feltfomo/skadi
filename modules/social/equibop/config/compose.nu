# bundles system24 and midnight into one equibop theme, with every remote asset embedded so the
# theme loads nothing at runtime.

def data_uri [path: path, mime: string] {
    $"data:($mime);base64,(open --raw $path | encode base64)"
}

# a text file with its line endings made \n, as upstream's licence uses \r\n.
def text [path: path] {
    open --raw $path | into binary | decode utf-8 | str replace --all "\r\n" "\n" | str replace --all "\r" "\n"
}

def without_imports [text: string, expected: int] {
    let pattern = '(?m)^@import url\([^\n]+\);\n'
    let found = ($text | parse --regex $pattern | length)
    if $found != $expected {
        error make { msg: $"expected ($expected) upstream imports, found ($found)" }
    }
    $text | str replace --all --regex $pattern ""
}

def occurrences [text: string, needle: string] { ($text | split row $needle | length) - 1 }

# fonts is a json list of { weight, style, path }.
def main [
    --system24: path
    --midnight: path
    --font-license: path
    --fonts: string
    --palette: path
    --overrides: path
    --output: path
] {
    mut midnight_css = (without_imports (text ($midnight | path join "build/midnight.css")) 1)
    mut system24_css = (without_imports (text ($system24 | path join "build/system24.css")) 2)
    let assets = [
        [url path mime];
        ["https://refact0r.github.io/midnight-discord/assets/Font_Awesome_5_solid_moon.svg" ($midnight | path join "assets/Font_Awesome_5_solid_moon.svg") "image/svg+xml"]
        ["https://refact0r.github.io/system24/assets/asciid.woff" ($system24 | path join "assets/asciid.woff") "font/woff"]
        ["https://raw.githubusercontent.com/refact0r/system24/refs/heads/main/assets/cats.gif" ($system24 | path join "assets/cats.gif") "image/gif"]
    ]
    for asset in $assets {
        if (occurrences $midnight_css $asset.url) + (occurrences $system24_css $asset.url) != 1 {
            error make { msg: $"expected one upstream asset reference for ($asset.url)" }
        }
        let encoded = (data_uri $asset.path $asset.mime)
        $midnight_css = ($midnight_css | str replace --all $asset.url $encoded)
        $system24_css = ($system24_css | str replace --all $asset.url $encoded)
    }
    let faces = ($fonts | from json | each {|font|
        (
            '@font-face { font-family: "DM Mono"; font-weight: ' + ($font.weight | into string)
            + '; font-style: ' + $font.style + '; font-display: swap; src: url("'
            + (data_uri $font.path "font/ttf") + '") format("truetype"); }'
        )
    })
    let notices = ([
        ["System24" ($system24 | path join "LICENSE")]
        ["Midnight" ($midnight | path join "LICENSE")]
        ["DM Mono" $font_license]
    ] | each {|row| $"/* ($row.0)\n(text $row.1 | str trim)\n*/" })
    let header = "/**
 * @name System24 Reactive
 * @description System24 with a wallpaper-derived palette and embedded assets.
 * @author refact0r
 * @version 2.1.0
 * @website https://github.com/refact0r/system24
 */"
    let result = (
        [$header] | append $notices | append $faces
        | append [$midnight_css $system24_css (text $overrides) (text $palette)]
        | str join "\n\n"
    ) + "\n"
    if $result =~ '(?m)^\s*@import\b|url\(\s*[''"]?https?://' {
        error make { msg: "bundled theme still contains a runtime import or remote asset" }
    }
    $result | save --raw $output
}
