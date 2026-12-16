const preferences = {
    "toolkit.legacyUserProfileCustomizations.stylesheets": true
    "zen.widget.linux.transparency": true
}

# profiles.ini as one record per [Profile*] section.
def profiles [ini: path] {
    open --raw $ini | lines | reduce --fold { section: null, profiles: [] } {|line, state|
        let header = ($line | parse --regex '^\[(?<name>[^\]]+)\]\s*$')
        if ($header | is-not-empty) {
            let name = $header.0.name
            let profiles = if ($name starts-with "Profile") { $state.profiles | append {} } else { $state.profiles }
            { section: $name, profiles: $profiles }
        } else if ($state.section != null and ($state.section starts-with "Profile")) {
            let pair = ($line | parse --regex '^\s*(?<key>[^=;#]+?)\s*=\s*(?<value>.*?)\s*$')
            if ($pair | is-empty) { $state } else {
                let last = ($state.profiles | length) - 1
                let entry = ($state.profiles | last | upsert $pair.0.key $pair.0.value)
                { section: $state.section, profiles: ($state.profiles | update $last $entry) }
            }
        } else { $state }
    } | get profiles
}

def main [] {
    let theme = (config-home | path join "zen/theme")
    let sheets = ["userChrome.css" "userContent.css"]
    if not ($sheets | append "palette.css" | all {|name| $theme | path join $name | path exists }) {
        return
    }
    for root in ([(config-home | path join "zen") (home | path join ".zen")] | uniq) {
        let ini = ($root | path join "profiles.ini")
        if not ($ini | path exists) { continue }
        for entry in (profiles $ini) {
            if ($entry | get --optional IsRelative | default "1") != "1" {
                error make { msg: $"expected a home-relative zen profile in ($root)" }
            }
            let profile = ($root | path join $entry.Path | path expand)
            if not ($profile starts-with ((home | path expand) + "/")) or ($profile | path type) != "dir" {
                error make { msg: $"invalid zen profile directory ($profile)" }
            }
            for name in $sheets {
                css-import ($profile | path join "chrome" $name) ($theme | path join $name)
            }
            let path = ($profile | path join "user.js")
            let patterns = ($preferences | columns | each {|key| '^\s*user_pref\(\s*"' + ($key | str replace --all '.' '\.') + '"\s*,' })
            let kept = (read-text $path | lines | where {|line| not ($patterns | any {|pattern| $line =~ $pattern }) })
            let added = ($preferences | transpose key value | each {|row| 'user_pref("' + $row.key + '", ' + ($row.value | to json) + ');' })
            publish $path (($kept | append $added | str join "\n") + "\n")
        }
    }
}
