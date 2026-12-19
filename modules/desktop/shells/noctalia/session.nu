# starts noctalia for one profile. `migrate` merges the old per-compositor histories once, under the
# wrapper's lock. `start` drops saved settings skadi declares, then runs noctalia in place.

def write_atomic [path: path, contents: string] {
    let temporary = (mktemp --tmpdir-path ($path | path dirname))
    $contents | save --force --raw $temporary
    ^sync $temporary
    mv --force $temporary $path
}

def nanoseconds [] { ^date +%s%N | str trim }

def modified [path: path] { ^stat -c %.9Y $path | str trim | into float }

def is-type [value: any, kind: string] { ($value | describe) starts-with $kind }

# a history file's provider records, or none when they don't have the expected shape.
def load_history [path: path, filename: string] {
    let data = (try { open --raw $path | from json } catch { null })
    let valid = (
        (is-type $data "record") and ($data | values | all {|records|
            if $filename == "recently_used.json" {
                (is-type $records "list") and ($records | all {|item| is-type $item "string" })
            } else {
                (is-type $records "record") and ($records | values | all {|count| (is-type $count "int") and $count >= 0 })
            }
        })
    )
    if not $valid {
        print --stderr $"Noctalia history retained in backup but skipped: ($path)"
        return {}
    }
    $data
}

def merge_recent [merged: record, records: record] {
    $records | transpose provider items | reduce --fold $merged {|row, acc|
        let recent = ($acc | get --optional $row.provider | default [])
        let added = ($row.items | where {|item| $item not-in $recent } | uniq)
        $acc | upsert $row.provider ($recent | append $added | first 20)
    }
}

# profiles may hold copies of one history, and summing them would double-count.
def merge_counts [merged: record, records: record] {
    $records | transpose provider counts | reduce --fold $merged {|row, acc|
        let current = ($acc | get --optional $row.provider | default {})
        let counts = ($row.counts | transpose item count | reduce --fold $current {|entry, counts|
            $counts | upsert $entry.item ([($counts | get --optional $entry.item | default 0) $entry.count] | math max)
        })
        $acc | upsert $row.provider $counts
    }
}

def "main migrate" [state: path] {
    let shared = ($state | path join "noctalia")
    let marker = ($shared | path join ".shared-history")
    if ($marker | path exists) { return }
    let sources = {
        hyprland: ($shared | path join "profiles/hyprland/noctalia")
        mangowm: ($shared | path join "profiles/mangowm/noctalia")
        shared: $shared
    }
    let archive = ($shared | path join "history-backups" (nanoseconds))
    ^mkdir -p -m 700 ($archive | path dirname)
    ^mkdir -m 700 $archive
    for filename in ["recently_used.json" "usage_counts.json"] {
        let found = ($sources | transpose name directory | each {|source|
            let path = ($source.directory | path join $filename)
            if not ($path | path exists) { return null }
            ^mkdir -p -m 700 ($archive | path join $source.name)
            ^cp -p $path ($archive | path join $source.name $filename)
            $path
        } | compact)
        let merged = ($found | sort-by --reverse {|path| modified $path } | reduce --fold {} {|path, merged|
            let records = (load_history $path $filename)
            if $filename == "recently_used.json" { merge_recent $merged $records } else { merge_counts $merged $records }
        })
        if ($merged | is-not-empty) {
            write_atomic ($shared | path join $filename) (($merged | to json --indent 2) + "\n")
        }
    }
    let candidates = ($sources | values | each {|directory|
        let clipboard = ($directory | path join "clipboard")
        let manifests = (["index.json" "index.enc"] | each {|name| $clipboard | path join $name }
            | where {|path| ($path | path type) == "file" and (ls $path | get 0.size) > 0b })
        if ($manifests | is-empty) or ($clipboard | path join "entries" | path type) != "dir" { return null }
        { modified: ($manifests | each {|path| modified $path } | math max), clipboard: $clipboard }
    } | compact)
    if ($candidates | is-not-empty) {
        let newest = ($candidates | sort-by modified | last | get clipboard)
        let destination = ($shared | path join "clipboard")
        if $newest != $destination {
            # an encrypted index and its payloads must move as one store.
            let staging = (mktemp --directory --tmpdir-path $shared)
            ^cp -a $newest ($staging | path join "clipboard")
            if ($destination | path exists) { mv $destination ($archive | path join "clipboard") }
            mv ($staging | path join "clipboard") $destination
            rm $staging
        }
    }
    write_atomic $marker "shared launcher and clipboard history\n"
}

