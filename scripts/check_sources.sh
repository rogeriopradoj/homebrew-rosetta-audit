#!/bin/bash
# Offline structural check of literal migration_lead calls. Never source the CLI.
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C
catalog=${1:-bin/rosetta-audit}
today=$(date -u +%F)
cutoff=$(date -u -v-90d +%F)
count=0
expired=0
records=$(awk '
    function bad() { print "Invalid migration record at line " NR > "/dev/stderr"; exit 1 }
    $1=="migration_lead" {
        if (NF<6 || $NF!="\\") bad()
        if ($2=="Unverified") {
            if ($3!="none" || $4!="unknown") bad()
        } else if ($2=="Same-product") {
            if ($3!="high" || $4!="core") bad()
        } else if ($2!~/^(Alternative|Web|Built-in)$/ ||
                   $3!~/^(high|medium|low)$/ || $4!="partial") bad()
        reviewed=$5
        if ((getline)<=0 || NF<2 || $NF!="\\") bad()
        if ((getline)<=0) bad()
        if ($NF==";;") NF--
        if (NF<1 || NF>2) bad()
        for (i=1;i<=NF;i++) if ($i!~/^https:\/\/[A-Za-z0-9.-]+\.[A-Za-z]+\/[A-Za-z0-9._#%\/-]+$/) bad()
        print reviewed, $1
    }
' "$catalog")
[[ -n $records ]] || { echo 'Empty migration catalog' >&2; exit 1; }
while read -r reviewed source; do
    if [[ ! $reviewed =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ || $reviewed > $today ]] ||
       [[ $(date -uj -f '%Y-%m-%d' "$reviewed" +%F 2>/dev/null) != "$reviewed" ]]; then
        echo "Invalid review date for $source" >&2
        exit 1
    fi
    if [[ $reviewed < $cutoff ]]; then
        echo "Review overdue: $reviewed $source" >&2
        ((expired+=1))
    fi
    ((count+=1))
done <<< "$records"
printf 'Catalog records=%d overdue=%d (UTC %s)\n' "$count" "$expired" "$today"
((expired == 0))
