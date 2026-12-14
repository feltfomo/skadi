# team-up WORKSPACE: brings an enishi workspace's agents back after a shutdown and shows each of its seats, and
# each of its agents in no seat, in a rex pane and tab named after it, in the rex session the user's app shows. it
# asks enishi every time, so a rotation, a new agent or a new seat needs no change here, and a pane that's already
# open is left alone.

if [ "$#" -ne 1 ]; then
  echo "usage: team-up WORKSPACE" >&2
  exit 2
fi
workspace_name=$1

workspace=$(enishi workspace list 2>/dev/null | sed -nE "s/.* id=([^ ]+) name=${workspace_name}\$/\\1/p")
if [ -z "$workspace" ]; then
  echo "team-up: enishi has no workspace named ${workspace_name}" >&2
  exit 1
fi

# brings back this workspace's agents a shutdown or a sleep interrupted, each in its own session, folder, role,
# model and seat, and leaves every other workspace's as they are. enishi prints each revived agent as a line of its
# own, so only their count is worth saying.
revived=$(enishi agent revive --workspace "$workspace_name" 2>/dev/null | grep -c '^agents:' || true)
echo "team-up: ${revived} agent(s) revived"

# the session the user's app shows is the one with a block a client owns: `rex block ls` ends each line with the
# owning client, or `-` for none. with no app showing one, the panes go in a session of the workspace's name, made if
# it isn't there.
shown_session() {
  rex ls | awk 'NR > 1 { print $1 }' | while read -r session; do
    if rex block ls -s "$session" 2>/dev/null | awk 'NR > 1 && $NF != "-" { found = 1 } END { exit !found }'; then
      echo "$session"
      break
    fi
  done
}
session=$(shown_session)
if [ -z "$session" ]; then
  session=$workspace_name
  if ! rex ls | awk 'NR > 1 { print $1 }' | grep -qx "$session"; then
    rex new "$session" >/dev/null
  fi
fi

# what owns a labelled pane's terminal now: rex restores panes and their labels after a reboot, with only a shell in
# them, so a label alone doesn't mean an agent is attached there.
pane_owner() {
  rex block call -s "$session" -b "$1" title '{}' 2>/dev/null | sed -nE 's/.*"owner":\{[^}]*"name":"([^"]*)".*/\1/p'
}

opened=0
# a seat's pane follows the seat from occupant to occupant, through a sleep and a revive too, so an `enishi` in it is
# already right. each line is a label, then what `enishi attach` takes.
while read -r label target; do
  [ -n "$label" ] || continue
  if rex block inspect -s "$session" "$label" >/dev/null 2>&1; then
    owner=$(pane_owner "$label")
    case "$owner" in
      *enishi*)
        echo "${label}: already attached"
        ;;
      fish | bash | zsh | sh | nu | .nu-wrapped)
        # a restored pane at its prompt: attach there, so the user's layout stays as it was.
        rex send -s "$session" -b "$label" "enishi attach ${target}"
        rex send-key -s "$session" -b "$label" enter
        echo "${label}: attached in its pane (${target})"
        opened=$((opened + 1))
        ;;
      *)
        echo "${label}: its pane runs ${owner:-something else}, so it's left alone; attach with: enishi attach ${target}" >&2
        ;;
    esac
    continue
  fi
  # word splitting is wanted here: a seat's target is two words, `--seat` and the seat
  # shellcheck disable=SC2086
  rex run -s "$session" --focus=false --label "$label" -- enishi attach $target >/dev/null
  # `--label` names the pane, and the tab it opened in is the one `rex window ls` lists last
  window=$(rex window ls -s "$session" -q | tail -n 1)
  [ -n "$window" ] && rex window rename -s "$session" "$window" "$label" >/dev/null
  echo "${label}: opened (${target})"
  opened=$((opened + 1))
done < <(
  {
    # every seat, an empty one included, labelled `w2-implementer-1` for khion/w2/implementer/1
    enishi seat list --workspace "$workspace" 2>/dev/null |
      sed -nE 's/^seats: .*number=([0-9]+) .*role=([^ ]+) workspace=([^ ]+)$/\3 \2 \1/p' |
      while read -r ws role number; do
        echo "${ws#*/}-${role}-${number} --seat ${ws}/${role}/${number}"
      done
    # an agent in no seat is shown by its name
    enishi agent list --live --workspace "$workspace" 2>/dev/null |
      grep -v ' seat=' |
      sed -nE 's/^agents: .* id=([^ ]+) kind=.* name=([^ ]+)( .*)?$/\2 \1/p'
  }
)

echo "team-up: ${opened} pane(s) opened in rex session ${session}"
