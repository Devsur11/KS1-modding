#!/bin/sh
# Name: Clear KPP crash data
# Author: Kindle modding
# Install in /mnt/us/documents to launch from the scriptlet library.
# No arguments: delete reports. --dry-run: list matches without writing.
# These are stock dmcc/indexer diagnostics, not exclusively KPP crashes.
set -eu

dry_run=0
case "${1:-}" in
    '') [ "$#" -eq 0 ] || exit 2 ;;
    --dry-run) [ "$#" -eq 1 ] || exit 2; dry_run=1 ;;
    *) printf 'Usage: %s [--dry-run]\n' "$0" >&2; exit 2 ;;
esac

count=0
remove_report() {
    report=$1
    # Never follow symlinks, including report sidecar directories.
    [ ! -L "$report" ] || return 0
    [ -f "$report" ] || [ -d "$report" ] || return 0
    if [ "$dry_run" -eq 1 ]; then
        printf 'Would delete: %s\n' "$report"
    else
        # All callers supply an absolute, strictly matched report path.
        if [ -d "$report" ]; then
            rm -rf -- "$report"
        else
            rm -f -- "$report"
        fi
        printf 'Deleted: %s\n' "$report"
    fi
    count=$((count + 1))
}

# Indexer dump names contain only a decimal timestamp after the prefix.
for path in /mnt/us/Indexer_Dump_*.txt; do
    [ -f "$path" ] || continue
    stamp=${path##*/Indexer_Dump_}
    stamp=${stamp%.txt}
    case "$stamp" in ''|*[!0-9]*) continue ;; esac
    remove_report "$path"
done

# /usr/bin/dmcc.sh uses date +%b_%d_%H.%M.%S_%Y for its reports.
# Include generated library sidecars, even if a report was already deleted.
date_pattern='^(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)_[0-9]{2}_[0-9]{2}\.[0-9]{2}\.[0-9]{2}_[0-9]{4}$'
for path in /mnt/us/documents/*.txt /mnt/us/documents/*.tgz /mnt/us/documents/*.sdr; do
    [ -e "$path" ] || continue
    name=${path##*/}
    stem=${name%.*}
    printf '%s\n' "$stem" | grep -Eq "$date_pattern" || continue
    case "$path" in
        *.sdr) [ -d "$path" ] || continue ;;
        *) [ -f "$path" ] || continue ;;
    esac
    remove_report "$path"
done

if [ "$dry_run" -eq 1 ]; then
    printf 'Dry run: %s report files/sidecar folders; nothing deleted.\n' "$count"
else
    printf 'Cleared %s report files/sidecar folders.\n' "$count"
fi
