# reloads ghostty's config over d-bus, then nudges the herdr clients inside it to read the new colors.

def bus [destination: string, object: string, method: string, ...arguments: string] {
    ^timeout 10 gdbus call --session --dest $destination --object-path $object --method $method ...$arguments
    | complete
}

def checked [reply: record] {
    if $reply.exit_code != 0 { error make { msg: ($reply.stderr | str trim) } }
    $reply.stdout
}

# the herdr processes descended from ghostty's process.
def herdr_clients [ghostty: int] {
    let processes = (
        ^ps -u (^id -u | str trim) -o pid=,ppid=,comm= | lines
        | parse --regex '^\s*(?<pid>\d+)\s+(?<parent>\d+)\s+(?<name>.*)$'
        | update pid { into int } | update parent { into int }
    )
    let parents = ($processes | reduce --fold {} {|row, index| $index | insert ($row.pid | into string) $row.parent })
    $processes | where name == "herdr" | get pid | where {|pid|
        mut current = $pid
        mut seen = []
        mut found = false
        while ($current | into string) in $parents and $current not-in $seen {
            $seen = ($seen | append $current)
            let parent = ($parents | get ($current | into string))
            if $parent == $ghostty { $found = true; break }
            $current = $parent
        }
        $found
    }
}

def main [] {
    let owner_reply = (bus org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.GetNameOwner com.mitchellh.ghostty)
    if $owner_reply.exit_code != 0 and ($owner_reply.stderr | str contains "org.freedesktop.DBus.Error.NameHasNoOwner") {
        return
    }
    let owner = (checked $owner_reply | parse --regex '^\(''(?<name>:[0-9]+\.[0-9]+)'',\)\s*$')
    if ($owner | is-empty) { error make { msg: "unexpected ghostty d-bus owner" } }
    let owner = $owner.0.name
    let pid = (
        checked (bus org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.GetConnectionUnixProcessID $owner)
        | parse --regex '^\(uint32 (?<pid>[0-9]+),\)\s*$'
    )
    if ($pid | is-empty) { error make { msg: "unexpected ghostty process id response" } }
    let ghostty = ($pid.0.pid | into int)
    # calling the unique bus name can't start ghostty again after it exits.
    checked (bus $owner /com/mitchellh/ghostty org.gtk.Actions.Activate reload-config "[]" "{}") | ignore
    # herdr 0.9.5 re-queries host colors on SIGWINCH, even without a resize.
    let count = (herdr_clients $ghostty | where {|client| (^kill -WINCH $client | complete).exit_code == 0 } | length)
    print $"Refreshed Ghostty and ($count) Herdr clients"
}
