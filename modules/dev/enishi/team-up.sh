# team-up WORKSPACE: brings an enishi workspace's agents back after a shutdown and shows each one in a rex pane
# named after it, in a rex session of the workspace's name. it asks enishi who's live every time, so a rotation or
# a new agent needs no change here, and an agent whose pane is already open is left alone.

if [ "$#" -ne 1 ]; then
  echo "usage: team-up WORKSPACE" >&2
  exit 2
fi
workspace_name=$1

# enishi warns on stderr about each machine it can't reach, such as a laptop that's off. that isn't this script's
# news, so only other lines get through.
unwarned() {
  grep -v 'is offline: ssh' || true
}

workspace=$(enishi workspace list 2>/dev/null | sed -nE "s/.* id=([^ ]+) name=${workspace_name}\$/\\1/p")
if [ -z "$workspace" ]; then
  echo "team-up: enishi has no workspace named ${workspace_name}" >&2
  exit 1
fi

# brings back every agent a shutdown interrupted, in its own session, folder, role and model. enishi prints each
# revived agent as a line of its own, so only their count is worth saying.
revived=$(enishi agent revive 2>/dev/null | grep -c '^agents:' || true)
echo "team-up: ${revived} agent(s) revived"

if ! rex ls | awk 'NR > 1 { print $1 }' | grep -qx "$workspace_name"; then
  rex new "$workspace_name" >/dev/null
fi

# what owns a labelled pane's terminal now: rex restores panes and their labels after a reboot, with only a shell in
# them, so a label alone doesn't mean an agent is attached there.
pane_owner() {
  rex block call -b "$1" title '{}' 2>/dev/null | sed -nE 's/.*"owner":\{[^}]*"name":"([^"]*)".*/\1/p'
}

opened=0
# each live agent's line holds its id before `kind=` and its name as one word after it, and an agent in a seat
# carries `seat={"number":N,"role":"ROLE","workspace":"WS"}`.
while read -r id name target; do
  [ -n "$id" ] || continue
  # an agent in a seat is attached by its seat, so its pane follows the seat through a rotation
  [ -n "$target" ] || target=$id
  if rex block inspect "$name" >/dev/null 2>&1; then
    owner=$(pane_owner "$name")
    case "$owner" in
      *enishi*)
        echo "${name}: already attached"
        ;;
      fish | bash | zsh | sh | nu | .nu-wrapped)
        # a restored pane at its prompt: attach there, so the user's layout stays as it was.
        rex send -b "$name" "enishi attach ${target}"
        rex send-key -b "$name" enter
        echo "${name}: attached in its pane (${target})"
        opened=$((opened + 1))
        ;;
      *)
        echo "${name}: its pane runs ${owner:-something else}, so it's left alone; attach with: enishi attach ${target}" >&2
        ;;
    esac
    continue
  fi
  # word splitting is wanted here: a seat's target is two words, `--seat` and the seat
  # shellcheck disable=SC2086
  rex run -s "$workspace_name" --focus=false --label "$name" -- enishi attach $target >/dev/null
  echo "${name}: opened (${target})"
  opened=$((opened + 1))
done < <(
  enishi agent list --live --workspace "$workspace" 2>/dev/null |
    sed -nE \
      -e 's/.* id=([^ ]+) kind=.* name=([^ ]+) .*seat=\{"number":([0-9]+),"role":"([^"]+)","workspace":"([^"]+)"\}.*/\1 \2 --seat \5\/\4\/\3/p;t' \
      -e 's/.* id=([^ ]+) kind=.* name=([^ ]+)( .*)?$/\1 \2/p'
)

echo "team-up: ${opened} pane(s) opened in rex session ${workspace_name}"
