# Grouping tracks, and the order of the results

Functions that return one result per track (the `track_*` functions,
[`ctmm_tt_fit()`](https://evolecolgroup.github.io/tidytracks/dev/reference/ctmm_tt_fit.md),
and the `hr_tt_*` functions when `x` is not grouped) return the tracks
in the order of the metadata (see
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md)),
which is the order in which the tracks were read, rather than sorted by
track id. The `hr_tt_*` functions also accept groups set by the user
(with
[`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html)
or
[`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)),
and then return one result per group, in the order of the groups.

## Order of the results

If `x` is not grouped, the results are in the order of the tracks in the
metadata (see
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md)).
If `x` is grouped by the user (with
[`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html)
or
[`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)),
they are in the order of the groups, as given by
[`dplyr::group_keys()`](https://dplyr.tidyverse.org/reference/group_data.html):
sorted by the grouping variables, i.e. alphabetically for characters, by
level for factors, and in increasing order for numbers. This applies
even when `x` is grouped by its track id column, which gives the same
groups as no grouping: the tracks are then sorted by track id, rather
than in the order of the metadata. To keep the order of the metadata, do
not group by track id, or reorder the results afterwards (e.g. with
[`dplyr::arrange()`](https://dplyr.tidyverse.org/reference/arrange.html)
or by joining them to the metadata). Per-group arguments (e.g. a
bandwidth per group) are matched to the groups in the same order.

The `track_*` functions ignore any grouping: they always return one
value per track, in the order of the metadata.
[`ctmm_tt_fit()`](https://evolecolgroup.github.io/tidytracks/dev/reference/ctmm_tt_fit.md)
accepts `x` grouped by its track id column only, and drops that
grouping, so it also returns the tracks in the order of the metadata. A
tibble of UDs grouped by the user (e.g. for
[`hr_tt_ud_sum()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_sum.md)
or
[`hr_tt_akde_pop()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_akde_pop.md))
gives one result per group, in the order of its groups, as
[`dplyr::group_modify()`](https://dplyr.tidyverse.org/reference/group_map.html)
does.

## Examples

``` r
example_proj <- sf::st_transform(example_tt, "+proj=laea +lon_0=-1 +lat_0=0")
# put the tracks of the metadata in the reverse order of their ids
example_rev <- move2::mt_set_track_data(
  example_proj,
  show_meta(example_proj)[3:1, ]
)
show_meta(example_rev)$track_id
#> [1] c b a
#> Levels: a b c
# not grouped: the tracks are in the order of the metadata
hr_tt_mcp(example_rev, levels = 0.95)$track_id
#> [1] c b a
#> Levels: a b c
# grouped by track id: the same groups, sorted by track id
library(dplyr)
example_rev %>%
  group_by(track_id) %>%
  hr_tt_mcp(levels = 0.95) %>%
  pull(track_id)
#> [1] a b c
#> Levels: a b c
```