# skadi's declaration wins: a saved value survives only where skadi declares nothing, so a change
# made in noctalia's settings window to a declared setting lasts until the next login.
def drop_declared [overrides: record, defaults: record] {
    $overrides | columns | reduce --fold $overrides {|key, kept|
        if $key not-in ($defaults | columns) { return $kept }
        let override = ($kept | get $key)
        let default = ($defaults | get $key)
        if (is-type $override "record") and (is-type $default "record") {
            let inner = (drop_declared $override $default)
            if ($inner | is-empty) { $kept | reject $key } else { $kept | upsert $key $inner }
        } else {
            $kept | reject $key
        }
    }
}

def plugin_disabled [widget: record, enabled: list] {
    let kind = ($widget | get --optional type | default "")
    ($kind | str contains "/") and (($kind | split row ":" | first) not-in $enabled)
}

def remove_disabled_widgets [settings: record, defaults: record] {
    let enabled = ($settings | get --optional plugins.enabled | default $defaults.plugins.enabled)
    let widgets = ($settings | get --optional widget | default {})
    let disabled = ($widgets | transpose name widget | where {|row| plugin_disabled $row.widget $enabled } | get name)
    mut settings = $settings
    if "widget" in ($settings | columns) {
        $settings = ($settings | update widget ($widgets | reject ...$disabled))
    }
    if "bar" in ($settings | columns) {
        $settings = ($settings | update bar {|row| $row.bar | items {|name, bar|
            let kept = (["start" "center" "end"] | where {|position| $position in ($bar | columns) }
                | reduce --fold $bar {|position, bar| $bar | update $position ($bar | get $position | where {|name| $name not-in $disabled }) })
            { $name: $kept }
        } | reduce --fold {} {|it, acc| $acc | merge $it } })
    }
    let desktop = ($settings | get --optional desktop_widgets)
    if $desktop != null and "widget" in ($desktop | columns) {
        let gone = ($desktop.widget | transpose name widget | where {|row| plugin_disabled $row.widget $enabled } | get name)
        mut desktop = ($desktop | update widget ($desktop.widget | reject ...$gone))
        if "widget_order" in ($desktop | columns) {
            $desktop = ($desktop | update widget_order ($desktop.widget_order | where {|name| $name not-in $gone }))
        }
        $settings = ($settings | update desktop_widgets $desktop)
    }
    $settings
}

def reconcile [path: path, defaults: record] {
    if not ($path | path exists) { return }
    let before = (open --raw $path | into binary)
    let original = ($before | decode utf-8 | from toml)
    let settings = (drop_declared (remove_disabled_widgets $original $defaults) $defaults)
    if $settings == $original { return }
    let backups = ($path | path dirname | path join "settings-backups")
    ^mkdir -p -m 700 $backups
    let backup = ($backups | path join $"settings-(nanoseconds).toml")
    if ($backup | path exists) { error make { msg: $"backup ($backup) already exists" } }
    $before | save --raw $backup
    ^chmod 600 $backup
    # a settings symlink keeps pointing where it did, as noctalia's own writes do.
    let target = ($path | path expand)
    let temporary = (mktemp --tmpdir-path ($target | path dirname))
    $settings | to toml | save --force --raw $temporary
    if (open --raw $path | into binary) != $before {
        rm $temporary
        error make { msg: "Noctalia settings changed during reconciliation; backup retained" }
    }
    mv --force $temporary $target
}

def "main start" [executable: path, baselines: path, profile: string, ...arguments: string] {
    # the baselines hold one file per profile declared in _settings.nix, so they are the list of profiles.
    let baseline = ($baselines | path join $"($profile).toml")
    # linkFarm makes each baseline a symlink, and path type reports a link as "symlink" without following it.
    if ($baseline | path expand | path type) != "file" {
        let profiles = (ls ($baselines | path join "*.toml" | into glob) | get name | path parse | get stem | sort | str join ", ")
        error make { msg: $"unknown profile '($profile)'; choose one of: ($profiles)" }
    }
    let defaults = (open --raw $baseline | from toml)
    let config = ($env.XDG_CONFIG_HOME? | default ($env.HOME | path join ".config"))
    let state = ($env.XDG_STATE_HOME? | default ($env.HOME | path join ".local/state"))
    let profile_state = ($state | path join "noctalia/profiles" $profile)
    $env.NOCTALIA_CONFIG_HOME = ($config | path join "noctalia/profiles" $profile)
    $env.NOCTALIA_STATE_HOME = $state
    $env.NOCTALIA_PROFILE_STATE_HOME = $profile_state
    reconcile ($profile_state | path join "noctalia/settings.toml") $defaults
    exec $executable ...$arguments
}

def main [] {}
