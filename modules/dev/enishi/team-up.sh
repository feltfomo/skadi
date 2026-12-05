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
# each live agent's line holds its id before `kind=` and its name before `parent=` or `session_id=`.
while read -r id name; do
  [ -n "$id" ] || continue
  if rex block inspect "$name" >/dev/null 2>&1; then
    owner=$(pane_owner "$name")
    case "$owner" in
      *enishi*)
        echo "${name}: already attached"
        ;;
      fish | bash | zsh | sh | nu | .nu-wrapped)
        # a restored pane at its prompt: attach there, so the user's layout stays as it was.
        rex send -b "$name" "enishi attach ${id}"
        rex send-key -b "$name" enter
        echo "${name}: attached in its pane (${id})"
        opened=$((opened + 1))
        ;;
      *)
        echo "${name}: its pane runs ${owner:-something else}, so it's left alone; attach with: enishi attach ${id}" >&2
        ;;
    esac
    continue
  fi
  rex run -s "$workspace_name" --focus=false --label "$name" -- enishi attach "$id" >/dev/null
  echo "${name}: opened (${id})"
  opened=$((opened + 1))
done < <(
  enishi agent list --live --workspace "$workspace" 2>/dev/null |
    sed -nE 's/.* id=([^ ]+) kind=.* name=([^ ]+) (parent|session_id)=.*/\1 \2/p'
)

echo "team-up: ${opened} pane(s) opened in rex session ${workspace_name}"
