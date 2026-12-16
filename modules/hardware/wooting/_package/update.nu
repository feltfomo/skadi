# pins the newest wooting background service in release.json. the old pin stays until the versioned
# download and its hash both succeed.

const download = "https://api.wooting.io/public/bg-service/download-installer?target=linux"

def fail [why: string] { error make { msg: $"Wooting update failed: ($why)" } }

def main [release: path] {
    let current = (open $release)
    let headers = (^curl -fsSIL --max-time 30 $download | complete)
    if $headers.exit_code != 0 { fail ($headers.stderr | str trim) }
    let filename = (
        $headers.stdout | lines | where {|line| $line =~ '(?i)^content-disposition:' }
        | parse --regex '(?i)filename="?(?<name>[^";\r]+)' | get --optional name | last
    )
    let match = ($filename | default "" | parse --regex '^Wooting\.Background\.Service_(?<version>\d+\.\d+\.\d+)_amd64\.AppImage$')
    if ($match | is-empty) { fail $"unexpected Wooting download filename ($filename)" }
    let version = $match.0.version
    if $current.version == $version {
        print $"Wooting Background Service ($version) is up to date"
        return
    }
    let fetched = (
        ^nix store prefetch-file --json --hash-type sha256 --name $"wooting-bg-service-($version).AppImage" $"($download)&version=($version)"
        | complete
    )
    if $fetched.exit_code != 0 { fail ($fetched.stderr | str trim) }
    let digest = ($fetched.stdout | from json | get --optional hash)
    let valid = (
        ($digest | describe) == "string" and ($digest | str starts-with "sha256-")
        and (try { $digest | str replace "sha256-" "" | decode base64 | bytes length } catch { 0 }) == 32
    )
    if not $valid { fail "nix returned an invalid SHA-256 hash" }
    let temporary = (mktemp --tmpdir-path ($release | path dirname))
    ({ version: $version, hash: $digest } | to json --indent 2) + "\n" | save --force --raw $temporary
    mv --force $temporary $release
    print $"Updated Wooting Background Service from ($current.version) to ($version)"
}
