#!/bin/bash
# Balanced runs (old new new old old new) of each case, pinned to one core.
# The libraries lib_old and lib_new (R CMD INSTALL of each version) and the
# results are in TT_BENCH_DIR.
B=${TT_BENCH_DIR:-~/project_temp/claude/tidytracks/animate_speed}
SCRIPT_DIR=$(dirname "$0")
OUT=$B/timings.tsv
echo -e "time\tversion\tcase\tframes\tsetup_s\trender_s\tload" > $OUT
for case in ex1 ex3 ex3h12 ex3dev; do  # TT_LAND=medium for medium land
  for v in old new new old old new; do
    load=$(cut -d' ' -f1 /proc/loadavg)
    line=$(taskset -c 2 Rscript $SCRIPT_DIR/bench_render.R $B/lib_$v $v $case 2>/dev/null | tail -1)
    echo -e "$line\t$load" >> $OUT
    sleep 10
  done
done
echo DONE >> $OUT
