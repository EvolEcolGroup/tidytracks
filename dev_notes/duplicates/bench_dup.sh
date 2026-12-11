#!/bin/bash
# balanced runs (A B B A A B) of mt_unique() and event_flag_duplicates(),
# one call per process, pinned to one P-core
set -u
dir=$(dirname "$0")
out="$dir/bench_results.tsv"
export TT_LIB=${TT_LIB:-$HOME/project_temp/claude/tidytracks/lib}
export TMPDIR=${TMPDIR:-/tmp}
export OMP_NUM_THREADS=1
echo -e "impl\tevents\tp_dup\tcriterion\telapsed\tn_flagged\tchecksum" > "$out"
echo "# start $(date -Is) $(hostname) load: $(uptime | sed 's/.*average: //')" >> "$out"
for size in "10 1000" "10 10000" "100 10000"; do
  for p in 0.01 0.10; do
    for crit in subsets first; do
      echo "# $size $p $crit load: $(uptime | sed 's/.*average: //')" >> "$out"
      for impl in mt tt tt mt mt tt; do
        taskset -c 2 Rscript "$dir/bench_dup.R" $impl $size $p $crit >> "$out"
        sleep 2
      done
    done
  done
done
echo "# end $(date -Is) load: $(uptime | sed 's/.*average: //')" >> "$out"
