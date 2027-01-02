#!/bin/bash
# file search: `files.sh list` notes every file in the home folder, `files.sh find WORDS` gives the best few of them
set -euo pipefail
umask 077
list="$XDG_RUNTIME_DIR/rice-files"

if [ "$1" = list ]; then
    new="$(mktemp "$list.XXXXXX")"
    trap 'rm -f "$new"' EXIT
    # nothing hidden, and not what programs fill by themselves
    nice -n 10 find "$HOME" -mindepth 1 -maxdepth 9 \
        \( -name '.*' -o -name node_modules -o -name __pycache__ -o -name venv -o -name target -o -name '*.bak.*' -o -name $'*\n*' \) -prune \
        -o -printf '%y\t%T@\t%P\n' > "$new" 2>/dev/null || true # a folder it may not read
    mv "$new" "$list"
    exit
fi

[ -e "$list" ] || exit 0
# in the environment, so a backslash stays one. every word has to be in the name
wanted="$2" awk -F '\t' '
    BEGIN { many = split(tolower(ENVIRON["wanted"]), words, " ") }
    {
        path = substr($0, length($1) + length($2) + 3)
        name = path
        sub(/.*\//, "", name)
        low = tolower(name)
        for (i = 1; i <= many; i++) if (!index(low, words[i])) next
        at = index(low, words[1])
        rank = at == 1 ? 0 : substr(low, at - 1, 1) ~ /[ _.()-]/ ? 1 : 2
        print rank "\t" $2 "\t" $1 "\t" path
    }' "$list" | sort -t $'\t' -k1,1n -k2,2nr | head -n 5 | cut -f 3- || true # head may stop sort early
