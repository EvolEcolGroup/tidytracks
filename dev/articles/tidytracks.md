# tidytracks

## Tracking data representation in `tidytracks`

`tidytracks` uses tidy tables to represent movement. We refer to such a
table as a **tibble of tracks** (technically, such tables are `move2`
objects from the [move2](https://bartk.gitlab.io/move2/) package).

In a tibble of **tracks**, each row represents an **event**, which is a
time-stamped observation, associated with a location (and, optionally,
extra data such as activity information).

**Events** are grouped into **tracks**. Initially a **track** might be
all the locations from one deployment of a tracking device on an animal.
However, for central place foragers, we might want to split this track
into separate trips away from the central place. In this case, the unit
of tracking (i.e. the new **track**) will become the trip, rather than
the full deployment.

The **metadata** that describes each of these tracks is stored in a
separate table, which is linked to the event table by a
`track_id_column`. This means we do not have to repeat information (such
as the **ring_number** or **sex** of the animal, or the tracking
deployment information) for each **event**. Instead, we store this
track-level information in the **metadata** of the **track**.

## Reading data into a tibble of tracks

In `tidytracks`, we start by reading a table of events (e.g., GPS
locations) from a CSV file or as existing `data.frame` in R.

This table should contain at least the following columns: - one column
which is the `track_id` (i.e. the variable that groups events into a
track, e.g. `bird_id`, `logger_id`, or `deployment_id`) - two columns
representing the `x` and `y` coordinates (e.g. `longitude` and
`latitude`) - a `date-time` column (or separate `date` and `time`
columns)

Additional columns of data will be stored in the **events** table if
they have information that is specific to each event (i.e. the values
are not the same within a given track, e.g. the temperature recorded at
each location), or they will be moved to the **metadata** table if they
are track specific (e.g. sex of the individual, colony coordinates,
breeding status, etc.).

### Example data

This vignette will use an example dataset of GPS tracks from the
Antarctic shag *Leucocarbo bransfieldensis*, a seabird acting as a
central-place forager. This dataset contains 9 tracks with nearly 4,000
locations. Note that these are based on real data, but have been
modified to show the functionality of `tidytracks`. Please do not use
them for any real analyses of shag movement!

We have a single CSV. Each row includes information about the locations
(in this case `lon` and `lat`) and time (in this case, one `date_time`
column). Locations belonging to the same bird’s track are identified by
the same value in the `bird_id` column (in this example, as we only have
one track per bird, the unit of tracking is `bird_id`).

The CSV also contains other columns of information about the tracks
(`sex` and colony coordinates split into `colony_lat` and `colony_lon`).
These are repeated for each event, so they will be moved to the metadata
table when we create the `tidytracks` object.

``` r

library(tidytracks)
library(dplyr)
library(ggplot2)
library(sf)

shags_csv <- system.file(
  "extdata",
  "shags_example.csv",
  package = "tidytracks"
)

shags_tt <- tt_read_data(
  events = shags_csv,
  col_track_id = "bird_id",
  col_coords = c("lon", "lat"),
  col_date_time = "date_time",
  time_zone = "UTC",
  crs = 4326
)
```

By default, `tidytracks` prints out an overview of `move2` objects using
the default [`print()`](https://rdrr.io/r/base/print.html) method from
the `move2` package. If you want a print out which is more in line with
the grammar from `tidytracks`, you can use:

``` r

tidytracks_printing(TRUE)
```

You only need to do this once, and your preference will be remembered in
future sessions. You can always revert back to the original `move2`
implementation with `tidytracks_printing(FALSE)`.

Inspecting the events table, we have:

``` r

shags_tt
#> A <move2> with `track_id_column` "bird_id" and `time_column` "date_time"
#> Containing 9 tracks lasting on average 109052 secs in a
#> Simple feature collection with 3762 features and 3 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -68.26967 ymin: -67.58061 xmax: -67.39642 ymax: -67.0557
#> Geodetic CRS:  WGS 84
#> First 10 features:
#>    bird_id           date_time      speed                    geometry
#> 1    kb_17 2022-01-04 00:09:13 0.06112442 POINT (-68.06908 -67.57072)
#> 2    kb_17 2022-01-04 00:19:07 0.09105526 POINT (-68.06889 -67.57077)
#> 3    kb_17 2022-01-04 00:29:06 0.06175330 POINT (-68.06904 -67.57065)
#> 4    kb_17 2022-01-04 00:39:05 0.04324262 POINT (-68.06894 -67.57073)
#> 5    kb_17 2022-01-04 00:49:04 0.03435565 POINT (-68.06892 -67.57067)
#> 6    kb_17 2022-01-04 00:59:03 0.04847599 POINT (-68.06903 -67.57064)
#> 7    kb_17 2022-01-04 01:09:02 0.04014556 POINT (-68.06888 -67.57059)
#> 8    kb_17 2022-01-04 01:19:01 0.02357237 POINT (-68.06892 -67.57065)
#> 9    kb_17 2022-01-04 01:29:01 0.04011861 POINT (-68.06884 -67.57064)
#> 10   kb_17 2022-01-04 01:39:00 0.02165668 POINT (-68.06892 -67.57069)
#> To see track metadata, use `show_meta()`
```

We can see how each row in the table is an event, in this case a
time-stamped GPS location for a given bird, with the column `date_time`
providing the time and column `geometry` defining the location.
`bird_id` (the designated `track_id_column`) is the identifier that
groups a set of events into a single track.

The rest of the information was moved to the meta data table. We can
inspect the meta data table as follows:

``` r

show_meta(shags_tt)
#>   bird_id colony_lon colony_lat    sex
#> 1   kb_17  -68.06893  -67.57072   male
#> 2   kb_19  -68.06893  -67.57072   male
#> 3   kb_27  -68.06893  -67.57072 female
#> 4   kb_29  -68.06893  -67.57072   male
#> 5   kb_38  -68.06893  -67.57072   male
#> 6   kb_40  -68.06893  -67.57072   male
#> 7   kb_42  -68.06893  -67.57072 female
#> 8   kb_43  -68.06893  -67.57072 female
#> 9   kb_45  -68.06893  -67.57072 female
```

We have a `bird_id` column that links back to the events table, and then
information about the sex of each bird, as well as two columns giving
lon and lat coordinates for the colony location.

Note that `move2` objects don’t have to be ordered by time, but for many
analyses, this is a requirement. We can order the data by time (within
each track) using the
[`tt_order_time()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_order_time.md)
function:

``` r

shags_tt <- shags_tt %>% tt_order_time()
```

Functions that start with `tt_` are specific to tidy tables of tracks
(i.e. `move2` objects), and they operate on the whole object.

## Plotting the data

To visualise the data with the `ggplot2` package, we can use the
[`geom_event_point()`](https://evolecolgroup.github.io/tidytracks/dev/reference/geom_event_point.md)
function to plot the locations of each event. It is good practice to
project data each time we plot it.
[`geom_event_point()`](https://evolecolgroup.github.io/tidytracks/dev/reference/geom_event_point.md)
is compatible with
[`coord_sf()`](https://ggplot2.tidyverse.org/reference/ggsf.html) so we
can add a projection directly into the `ggplot`. All other decorations
of `ggplot2` can be used; in this case, we will also adjust the aspect
ratio within
[`theme()`](https://ggplot2.tidyverse.org/reference/theme.html).

(This projection string is for an Azimuthal Equidistant projection
centred on the colony location, which is appropriate for this small
area.)

``` r

ggplot() +
  geom_event_point(data = shags_tt, aes(color = bird_id)) +
  coord_sf(crs = paste0(
    "+proj=aeqd +lon_0=-68 +lat_0=-67 ",
    "+units=m +datum=WGS84 +no_defs"
  )) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_events-1.png)

We can explore what each individual is doing by plotting the locations
of each individual separately with `facet_wrap`. In this example,
instead of plotting locations as points, we will use
[`geom_event_path()`](https://evolecolgroup.github.io/tidytracks/dev/reference/geom_event_path.md)
to plot the paths between them:

``` r

ggplot() +
  geom_event_path(data = shags_tt, aes(color = bird_id)) +
  facet_wrap(~bird_id) +
  coord_sf(crs = paste0(
    "+proj=aeqd +lon_0=-68 +lat_0=-67 ",
    "+units=m +datum=WGS84 +no_defs"
  )) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/shags_plot_paths-1.png)

We can see that bird `'kb_38'` moved very little (or not at all) during
the tracked period.

## A grammar of movement

As we saw above, `tt_*` functions are specific to and operate on the
whole table of tracks (aka the `move2` object), and return a complete
table of tracks. For example, there are functions to clean the data
using a given algorithm (e.g.
[`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)),
or to split the data into trips for central place foragers
(e.g. [`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)).
We will see those functions in action in a later section.

`event_*` functions, on the other hand, operate on events, and return a
vector of the same length as number of rows in the event table (and thus
can be used in
[`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html)
operations). For example, we can use
[`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md)
to calculate the speed of each event. Note that, technically, the speed
pertains to the segment between two events, but for simplicity we will
refer to it as the speed of the event. For each track,
[`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md)
returns the speed of each segment, padded with a final `NA` so that we
have the same number of rows as the original track.

So, we can add speed to our `shags_tt` object with:

``` r

shags_tt <- shags_tt %>%
  mutate(speed = event_speed(.))
```

Note the use of the `.` place-holder in the brackets of
[`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md)
to pass the whole `move2` object to the function. This is only possible
with a `magrittr` pipe (`%>%`), and not with the base R pipe (`|>`).

We can now visualise the distribution of speeds:

``` r

shags_tt %>%
  ggplot(aes(x = speed)) +
  geom_histogram(bins = 100)
#> Warning: Removed 9 rows containing non-finite outside the scale range
#> (`stat_bin()`).
```

![](tidytracks_files/figure-html/plot_speed-1.png)

Note the message about 9 rows having been dropped; those are the last
events (for which speed is `NA`) of each of the 9 tracks.

When appropriate, functions in `tidytracks` return values with units, to
avoid conversion problems (in this case, meters per minute). Functions
usually have a `units` parameter that allows you to change the units
that are returned (more details about working with units below).

The histogram above suggests that there might be outliers or errors in
the data, as we seem to have a few events with very high speeds. We will
see later how we can clean up the data using McConnell’s algorithm.

Finally, there are `track_*` functions, which operate on the whole
track, and will return a vector of length equal to the number of tracks
in the object. For example,
[`track_duration()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_duration.md)
returns the total duration of each track:

``` r

shags_tt %>%
  track_duration()
#> Units: [d]
#>     kb_17     kb_19     kb_27     kb_29     kb_38     kb_40     kb_42     kb_43 
#> 1.5511921 1.5550579 1.5525463 1.9888426 0.8113657 0.2674421 1.3923264 1.6727894 
#>     kb_45 
#> 0.5680324
```

If we wanted the same estimates in hours rather than days, we would
simply say:

``` r

shags_tt %>%
  track_duration(units = "hours")
#> Units: [h]
#>     kb_17     kb_19     kb_27     kb_29     kb_38     kb_40     kb_42     kb_43 
#> 37.228611 37.321389 37.261111 47.732222 19.472778  6.418611 33.415833 40.146944 
#>     kb_45 
#> 13.632778
```

These `track_` functions can be used to add extra columns to the
metadata containing track statistics such as duration and total distance
covered:

``` r

show_meta(shags_tt) <- show_meta(shags_tt) %>%
  dplyr::mutate(
    duration = track_duration(shags_tt, units = "hours"),
    tot_distance = track_tot_distance(shags_tt, units = "km")
  )
show_meta(shags_tt)
#>   bird_id colony_lon colony_lat    sex      duration    tot_distance
#> 1   kb_17  -68.06893  -67.57072   male 37.228611 [h] 115.461066 [km]
#> 2   kb_19  -68.06893  -67.57072   male 37.321389 [h]  72.972377 [km]
#> 3   kb_27  -68.06893  -67.57072 female 37.261111 [h] 183.789976 [km]
#> 4   kb_29  -68.06893  -67.57072   male 47.732222 [h] 103.902888 [km]
#> 5   kb_38  -68.06893  -67.57072   male 19.472778 [h]   3.638568 [km]
#> 6   kb_40  -68.06893  -67.57072   male  6.418611 [h]  76.289621 [km]
#> 7   kb_42  -68.06893  -67.57072 female 33.415833 [h] 120.043135 [km]
#> 8   kb_43  -68.06893  -67.57072 female 40.146944 [h] 137.069931 [km]
#> 9   kb_45  -68.06893  -67.57072 female 13.632778 [h] 108.570848 [km]
```

This naming convention helps clarifying the scope of a given function,
avoiding ambiguities.

For example,
[`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
will return a logical vector indicating whether events are valid or
whether they should be filtered out using McConnell’s algorithm, whilst
[`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
will return a tibble of tracks with the invalid events removed.

Similarly,
[`event_distance()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_distance.md)
will return a vector of distances between events (a vector of the same
length as the rows of the event column), while `track_distance()` will
return the total (cumulative) distance for each track (and thus a
shorter vector of length equal to the number of tracks in the object).

## Cleaning the data

We can get an overview of the speeds of each step with:

``` r

shags_tt %>%
  summary()
#>     bird_id       date_time                       speed          
#>  kb_43  :1195   Min.   :2022-01-04 00:07:13   Min.   :    0.000  
#>  kb_42  : 991   1st Qu.:2022-12-30 17:43:43   1st Qu.:    1.930  
#>  kb_45  : 404   Median :2022-12-31 03:20:54   Median :    4.596  
#>  kb_19  : 225   Mean   :2022-10-07 17:21:40   Mean   :   64.689  
#>  kb_17  : 223   3rd Qu.:2022-12-31 16:53:21   3rd Qu.:   12.422  
#>  kb_27  : 223   Max.   :2023-01-04 22:18:26   Max.   :15126.727  
#>  (Other): 501                                 NAs    :9          
#>           geometry   
#>  POINT        :3762  
#>  epsg:4326    :   0  
#>  +proj=long...:   0  
#>                      
#>                      
#>                      
#> 
```

Some of those speeds (\>15000 m/minute) seem a bit high. We can check
the units (to make sure we have them right):

``` r

units(shags_tt$speed)
#> $numerator
#> [1] "m"
#> 
#> $denominator
#> [1] "min"
#> 
#> attr(,"class")
#> [1] "symbolic_units"
```

Let’s recalculate them in units that might be more familiar to us.

``` r

shags_tt <- shags_tt %>%
  mutate(speed = set_units(speed, "km/h"))

shags_tt %>%
  summary()
#>     bird_id       date_time                       speed         
#>  kb_43  :1195   Min.   :2022-01-04 00:07:13   Min.   :  0.0000  
#>  kb_42  : 991   1st Qu.:2022-12-30 17:43:43   1st Qu.:  0.1158  
#>  kb_45  : 404   Median :2022-12-31 03:20:54   Median :  0.2758  
#>  kb_19  : 225   Mean   :2022-10-07 17:21:40   Mean   :  3.8813  
#>  kb_17  : 223   3rd Qu.:2022-12-31 16:53:21   3rd Qu.:  0.7453  
#>  kb_27  : 223   Max.   :2023-01-04 22:18:26   Max.   :907.6036  
#>  (Other): 501                                 NAs    :9         
#>           geometry   
#>  POINT        :3762  
#>  epsg:4326    :   0  
#>  +proj=long...:   0  
#>                      
#>                      
#>                      
#> 
```

Hmm, 904 km/h is much faster than typical flight speed for a shag
(European shags usually fly at speeds around 50–65 km/h; see
e.g. Wanless et al. 1997).

Let’s plot the speed of each event:

``` r

ggplot() +
  geom_event_path(
    data = shags_tt,
    aes(color = speed)
  ) +
  facet_wrap(~bird_id) +
  coord_sf(crs = paste0(
    "+proj=aeqd +lon_0=-68 +lat_0=-67 ",
    "+units=m +datum=WGS84 +no_defs"
  )) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_speed_new-1.png)

It looks like there are a few GPS location errors here, resulting in
unrealistic speeds (we can easily see the very fast outlier is at the
end of a track).

We can remove locations characterised by unlikely speeds using the
McConnell’s algorithm (the same used by
[`trip::speedfilter()`](https://trackage.github.io/trip/reference/speedfilter.html)).
Max speed can be set to an appropriate number for the species we are
working with. Shags have been observed flying at 58km/h (Yukihisa et
al. 2016) so we will set the maximum to 60. Note that we can give the
`max_speed` in any units we want, and they will be automatically
converted to the units in the object.

``` r

n_before <- nrow(shags_tt)

shags_tt <- shags_tt %>%
  tt_clean_mcconnell(max_speed = as_units(60, "km/h"))

n_after <- nrow(shags_tt)

n_before - n_after
#> [1] 25
```

Note that
[`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
is “destructive” and will remove the points flagged by the algorithm.
There is also a function
[`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
which flags points without removing them; see its help page for more
details on how to use it.

Here we see that 25 points have been removed. Let us now recompute the
speeds after running the filter (again, in km/h):

``` r

shags_tt <- shags_tt %>%
  mutate(speed = event_speed(., units = as_units("km/h")))
summary(shags_tt$speed)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.     NAs 
#>  0.0000  0.1151  0.2724  2.8374  0.7225 76.5228       9
```

Note again the use of ‘.’ to pass the tibble to
[`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md).

We can see that we have removed some locations with unrealistic speeds.
Note that the McConnell algorithm does not simply remove steps above the
threshold speed, but uses the root mean square speed for previous/next
and 2nd previous to next point, thus allowing for individual steps that
might have a speed just above the threshold if the subsequent point is
not too far away.

Note: because of this, sometimes if there are two consecutive points
with unrealistically high speeds, the algorithm may miss one, this can
be remedied by recalculating speeds and then running the filter again.

`tidytracks` can also use the methods of the suggested package
`move2utils` to choose a maximum speed, detect outliers with data-driven
thresholds, and thin tracks (see the article “Using move2utils with
tidytracks” on the package website).

## Splitting trips

Shags are central place foragers, and so we now want to split each
bird’s track into foraging trips away from and back to the colony. For
this we need to define the colony location, and a buffer around it.
[`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
takes one nest location per track as a point column in the metadata

In `tidytracks`, all locations should be stored as `sfc_POINT`
geometries with a defined coordinate reference system (CRS). Whilst this
is done automatically for location events, location information in the
metadata needs to be converted after reading the file:

``` r

show_meta(shags_tt) <- show_meta(shags_tt) %>%
  mutate(colony_coord = sf_point_col(colony_lon, colony_lat, crs = 4326))
```

Note that we use
[`sf_point_col()`](https://evolecolgroup.github.io/tidytracks/dev/reference/sf_point_col.md)
to create a column of locations in the metadata. If you replace the
metadata with a full `sf` tibble instead, it is stored as a plain table,
with its geometry kept as a column; as that column is named `geometry`
by default, like the locations of the events, it is renamed
`geometry.meta` (with a message), so that the two are not confused.

When defining the trip and completeness buffers for trip splitting, it
is important to consider the resolution and accuracy of your locations,
and the likely movements of your birds.

``` r

shags_tt_split <- shags_tt %>%
  tt_split_trips(
    centre_col = "colony_coord",
    buffer_trip = as_units(3, "km"),
    buffer_complete = as_units(3, "km"),
    complete = TRUE
  )
```

If we now inspect the object, we can see that there is a new column,
`trip_id`, which is also used as the new `track_id_column` in the
`move2` object:

``` r

shags_tt_split
#> A <move2> with `track_id_column` "trip_id" and `time_column` "date_time"
#> Containing 12 tracks lasting on average 15410 secs in a
#> Simple feature collection with 565 features and 3 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -68.23206 ymin: -67.56682 xmax: -67.60288 ymax: -67.28459
#> Geodetic CRS:  WGS 84
#> First 10 features:
#>              date_time             speed      trip_id
#> 1  2022-01-04 10:26:41  8.9664714 [km/h] kb_17_trip_1
#> 2  2022-01-04 10:36:39  0.7707836 [km/h] kb_17_trip_1
#> 3  2022-01-04 10:46:33  5.1435552 [km/h] kb_17_trip_1
#> 4  2022-01-04 10:56:41 11.5193175 [km/h] kb_17_trip_1
#> 5  2022-01-04 11:06:32  2.8492170 [km/h] kb_17_trip_1
#> 6  2022-01-04 11:16:27  1.3453614 [km/h] kb_17_trip_1
#> 7  2022-01-04 11:27:31 11.7768735 [km/h] kb_17_trip_1
#> 8  2022-01-04 11:37:30 64.8821529 [km/h] kb_17_trip_1
#> 9  2022-01-04 11:47:24 68.3477219 [km/h] kb_17_trip_1
#> 10 2022-01-04 11:57:23 15.6500440 [km/h] kb_17_trip_1
#>                       geometry
#> 1  POINT (-68.05746 -67.54373)
#> 2  POINT (-68.03354 -67.53401)
#> 3  POINT (-68.03125 -67.53328)
#> 4  POINT (-68.03423 -67.52557)
#> 5  POINT (-68.02001 -67.50951)
#> 6  POINT (-68.00905 -67.50906)
#> 7   POINT (-68.00369 -67.5082)
#> 8  POINT (-67.98762 -67.49174)
#> 9  POINT (-67.86887 -67.40727)
#> 10 POINT (-67.81108 -67.30776)
#> To see track metadata, use `show_meta()`

unique(shags_tt_split$trip_id)
#>  [1] "kb_17_trip_1" "kb_19_trip_1" "kb_19_trip_2" "kb_27_trip_1" "kb_27_trip_2"
#>  [6] "kb_27_trip_3" "kb_29_trip_2" "kb_42_trip_1" "kb_43_trip_1" "kb_43_trip_2"
#> [11] "kb_43_trip_3" "kb_45_trip_1"
```

Let’s look at the metadata:

``` r

str(show_meta(shags_tt_split))
#> 'data.frame':    12 obs. of  9 variables:
#>  $ bird_id     : Factor w/ 9 levels "kb_17","kb_19",..: 1 2 2 3 3 3 4 7 8 8 ...
#>  $ colony_lon  : num  -68.1 -68.1 -68.1 -68.1 -68.1 ...
#>  $ colony_lat  : num  -67.6 -67.6 -67.6 -67.6 -67.6 ...
#>  $ sex         : chr  "male" "male" "male" "female" ...
#>  $ duration    : Units: [h] Named num  37.2 37.3 37.3 37.3 37.3 ...
#>   ..- attr(*, "names")= chr [1:12] "kb_17" "kb_19" "kb_19" "kb_27" ...
#>  $ tot_distance: Units: [km] Named num  115 73 73 184 184 ...
#>   ..- attr(*, "names")= chr [1:12] "kb_17" "kb_19" "kb_19" "kb_27" ...
#>  $ colony_coord:sfc_POINT of length 12; first list element:  'XY' num  -68.1 -67.6
#>  $ trip_id     : chr  "kb_17_trip_1" "kb_19_trip_1" "kb_19_trip_2" "kb_27_trip_1" ...
#>  $ trip_type   : chr  "complete" "complete" "complete" "complete" ...
```

We can see that all the birds except for `'kb_38'` and `'kb_40'` made
between 1 and 3 central place foraging trips. `'kb_38'` didn’t move and
was therefore filtered out. `'kb_40'` migrated away from the colony and
did not return so was also removed.

**How the trip splitting works:**

The `buffer_trip` argument in
[`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
defines a zone around the central place (colony) that delimits trips: a
trip starts when the animal moves beyond this distance from the colony,
and ends when it comes back within it. A trip is complete if the whole
of it was recorded, and incomplete if the track starts or ends during it
(e.g. the logger started recording after the animal had left, or stopped
before it returned). The `buffer_complete` argument makes this
classification more tolerant: if it is larger than `buffer_trip`, a trip
is only incomplete if the track starts or ends beyond `buffer_complete`;
if it is the same as or smaller than `buffer_trip`, as here, it has no
effect. The `complete = TRUE` argument ensures that only complete trips
are retained. As a result, any tracks that do not leave the buffer zone,
or trips that are not complete, are removed from the dataset.

``` r

ggplot() +
  geom_event_path(data = shags_tt_split, aes(color = trip_id)) +
  geom_sf(data = show_meta(shags_tt_split)$colony_coord, color = "grey20") +
  coord_sf(crs = paste0(
    "+proj=aeqd +lon_0=-68 +lat_0=-67 ",
    "+units=m +datum=WGS84 +no_defs"
  )) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_split-1.png)

## Summarising tracks

We can get summary statistics for each of our tracks using
[`track_summary_stats()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_stats.md).

Because some of these stats involve distances from the centre, we can
either specify `centre_col` as a `sf` metadata column in the same was as
for
[`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
above, or leave it as `NULL` to use the first point of each track as the
centre.

``` r

shags_tt_split %>%
  track_summary_stats(centre_col = "colony_coord")
#> # A tibble: 12 × 10
#>    trip_id     tot_duration tot_distance max_latitude min_latitude max_longitude
#>    <chr>                [d]          [m]        <dbl>        <dbl>         <dbl>
#>  1 kb_17_trip…       0.277        64358.        -67.3        -67.5         -67.8
#>  2 kb_19_trip…       0.280        13105.        -67.4        -67.5         -67.9
#>  3 kb_19_trip…       0.280        14695.        -67.4        -67.5         -67.9
#>  4 kb_27_trip…       0.170         7103.        -67.5        -67.6         -67.8
#>  5 kb_27_trip…       0.121        15604.        -67.5        -67.6         -67.8
#>  6 kb_27_trip…       0.273        16946.        -67.5        -67.6         -67.7
#>  7 kb_29_trip…       0.278        36339.        -67.4        -67.5         -67.6
#>  8 kb_42_trip…       0.0323        7660.        -67.5        -67.6         -68.2
#>  9 kb_43_trip…       0.165        14034.        -67.5        -67.6         -67.8
#> 10 kb_43_trip…       0.0869       10425.        -67.5        -67.6         -67.8
#> 11 kb_43_trip…       0.0743       10829.        -67.5        -67.6         -67.8
#> 12 kb_45_trip…       0.104        34458.        -67.3        -67.5         -67.7
#> # ℹ 4 more variables: min_longitude <dbl>, max_dist_centre [m],
#> #   lat_at_max_dist_centre <dbl>, lon_at_max_dist_centre <dbl>
```

Note that
[`track_summary_stats()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_stats.md)
will return a tibble with one row per track, rather than the vector with
one element per track that is produced by
[`track_duration()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_duration.md)
above.

Note that these data are unprojected (longitudes and latitudes), so the
distances are geodesic distances, in metres (for projected data, they
would be Euclidean distances in the units of the projection).
Reprojection within the `ggplot` map only applies within the map itself
and doesn’t change the `tidytracks` object.

### Filter trips

We will now filter the data set to leave only the females, so that we
can then perform some analysis. This information is the metadata table,
so we will use
[`filter_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/filter_by_meta.md)
to filter the dataset:

``` r

shags_females <- shags_tt_split %>%
  filter_by_meta(sex == "female")
show_meta(shags_females)
#>   bird_id colony_lon colony_lat    sex     duration  tot_distance
#> 1   kb_27  -68.06893  -67.57072 female 37.26111 [h] 183.7900 [km]
#> 2   kb_27  -68.06893  -67.57072 female 37.26111 [h] 183.7900 [km]
#> 3   kb_27  -68.06893  -67.57072 female 37.26111 [h] 183.7900 [km]
#> 4   kb_42  -68.06893  -67.57072 female 33.41583 [h] 120.0431 [km]
#> 5   kb_43  -68.06893  -67.57072 female 40.14694 [h] 137.0699 [km]
#> 6   kb_43  -68.06893  -67.57072 female 40.14694 [h] 137.0699 [km]
#> 7   kb_43  -68.06893  -67.57072 female 40.14694 [h] 137.0699 [km]
#> 8   kb_45  -68.06893  -67.57072 female 13.63278 [h] 108.5708 [km]
#>                  colony_coord      trip_id trip_type
#> 1 POINT (-68.06893 -67.57072) kb_27_trip_1  complete
#> 2 POINT (-68.06893 -67.57072) kb_27_trip_2  complete
#> 3 POINT (-68.06893 -67.57072) kb_27_trip_3  complete
#> 4 POINT (-68.06893 -67.57072) kb_42_trip_1  complete
#> 5 POINT (-68.06893 -67.57072) kb_43_trip_1  complete
#> 6 POINT (-68.06893 -67.57072) kb_43_trip_2  complete
#> 7 POINT (-68.06893 -67.57072) kb_43_trip_3  complete
#> 8 POINT (-68.06893 -67.57072) kb_45_trip_1  complete
```

We can now plot the trips:

``` r

ggplot() +
  geom_event_path(
    # bird_id is in the metadata, whose columns can be used for mapping and
    # facets
    data = shags_females,
    aes(color = bird_id)
  ) +
  facet_wrap(~bird_id) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1),
    legend.position = "none"
  )
```

![](tidytracks_files/figure-html/plot_females-1.png)

If we wanted, we could also add the track summary statistics into the
metadata, and use this information to filter the data set, for example
to only trips that were longer than a certain duration or distance
threshold.

``` r

show_meta(shags_tt_split) <- show_meta(shags_tt_split) %>%
  left_join(track_summary_stats(shags_tt_split, centre_col = "colony_coord"),
    by = "trip_id"
  )

show_meta(shags_tt_split)
#>    bird_id colony_lon colony_lat    sex     duration tot_distance.x
#> 1    kb_17  -68.06893  -67.57072   male 37.22861 [h] 115.46107 [km]
#> 2    kb_19  -68.06893  -67.57072   male 37.32139 [h]  72.97238 [km]
#> 3    kb_19  -68.06893  -67.57072   male 37.32139 [h]  72.97238 [km]
#> 4    kb_27  -68.06893  -67.57072 female 37.26111 [h] 183.78998 [km]
#> 5    kb_27  -68.06893  -67.57072 female 37.26111 [h] 183.78998 [km]
#> 6    kb_27  -68.06893  -67.57072 female 37.26111 [h] 183.78998 [km]
#> 7    kb_29  -68.06893  -67.57072   male 47.73222 [h] 103.90289 [km]
#> 8    kb_42  -68.06893  -67.57072 female 33.41583 [h] 120.04313 [km]
#> 9    kb_43  -68.06893  -67.57072 female 40.14694 [h] 137.06993 [km]
#> 10   kb_43  -68.06893  -67.57072 female 40.14694 [h] 137.06993 [km]
#> 11   kb_43  -68.06893  -67.57072 female 40.14694 [h] 137.06993 [km]
#> 12   kb_45  -68.06893  -67.57072 female 13.63278 [h] 108.57085 [km]
#>                   colony_coord      trip_id trip_type   tot_duration
#> 1  POINT (-68.06893 -67.57072) kb_17_trip_1  complete 0.27710648 [d]
#> 2  POINT (-68.06893 -67.57072) kb_19_trip_1  complete 0.27953704 [d]
#> 3  POINT (-68.06893 -67.57072) kb_19_trip_2  complete 0.27980324 [d]
#> 4  POINT (-68.06893 -67.57072) kb_27_trip_1  complete 0.17011574 [d]
#> 5  POINT (-68.06893 -67.57072) kb_27_trip_2  complete 0.12056713 [d]
#> 6  POINT (-68.06893 -67.57072) kb_27_trip_3  complete 0.27295139 [d]
#> 7  POINT (-68.06893 -67.57072) kb_29_trip_2  complete 0.27776620 [d]
#> 8  POINT (-68.06893 -67.57072) kb_42_trip_1  complete 0.03231481 [d]
#> 9  POINT (-68.06893 -67.57072) kb_43_trip_1  complete 0.16469907 [d]
#> 10 POINT (-68.06893 -67.57072) kb_43_trip_2  complete 0.08687500 [d]
#> 11 POINT (-68.06893 -67.57072) kb_43_trip_3  complete 0.07430556 [d]
#> 12 POINT (-68.06893 -67.57072) kb_45_trip_1  complete 0.10421296 [d]
#>    tot_distance.y max_latitude min_latitude max_longitude min_longitude
#> 1   64357.581 [m]    -67.28459    -67.54373     -67.76814     -68.05746
#> 2   13105.187 [m]    -67.44403    -67.48943     -67.93273     -68.00242
#> 3   14695.334 [m]    -67.44572    -67.48667     -67.93512     -68.00620
#> 4    7102.929 [m]    -67.54630    -67.55208     -67.78400     -67.93001
#> 5   15604.233 [m]    -67.54576    -67.56658     -67.78343     -67.99485
#> 6   16945.570 [m]    -67.54584    -67.56340     -67.69097     -67.92603
#> 7   36338.659 [m]    -67.41631    -67.52197     -67.60288     -67.96283
#> 8    7660.259 [m]    -67.54379    -67.56457     -68.16519     -68.23206
#> 9   14034.207 [m]    -67.54466    -67.56682     -67.79789     -67.98416
#> 10  10424.587 [m]    -67.54457    -67.56003     -67.79424     -67.97876
#> 11  10829.130 [m]    -67.54638    -67.56438     -67.79609     -67.95639
#> 12  34457.529 [m]    -67.32233    -67.53412     -67.70416     -68.05644
#>    max_dist_centre lat_at_max_dist_centre lon_at_max_dist_centre
#> 1    33996.009 [m]              -67.28865              -67.76814
#> 2    15275.769 [m]              -67.44403              -67.93295
#> 3    15066.509 [m]              -67.44572              -67.93512
#> 4    12428.597 [m]              -67.54697              -67.78400
#> 5    12481.812 [m]              -67.54576              -67.78343
#> 6    16323.859 [m]              -67.54697              -67.69097
#> 7    26315.618 [m]              -67.41649              -67.60288
#> 8     7564.045 [m]              -67.54399              -68.23206
#> 9    11864.388 [m]              -67.54644              -67.79789
#> 10   11926.839 [m]              -67.55022              -67.79424
#> 11   11927.759 [m]              -67.54642              -67.79637
#> 12   31800.914 [m]              -67.32233              -67.70420
```

We may wish to move metadata to the events table (using
[`as_event_column()`](https://evolecolgroup.github.io/tidytracks/dev/reference/as_event_column.md))
or vice versa (using
[`as_meta_column()`](https://evolecolgroup.github.io/tidytracks/dev/reference/as_meta_column.md)).

For example, to count the number of points available for males and
females, we can move the sex information into the event table, and count
how many events we have for males and females:

``` r

shags_tt_split %>%
  as_event_column(sex) %>%
  pull(sex) %>%
  table()
#> .
#> female   male 
#>    402    163
```

## Home Range estimates

For this analysis, we will use the shags_females data set we just
created. To estimate home ranges, we need to project the data to an
equal area projection: utilisation distributions computed in degrees of
longitude and latitude would be distorted, so the home range functions
give an error for unprojected data. Here we use a Lambert azimuthal
equal-area projection centred on the colony, with the
[`sf::st_transform()`](https://r-spatial.github.io/sf/reference/st_transform.html)
function
([`crstools::suggest_crs()`](https://evolecolgroup.github.io/crstools/reference/suggest_crs.html)
can suggest a projection for other data):

``` r

shags_females_proj <- shags_females %>%
  st_transform(crs = "+proj=laea +lon_0=-68 +lat_0=-67")
```

### Kernel UDs

We can now estimate the home range using **Kernel Density Estimation
(KDE)**. The default smoothing parameter (*h*) in the
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
function is set to `'h_ref_mean'`. The bandwidth for the kernel density
estimation can be either a distance with units
(e.g. `as_units(500, "m")`; the bandwidth is the standard deviation of
the kernel, so it has the units of the coordinates), or `'h_ref_indiv'`
for using the reference bandwidth for each individual, or `'h_ref_mean'`
for using the mean bandwidth for all individuals (the default). The
resolution of the grid, `res`, is also a distance with units.

Note the `levels` parameter: if `NULL`, a tibble with the full
utilisation distribution (UD) for each track is returned. Alternatively
you can specify a vector of levels between 0 and 1 to return a tibble
with the isopleths for each track. In this case, we will use 0.5 and
0.95 as the levels (the core and general use areas).

By default, the UD will be calculated at the current unit of tracking,
as given by the `track_id_column` in the `move2` object. In this case,
that is `trip_id`, as we can see when we print the object:

    A <move2> with `track_id_column` "trip_id" and `time_column` "date_time"

To override this behaviour, group the events by a different variable:
with
[`dplyr::group_by()`](https://dplyr.tidyverse.org/reference/group_by.html)
for a column of the events, or with
[`group_by_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/group_by_meta.md)
for a column of the metadata. Here, we want to estimate the home range
for each bird (rather than each central-place foraging trip), so we will
group by `bird_id`, which is in the metadata (after splitting the tracks
into trips, the only column in both the events and the metadata is the
track id, `trip_id`):

``` r

shags_females_kde <- shags_females_proj %>%
  group_by_meta(bird_id) %>%
  hr_tt_kde(levels = c(0.5, 0.95))
#> Warning: Some isopleths cannot be drawn, so they are returned with an empty geometry and an NA area:
#> * 'kb_43', 50%: the cells with the highest value of the UD hold more of it than the level (the smallest level that can be drawn is 52%), so no cell is within the isopleth; use a UD estimated on a finer grid (for hr_tt_kde(), a smaller res or a larger h)
```

If you get a warning here, it may be because one of the datasets is
small, and so the 0.50 isopleth could not be computed. This is because
the KDE is based on a grid, and if there are too few points, the grid
will not be able to capture the distribution of the points.

`shags_females_kde` is an `sf` object, with estimates of the area (in
the units of the projection, in this case m^2) and a geometry column:

``` r

class(shags_females_kde)
#> [1] "hr_tt_poly_tbl" "sf"             "tbl_df"         "tbl"           
#> [5] "data.frame"
shags_females_kde
#> Simple feature collection with 8 features and 10 fields (with 1 geometry empty)
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -13168.44 ymin: -66381.4 xmax: 17715.42 ymax: -30782.28
#> Projected CRS: PROJCRS["unknown",
#>     BASEGEOGCRS["unknown",
#>         DATUM["World Geodetic System 1984",
#>             ELLIPSOID["WGS 84",6378137,298.257223563,
#>                 LENGTHUNIT["metre",1]],
#>             ID["EPSG",6326]],
#>         PRIMEM["Greenwich",0,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8901]]],
#>     CONVERSION["unknown",
#>         METHOD["Lambert Azimuthal Equal Area",
#>             ID["EPSG",9820]],
#>         PARAMETER["Latitude of natural origin",-67,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8801]],
#>         PARAMETER["Longitude of natural origin",-68,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8802]],
#>         PARAMETER["False easting",0,
#>             LENGTHUNIT["metre",1],
#>             ID["EPSG",8806]],
#>         PARAMETER["False northing",0,
#>             LENGTHUNIT["metre",1],
#>             ID["EPSG",8807]]],
#>     CS[Cartesian,2],
#>         AXIS["(E)",east,
#>             ORDER[1],
#>             LENGTHUNIT["metre",1,
#>                 ID["EPSG",9001]]],
#>         AXIS["(N)",north,
#>             ORDER[2],
#>             LENGTHUNIT["metre",1,
#>                 ID["EPSG",9001]]]]
#> # A tibble: 8 × 11
#>   bird_id method     h    xmin    ymin   xmax   ymax   res level       area
#> * <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl>   [m] <dbl>      [m^2]
#> 1 kb_27   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.5    3062605.
#> 2 kb_27   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.95  81217389.
#> 3 kb_42   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.5    3127138.
#> 4 kb_42   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.95  54843962.
#> 5 kb_43   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.5         NA 
#> 6 kb_43   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.95  49595127.
#> 7 kb_45   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.5   11258293.
#> 8 kb_45   kde    1117. -32968. -90452. 38378. -7215. 2378.  0.95 175153449.
#> # ℹ 1 more variable: geometry <MULTIPOLYGON [m]>
```

Note that because we used a custom projection, the `Projected CRS`
section of the output is very long. We can ignore this, and focus on the
`tibble` printed below it.

We could easily change the units of the area with
[`set_units()`](https://r-quantities.github.io/units/reference/units.html):

``` r

shags_females_kde %>%
  mutate(area = set_units(area, "km^2")) %>%
  select(bird_id, level, area)
#> Simple feature collection with 8 features and 3 fields (with 1 geometry empty)
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -13168.44 ymin: -66381.4 xmax: 17715.42 ymax: -30782.28
#> Projected CRS: PROJCRS["unknown",
#>     BASEGEOGCRS["unknown",
#>         DATUM["World Geodetic System 1984",
#>             ELLIPSOID["WGS 84",6378137,298.257223563,
#>                 LENGTHUNIT["metre",1]],
#>             ID["EPSG",6326]],
#>         PRIMEM["Greenwich",0,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8901]]],
#>     CONVERSION["unknown",
#>         METHOD["Lambert Azimuthal Equal Area",
#>             ID["EPSG",9820]],
#>         PARAMETER["Latitude of natural origin",-67,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8801]],
#>         PARAMETER["Longitude of natural origin",-68,
#>             ANGLEUNIT["degree",0.0174532925199433],
#>             ID["EPSG",8802]],
#>         PARAMETER["False easting",0,
#>             LENGTHUNIT["metre",1],
#>             ID["EPSG",8806]],
#>         PARAMETER["False northing",0,
#>             LENGTHUNIT["metre",1],
#>             ID["EPSG",8807]]],
#>     CS[Cartesian,2],
#>         AXIS["(E)",east,
#>             ORDER[1],
#>             LENGTHUNIT["metre",1,
#>                 ID["EPSG",9001]]],
#>         AXIS["(N)",north,
#>             ORDER[2],
#>             LENGTHUNIT["metre",1,
#>                 ID["EPSG",9001]]]]
#> # A tibble: 8 × 4
#>   bird_id level   area                                                  geometry
#>   <fct>   <dbl> [km^2]                                        <MULTIPOLYGON [m]>
#> 1 kb_27    0.5    3.06 (((8650.256 -62055.55, 7656.027 -60724.31, 8650.256 -597…
#> 2 kb_27    0.95  81.2  (((3893.839 -64162.96, 1678.973 -63102.52, 3893.839 -612…
#> 3 kb_42    0.5    3.13 (((-10375.41 -61078.74, -10642.7 -60724.31, -10375.41 -6…
#> 4 kb_42    0.95  54.8  (((-12753.62 -61169.28, -13168.44 -60724.31, -12753.62 -…
#> 5 kb_43    0.5   NA                                                        EMPTY
#> 6 kb_43    0.95  49.6  (((3893.839 -63953.2, 2601.299 -63102.52, 3893.839 -6078…
#> 7 kb_45    0.5   11.3  (((11028.46 -38460.33, 10203.92 -36942.23, 11028.46 -358…
#> 8 kb_45    0.95 175.   (((-3240.786 -59909.55, -4264.701 -58346.11, -3249.544 -…
```

We can plot the home ranges:

``` r

ggplot(shags_females_kde) +
  geom_sf(aes(fill = bird_id), alpha = 0.7) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_kde-1.png)

We can add actual events with:

``` r

ggplot() +
  geom_sf(
    data = shags_females_kde,
    aes(fill = bird_id), alpha = 0.7
  ) +
  geom_event_point(
    data = shags_females_proj,
    size = 0.1
  ) +
  facet_wrap(~bird_id) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_kde_points-1.png)

To retain the full utilisation distributions instead, omit `levels`:

``` r

shags_females_ud <- shags_females_proj %>%
  group_by_meta(bird_id) %>%
  hr_tt_kde()
shags_females_ud
#> # A tibble: 4 × 9
#>   bird_id method     h    xmin    ymin   xmax   ymax   res ud               
#>   <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl>   [m] <named list>     
#> 1 kb_27   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 2 kb_42   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 3 kb_43   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 4 kb_45   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
```

We can visualise the UD with a simple `autoplot`:

``` r

autoplot(shags_females_ud)
```

![](tidytracks_files/figure-html/unnamed-chunk-7-1.png)

Note that the UD tibble contains live `SpatRaster` objects. These can
not be saved directly, so we need to use
[`hr_tt_ud_saveRDS()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_saveRDS.md)
rather than
[`saveRDS()`](https://rspatial.github.io/terra/reference/serialize.html)
to save it.
[`hr_tt_ud_saveRDS()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_ud_saveRDS.md)
wraps the rasters before writing the RDS file (see the help page for the
[`wrap()`](https://rspatial.github.io/terra/reference/wrap.html)
function in `terra` for details):

``` r

ud_file <- file.path(tempdir(), "shags_females_ud.rds")
hr_tt_ud_saveRDS(shags_females_ud, ud_file)
```

When the object is loaded again, its `ud` column is wrapped (we can see
that it says `<PckSpR>`, indicating that it is a list of Packed Rasters
(i.e. wrapped).

``` r

shags_females_ud <- readRDS(ud_file)
shags_females_ud
#> # A tibble: 4 × 9
#>   bird_id method     h    xmin    ymin   xmax   ymax   res ud               
#>   <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl>   [m] <PckdSpR_>       
#> 1 kb_27   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 2 kb_42   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 3 kb_43   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 4 kb_45   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
```

Functions in `tidytracks` are able to automatically unwrap the column on
the fly, but if you plan extensive analysis, it will be faster if you
unwrap it explicitly before running further analyses:

``` r

shags_females_ud <- hr_tt_ud_unwrap(shags_females_ud)
shags_females_ud
#> # A tibble: 4 × 9
#>   bird_id method     h    xmin    ymin   xmax   ymax   res ud               
#>   <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl>   [m] <named list>     
#> 1 kb_27   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 2 kb_42   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 3 kb_43   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
#> 4 kb_45   kde    1117. -32968. -90452. 38378. -7215. 2378. <SpatRstr[,30,1]>
```

Home ranges can also be estimated with dynamic Brownian bridges, using
[`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
or
[`hr_tt_dbgb()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md),
which require the suggested package `move2utils` (see the article “Using
move2utils with tidytracks” on the package website).

### Minimum Convex Polygons

To get a minimum convex polygon covering 95% of the data, we can use:

``` r

shags_females_mcp <- shags_females_proj %>%
  group_by_meta(bird_id) %>%
  hr_tt_mcp(levels = c(0.95))
```

We can plot the MCPs with:

``` r

ggplot() +
  geom_sf(
    data = shags_females_mcp,
    aes(fill = bird_id), alpha = 0.7
  ) +
  geom_event_point(
    data = shags_females_proj,
    size = 0.1
  ) +
  facet_wrap(~bird_id) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_mcp-1.png)

### Local Convex Hulls

Local convex hulls (LoCoH) build a convex hull around each location and
its nearest neighbours, and merge the smallest hulls until they cover
the requested proportion of locations. Unlike MCPs, the resulting home
ranges can have several parts and follow concave edges, so they leave
out areas that are never visited. Here we use each location and its 10
nearest neighbours (`type = "k"`, the default; see
[`?hr_tt_locoh`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_locoh.md)
for the other types):

``` r

shags_females_locoh <- shags_females_proj %>%
  group_by_meta(bird_id) %>%
  hr_tt_locoh(n = 10, levels = c(0.5, 0.95))
shags_females_locoh
#> Simple feature collection with 8 features and 6 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -9895.865 ymin: -62972.5 xmax: 13176.66 ymax: -35977.56
#> Projected CRS: +proj=laea +lon_0=-68 +lat_0=-67
#> # A tibble: 8 × 7
#>   bird_id method type      n level      area                            geometry
#> * <fct>   <chr>  <chr> <dbl> <dbl>     [m^2]                  <MULTIPOLYGON [m]>
#> 1 kb_27   locoh  k        10  0.95   916658. (((13176.66 -61033.54, 13158.98 -6…
#> 2 kb_27   locoh  k        10  0.5      6277. (((13176.66 -61033.54, 13158.98 -6…
#> 3 kb_42   locoh  k        10  0.95  1100043. (((-9283.669 -61415.23, -9895.865 …
#> 4 kb_42   locoh  k        10  0.5    484605. (((-7232.315 -62323.26, -7209.938 …
#> 5 kb_43   locoh  k        10  0.95   633580. (((8497.894 -60928.67, 8502.42 -60…
#> 6 kb_43   locoh  k        10  0.5       791. (((8556.52 -61075.3, 8547.991 -610…
#> 7 kb_45   locoh  k        10  0.95 13974931. (((12567.46 -36131.36, 12599.34 -3…
#> 8 kb_45   locoh  k        10  0.5      8136. (((12567.46 -36131.36, 12599.34 -3…
```

``` r

ggplot() +
  geom_sf(
    data = shags_females_locoh,
    aes(fill = bird_id), alpha = 0.7
  ) +
  geom_event_point(
    data = shags_females_proj,
    size = 0.1
  ) +
  facet_wrap(~bird_id) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_locoh-1.png)

### Save your data

We can save our `move2` object with the
[`tt_write_data()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_write_data.md)
function, which can save the events and meta data either separately or
as a single CSV text file. In this example we will save it to the
temporary directory.

``` r

# save to temp directory
tmp_prefix <- file.path(tempdir(), "shags_females")

tt_write_data(
  shags_females,
  tmp_prefix,
  combined = TRUE
)
```
