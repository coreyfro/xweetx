#!/bin/bash
# Take private data out of the whole history on GitHub: the home router's and other home devices' hardware addresses and
# XO serial numbers, one log of the XO-4's serial cable as a whole, and the login name of the computer it runs on
# (it becomes "user"). For the owner, on the computer that pushes to GitHub (agent), from inside the xweetx folder:
#
#   bash tools/privacy/rewrite-history.sh
#
# It works on its own fresh copy, checks it, shows what will change and asks before it sends anything. All branches and
# the tag v0.1 are replaced at once or not at all, and only if nobody has pushed meanwhile (then: run it again).
# A backup of the old history stays in ~/xweetx-old-history-DATE.bundle: private, delete it when all is well.
set -euo pipefail

url=${1:-$(git remote get-url origin)}
# the login this checkout pushes with
login=()
if helper=$(git config credential.helper); then login=(-c "credential.helper=$helper"); fi
if key=$(git config core.sshCommand); then login+=(-c "core.sshCommand=$key"); fi
backup=$HOME/xweetx-old-history-$(date +%Y%m%d-%H%M).bundle
tool=https://raw.githubusercontent.com/newren/git-filter-repo/v2.47.0/git-filter-repo
tool_sha=67447413e273fc76809289111748870b6f6072f08b17efe94863a92d810b7d94
# only the makers' halves of the addresses: this file is public too
me=$(id -un)
case $me in root|user|olpc|redacted) echo "Please run this on agent, as yourself."; exit 1;; esac
[[ $me =~ ^[a-z][a-z0-9_-]{4,}$ ]] || { echo "The login name is too short to look for."; exit 1; }
private="($me|(8c:30:66|50:2e:91|58:02:05|2c:cf:67)(:[0-9a-f]{2}){3}|(CSN|SHC|SHF)[0-9][0-9A-F]{7})"

work=$(mktemp -d "${TMPDIR:-/var/tmp}/xweetx-rewrite.XXXXXX")
echo "1. A fresh copy of everything on GitHub, in $work"
git "${login[@]}" clone -q --mirror "$url" "$work/repo"
cd "$work/repo"
git for-each-ref --format='%(objectname) %(refname)' refs/heads refs/tags > "$work/before"
git bundle create -q "$backup" --branches --tags
curl -fsSL -o "$work/git-filter-repo" "$tool"
echo "$tool_sha  $work/git-filter-repo" | sha256sum -c --quiet

everything() { git rev-list --objects "$@" | cut -d' ' -f1 | git cat-file --batch; }
found() { everything --branches --tags | grep -a -c -i -E "$private" || true; }

echo "2. Lines with private data before: $(found)"
cat > "$work/replace" <<LIST
regex:(?i)(8c:30:66|50:2e:91|58:02:05|2c:cf:67)(:[0-9a-f]{2}){3}==>(address removed)
regex:(CSN|SHC|SHF)[0-9][0-9A-F]{7}==>(serial number removed)
regex:(?i)$me==>user
LIST
echo "Corey McGuire <1592183+coreyfro@users.noreply.github.com> <$me@agent.local>" > "$work/names"
# the name also stands in logs that git takes for binary files, so it is replaced in every file, whatever its kind
no_name="import re; blob.data = re.sub(rb'(?i)$me', b'user', blob.data)"
# the log goes completely: git takes it for a binary file, and those are not searched when replacing
python3 "$work/git-filter-repo" --force --invert-paths --path-regex '(^|/)xo4-serial-[^/]*[.]log$' --replace-text "$work/replace" --blob-callback "$no_name" \
    --mailmap "$work/names" --replace-message "$work/replace" \
    --preserve-commit-encoding --preserve-commit-hashes --prune-empty never --prune-degenerate never > "$work/log" 2>&1
left=$(found)
echo "   after: $left"
[ "$left" = 0 ] || { echo "Something is left. Nothing was sent."; exit 1; }

echo "3. What changes in the newest files of each branch (and in the tag):"
git fetch -q "$backup" '+refs/heads/*:refs/old/heads/*' '+refs/tags/*:refs/old/tags/*'
push=()
while read -r old ref; do
    new=$(git rev-parse "$ref")
    [ "$old" = "$new" ] && continue
    same=$(git rev-list --count "refs/old/${ref#refs/}")
    [ "$same" = "$(git rev-list --count "$ref")" ] || { echo "$ref lost commits. Nothing was sent."; exit 1; }
    echo "   ${ref#refs/}: $same commits,$(git diff --shortstat "refs/old/${ref#refs/}" "$ref")"
    push+=("--force-with-lease=$ref:$old" "+$ref:$ref")
done < "$work/before"
[ ${#push[@]} -gt 0 ] || { echo "Nothing to change."; exit 0; }

read -r -p "4. Replace the history on GitHub now? Type yes: " answer
[ "$answer" = yes ] || { echo "Nothing was sent."; exit 0; }
git "${login[@]}" push --atomic "$url" "${push[@]}"
echo "The old history is in $backup"
echo "DONE. Tell Claude: \"history done\"."
