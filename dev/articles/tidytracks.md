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

## Loading libraries

We start by loading `tidytracks`. This also loads the `move2` package,
on which `tidytracks` is built, and the `units` package, which handles
the units of measurements such as distances and speeds. We also load
`dplyr` for data manipulation functions
(e.g. [`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html),
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html) and
[`left_join()`](https://dplyr.tidyverse.org/reference/mutate-joins.html)),
`sf` for the spatial objects that we will create (e.g. the location of
the colony, and the home ranges), and `ggplot2` for plotting figures and
maps:

``` r

library(tidytracks)
library(dplyr)
library(sf)
library(ggplot2)
```

The utilisation distributions that we will estimate for home ranges are
stored as rasters from the `terra` package. `tidytracks` handles them
for us, so we do not need to load `terra` for this vignette, but you
will need it ([`library(terra)`](https://rspatial.org/)) to work on the
rasters directly.

## Reading data into a tibble of tracks

In `tidytracks`, we start by reading a table of events (e.g., GPS
locations) from a CSV file or as existing `data.frame` in R.

This table should contain at least the following columns:

- one column which is the `track_id` (i.e. the variable that groups
  events into a track, e.g. `bird_id`, `logger_id`, or `deployment_id`)
- two columns representing the `x` and `y` coordinates (e.g. `longitude`
  and `latitude`)
- a `date-time` column (or separate `date` and `time` columns)

Additional columns of data will be stored in the **events** table if
they have information that is specific to each event (i.e. the values
are not the same within a given track, e.g. the temperature recorded at
each location), or they will be moved to the **metadata** table if they
are track specific (e.g. sex of the individual, colony coordinates,
breeding status, etc.).

### Example data

The example data used in this vignette are simulated GPS tracks that
mimic Antarctic shags *Leucocarbo bransfieldensis*, seabirds acting as
central-place foragers from a colony on the Antarctic Peninsula. The
dataset contains 9 tracks with just over 2,000 locations. These
simulated data are for demonstration only and should not be used for any
real analyses of shag movement!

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

shags_csv <- system.file(
  "extdata",
  "shag_tracks.csv",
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
#> Containing 9 tracks lasting on average 69102 secs in a
#> Simple feature collection with 2042 features and 2 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -68.29027 ymin: -67.59568 xmax: -67.22547 ymax: -67.05088
#> Geodetic CRS:  WGS 84
#> First 10 features:
#>    bird_id           date_time                    geometry
#> 1    kb_17 2022-01-04 00:09:13 POINT (-68.06943 -67.57076)
#> 2    kb_17 2022-01-04 00:14:12 POINT (-68.06946 -67.57083)
#> 3    kb_17 2022-01-04 00:19:11 POINT (-68.06959 -67.57079)
#> 4    kb_17 2022-01-04 00:24:10 POINT (-68.06963 -67.57081)
#> 5    kb_17 2022-01-04 00:29:09 POINT (-68.06947 -67.57085)
#> 6    kb_17 2022-01-04 00:34:08 POINT (-68.06937 -67.57078)
#> 7    kb_17 2022-01-04 00:39:06 POINT (-68.06942 -67.57077)
#> 8    kb_17 2022-01-04 00:44:08 POINT (-68.06934 -67.57072)
#> 9    kb_17 2022-01-04 00:49:05  POINT (-68.0694 -67.57073)
#> 10   kb_17 2022-01-04 00:54:04 POINT (-68.06955 -67.57072)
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
#>   bird_id    sex colony_lon colony_lat
#> 1   kb_17   male    -68.069    -67.571
#> 2   kb_19   male    -68.069    -67.571
#> 3   kb_27 female    -68.069    -67.571
#> 4   kb_29   male    -68.069    -67.571
#> 5   kb_38   male    -68.069    -67.571
#> 6   kb_40   male    -68.069    -67.571
#> 7   kb_42 female    -68.069    -67.571
#> 8   kb_43 female    -68.069    -67.571
#> 9   kb_45 female    -68.069    -67.571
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

(This projection string is for a Lambert Azimuthal Equal Area projection
centred approximately on the colony location, which is appropriate for
this small area.)

``` r

ggplot() +
  geom_event_point(data = shags_tt, aes(color = bird_id)) +
  coord_sf(crs = paste0(
    "+proj=laea +lon_0=-68.0 +lat_0=-67.6 ",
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
    "+proj=laea +lon_0=-68.0 +lat_0=-67.6 ",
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

Note the warning about 9 rows having been dropped; those are the last
events (for which speed is `NA`) of each of the 9 tracks.

When appropriate, functions in `tidytracks` return values with units, to
avoid conversion problems (in this case, meters per minute). Functions
usually have a `units` parameter that allows you to change the units
that are returned (more details about working with units below).

The histogram above suggests that there might be outliers or errors in
the data, as we seem to have a couple of events with very high speeds.
We will see later how we can clean up the data using McConnell’s
algorithm.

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
#> 0.8478588 0.9101736 1.1385301 0.9897685 0.4118171 0.4049190 0.5709838 1.2665741 
#>     kb_45 
#> 0.6575231
```

If we wanted the same estimates in hours rather than days, we would
simply say:

``` r

shags_tt %>%
  track_duration(units = "hours")
#> Units: [h]
#>     kb_17     kb_19     kb_27     kb_29     kb_38     kb_40     kb_42     kb_43 
#> 20.348611 21.844167 27.324722 23.754444  9.883611  9.718056 13.703611 30.397778 
#>     kb_45 
#> 15.780556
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
#>   bird_id    sex colony_lon colony_lat      duration    tot_distance
#> 1   kb_17   male    -68.069    -67.571 20.348611 [h] 113.496199 [km]
#> 2   kb_19   male    -68.069    -67.571 21.844167 [h]  67.261733 [km]
#> 3   kb_27 female    -68.069    -67.571 27.324722 [h] 208.970345 [km]
#> 4   kb_29   male    -68.069    -67.571 23.754444 [h] 152.737491 [km]
#> 5   kb_38   male    -68.069    -67.571  9.883611 [h]   1.021347 [km]
#> 6   kb_40   male    -68.069    -67.571  9.718056 [h]  66.903244 [km]
#> 7   kb_42 female    -68.069    -67.571 13.703611 [h] 108.101188 [km]
#> 8   kb_43 female    -68.069    -67.571 30.397778 [h] 148.790657 [km]
#> 9   kb_45 female    -68.069    -67.571 15.780556 [h] 101.986011 [km]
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
#>     bird_id      date_time                            geometry   
#>  kb_43  :363   Min.   :2022-01-04 00:07:12   POINT        :2042  
#>  kb_27  :327   1st Qu.:2022-01-04 14:29:28   epsg:4326    :   0  
#>  kb_29  :284   Median :2022-01-05 16:02:46   +proj=long...:   0  
#>  kb_19  :261   Mean   :2022-06-17 09:43:00                       
#>  kb_17  :244   3rd Qu.:2022-12-31 02:04:09                       
#>  kb_45  :189   Max.   :2023-01-05 01:36:24                       
#>  (Other):374                                                     
#>      speed          
#>  Min.   :   0.0237  
#>  1st Qu.:   1.6937  
#>  Median :   4.3059  
#>  Mean   :  93.9500  
#>  3rd Qu.:  13.3686  
#>  Max.   :8631.3984  
#>  NAs    :9
```

Some of those speeds (\>8000 m/minute) seem a bit high. We can check the
units (to make sure we have them right):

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
#>     bird_id      date_time                            geometry   
#>  kb_43  :363   Min.   :2022-01-04 00:07:12   POINT        :2042  
#>  kb_27  :327   1st Qu.:2022-01-04 14:29:28   epsg:4326    :   0  
#>  kb_29  :284   Median :2022-01-05 16:02:46   +proj=long...:   0  
#>  kb_19  :261   Mean   :2022-06-17 09:43:00                       
#>  kb_17  :244   3rd Qu.:2022-12-31 02:04:09                       
#>  kb_45  :189   Max.   :2023-01-05 01:36:24                       
#>  (Other):374                                                     
#>      speed          
#>  Min.   :  0.00142  
#>  1st Qu.:  0.10162  
#>  Median :  0.25836  
#>  Mean   :  5.63700  
#>  3rd Qu.:  0.80212  
#>  Max.   :517.88390  
#>  NAs    :9
```

Hmm, 518 km/h is much faster than typical flight speed for a shag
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
    "+proj=laea +lon_0=-68.0 +lat_0=-67.6 ",
    "+units=m +datum=WGS84 +no_defs"
  )) +
  theme(
    aspect.ratio = 1,
    axis.text.x = element_text(angle = 45, hjust = 1)
  )
```

![](tidytracks_files/figure-html/plot_speed_new-1.png)

It looks like there are a couple of GPS location errors here, resulting
in unrealistic speeds (we can easily see the two very fast outliers, in
`kb_27` and `kb_42`: single locations that are far from the rest of the
track).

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
#> [1] 2
```

Note that
[`tt_clean_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_clean_mcconnell.md)
is “destructive” and will remove the points flagged by the algorithm.
There is also a function
[`event_flag_mcconnell()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_flag_mcconnell.md)
which flags points without removing them; see its help page for more
details on how to use it.

Here we see that 2 points have been removed. Let us now recompute the
speeds after running the filter (again, in km/h):

``` r

shags_tt <- shags_tt %>%
  mutate(speed = event_speed(., units = as_units("km/h")))
summary(shags_tt$speed)
#>      Min.   1st Qu.    Median      Mean   3rd Qu.      Max.       NAs 
#>  0.001423  0.101581  0.258172  4.717082  0.795725 67.023568         9
```

Note again the use of ‘.’ to pass the tibble to
[`event_speed()`](https://evolecolgroup.github.io/tidytracks/dev/reference/event_speed.md).

We can see that we have removed the locations with unrealistic speeds
(the maximum speed is now 67 km/h). Note that the McConnell algorithm
does not simply remove steps above the threshold speed, but uses the
root mean square speed for previous/next and 2nd previous to next point,
thus allowing for individual steps that might have a speed just above
the threshold (such as the one at 67 km/h) if the subsequent point is
not too far away.

Note: because of this, sometimes if there are two consecutive points
with unrealistically high speeds, the algorithm may miss one, this can
be remedied by recalculating speeds and then running the filter again.

For more details on cleaning the data, see the article “Reading and
cleaning data” on the package website. It compares McConnell’s filter
with other methods to detect outliers (including methods from the
suggested package `move2utils`), and covers other steps such as removing
duplicated records, interpolating missing locations, and resampling and
thinning tracks.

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

The columns `duration` and `tot_distance` that we added to the metadata
above describe the whole track of each bird. When we split the tracks
into trips,
[`tt_split_trips()`](https://evolecolgroup.github.io/tidytracks/dev/reference/tt_split_trips.md)
copies the metadata of each bird to each of its trips, so these columns
would give the duration and distance of the whole track for each trip,
which would be misleading. We remove them before splitting (we will
compute the statistics of each trip later, with
[`track_summary_stats()`](https://evolecolgroup.github.io/tidytracks/dev/reference/track_summary_stats.md)):

``` r

show_meta(shags_tt) <- show_meta(shags_tt) %>%
  select(-duration, -tot_distance)
```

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
#> Containing 12 tracks lasting on average 5.81 hours in a
#> Simple feature collection with 839 features and 3 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -68.27294 ymin: -67.59568 xmax: -67.62606 ymax: -67.28419
#> Geodetic CRS:  WGS 84
#> First 10 features:
#>              date_time            speed      trip_id
#> 1  2022-01-04 03:48:29 56.089306 [km/h] kb_17_trip_1
#> 2  2022-01-04 03:53:30 40.296293 [km/h] kb_17_trip_1
#> 3  2022-01-04 03:58:30  7.761692 [km/h] kb_17_trip_1
#> 4  2022-01-04 04:03:27 11.397291 [km/h] kb_17_trip_1
#> 5  2022-01-04 04:08:25 47.709901 [km/h] kb_17_trip_1
#> 6  2022-01-04 04:13:22 24.839414 [km/h] kb_17_trip_1
#> 7  2022-01-04 04:18:22  9.612429 [km/h] kb_17_trip_1
#> 8  2022-01-04 04:23:22 45.077518 [km/h] kb_17_trip_1
#> 9  2022-01-04 04:28:20 52.156799 [km/h] kb_17_trip_1
#> 10 2022-01-04 04:33:18 60.893377 [km/h] kb_17_trip_1
#>                       geometry
#> 1  POINT (-68.03338 -67.53381)
#> 2  POINT (-68.00168 -67.49355)
#> 3  POINT (-67.97902 -67.46473)
#> 4  POINT (-67.96969 -67.46024)
#> 5  POINT (-67.95804 -67.45306)
#> 6   POINT (-67.9372 -67.41868)
#> 7   POINT (-67.93281 -67.4002)
#> 8  POINT (-67.93578 -67.39311)
#> 9  POINT (-68.01005 -67.37573)
#> 10 POINT (-67.99196 -67.33765)
#> To see track metadata, use `show_meta()`

unique(shags_tt_split$trip_id)
#>  [1] "kb_17_trip_1" "kb_19_trip_1" "kb_19_trip_2" "kb_27_trip_1" "kb_27_trip_2"
#>  [6] "kb_27_trip_3" "kb_29_trip_2" "kb_42_trip_1" "kb_43_trip_1" "kb_43_trip_2"
#> [11] "kb_43_trip_3" "kb_45_trip_1"
```

Let’s look at the metadata:

``` r

str(show_meta(shags_tt_split))
#> 'data.frame':    12 obs. of  7 variables:
#>  $ bird_id     : Factor w/ 9 levels "kb_17","kb_19",..: 1 2 2 3 3 3 4 7 8 8 ...
#>  $ sex         : chr  "male" "male" "male" "female" ...
#>  $ colony_lon  : num  -68.1 -68.1 -68.1 -68.1 -68.1 ...
#>  $ colony_lat  : num  -67.6 -67.6 -67.6 -67.6 -67.6 ...
#>  $ colony_coord:sfc_POINT of length 12; first list element:  'XY' num  -68.1 -67.6
#>  $ trip_id     : chr  "kb_17_trip_1" "kb_19_trip_1" "kb_19_trip_2" "kb_27_trip_1" ...
#>  $ trip_type   : chr  "complete" "complete" "complete" "complete" ...
```

We can see that all the birds except for `'kb_38'` and `'kb_40'` made
between 1 and 3 central place foraging trips. `'kb_38'` didn’t move and
was therefore filtered out. `'kb_40'` migrated away from the colony and
did not return so was also removed. Trips that were not completed within
the track were also removed, for example the first trip of `'kb_29'`
(the track starts when the bird is already away from the colony, so only
`kb_29_trip_2` is kept), or the last trip of `'kb_43'` (the track ends
when the bird is still away).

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
    "+proj=laea +lon_0=-68.0 +lat_0=-67.6 ",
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
#>  1 kb_17_trip…        0.284       66421.        -67.3        -67.5         -67.9
#>  2 kb_19_trip…        0.246       29077.        -67.5        -67.6         -67.8
#>  3 kb_19_trip…        0.239       16183.        -67.5        -67.6         -68.2
#>  4 kb_27_trip…        0.221       30678.        -67.5        -67.6         -67.7
#>  5 kb_27_trip…        0.256       29227.        -67.5        -67.6         -67.8
#>  6 kb_27_trip…        0.232       29009.        -67.5        -67.6         -67.7
#>  7 kb_29_trip…        0.311       70478.        -67.4        -67.5         -67.9
#>  8 kb_42_trip…        0.211       28669.        -67.5        -67.6         -68.2
#>  9 kb_43_trip…        0.208       24049.        -67.5        -67.6         -67.8
#> 10 kb_43_trip…        0.215       31569.        -67.5        -67.6         -67.7
#> 11 kb_43_trip…        0.239       16713.        -67.5        -67.6         -67.8
#> 12 kb_45_trip…        0.242       55510.        -67.3        -67.5         -67.6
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
#>   bird_id    sex colony_lon colony_lat            colony_coord      trip_id
#> 1   kb_27 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_27_trip_1
#> 2   kb_27 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_27_trip_2
#> 3   kb_27 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_27_trip_3
#> 4   kb_42 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_42_trip_1
#> 5   kb_43 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_43_trip_1
#> 6   kb_43 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_43_trip_2
#> 7   kb_43 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_43_trip_3
#> 8   kb_45 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_45_trip_1
#>   trip_type
#> 1  complete
#> 2  complete
#> 3  complete
#> 4  complete
#> 5  complete
#> 6  complete
#> 7  complete
#> 8  complete
```

We can now plot the trips:

``` r

ggplot() +
  geom_event_path(
    data = shags_females,
    aes(colour = bird_id) # bird_id is taken from the metadata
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
#>    bird_id    sex colony_lon colony_lat            colony_coord      trip_id
#> 1    kb_17   male    -68.069    -67.571 POINT (-68.069 -67.571) kb_17_trip_1
#> 2    kb_19   male    -68.069    -67.571 POINT (-68.069 -67.571) kb_19_trip_1
#> 3    kb_19   male    -68.069    -67.571 POINT (-68.069 -67.571) kb_19_trip_2
#> 4    kb_27 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_27_trip_1
#> 5    kb_27 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_27_trip_2
#> 6    kb_27 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_27_trip_3
#> 7    kb_29   male    -68.069    -67.571 POINT (-68.069 -67.571) kb_29_trip_2
#> 8    kb_42 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_42_trip_1
#> 9    kb_43 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_43_trip_1
#> 10   kb_43 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_43_trip_2
#> 11   kb_43 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_43_trip_3
#> 12   kb_45 female    -68.069    -67.571 POINT (-68.069 -67.571) kb_45_trip_1
#>    trip_type  tot_duration tot_distance max_latitude min_latitude max_longitude
#> 1   complete 0.2837847 [d] 66420.67 [m]    -67.28419    -67.54145     -67.91442
#> 2   complete 0.2456944 [d] 29077.45 [m]    -67.53807    -67.59568     -67.77004
#> 3   complete 0.2387847 [d] 16182.90 [m]    -67.52449    -67.57361     -68.16589
#> 4   complete 0.2214699 [d] 30677.83 [m]    -67.53448    -67.58527     -67.70191
#> 5   complete 0.2560880 [d] 29227.08 [m]    -67.54179    -67.58364     -67.75164
#> 6   complete 0.2318634 [d] 29008.55 [m]    -67.52594    -67.57440     -67.70046
#> 7   complete 0.3114699 [d] 70477.52 [m]    -67.36497    -67.53542     -67.90189
#> 8   complete 0.2110880 [d] 28669.29 [m]    -67.53033    -67.58069     -68.15202
#> 9   complete 0.2076505 [d] 24049.28 [m]    -67.54095    -67.59118     -67.76179
#> 10  complete 0.2145602 [d] 31569.09 [m]    -67.51859    -67.58226     -67.69538
#> 11  complete 0.2388079 [d] 16713.26 [m]    -67.54051    -67.56129     -67.78195
#> 12  complete 0.2422338 [d] 55509.92 [m]    -67.33767    -67.53759     -67.62606
#>    min_longitude max_dist_centre lat_at_max_dist_centre lon_at_max_dist_centre
#> 1      -68.03338   32251.364 [m]              -67.28419              -67.97297
#> 2      -67.98334   12925.836 [m]              -67.55053              -67.77044
#> 3      -68.25113    9229.484 [m]              -67.52450              -68.24807
#> 4      -67.96984   15825.448 [m]              -67.54951              -67.70191
#> 5      -67.97653   13683.536 [m]              -67.55228              -67.75164
#> 6      -67.99565   15870.697 [m]              -67.55048              -67.70046
#> 7      -68.25410   23990.897 [m]              -67.36666              -68.24421
#> 8      -68.27294    9778.393 [m]              -67.53087              -68.27294
#> 9      -67.94462   13281.610 [m]              -67.55091              -67.76179
#> 10     -67.97003   16151.153 [m]              -67.54670              -67.69538
#> 11     -67.93125   12406.699 [m]              -67.55236              -67.78195
#> 12     -68.00315   32163.008 [m]              -67.33805              -67.62606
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
#>    528    311
```

## Home Range estimates

For this analysis, we will use the `shags_females` data set we just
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
  st_transform(crs = paste0(
    "+proj=laea +lon_0=-68.0 +lat_0=-67.6 ",
    "+units=m +datum=WGS84 +no_defs"
  ))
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
resolution of the grid, `res` (the side length of each square cell), is
also a distance with units. By default, the grid has about 1000 cells.

Note the `levels` parameter: if `NULL`, a tibble with the full
utilisation distribution (UD) for each track is returned. Alternatively
you can specify a vector of levels between 0 and 1 to return a tibble
with the isopleths for each track. In this case, we will use 0.5 and
0.95 as the levels (the core and general use areas).

By default, the UD will be calculated at the current unit of tracking,
as given by the `track_id_column` in the `move2` object. In this case,
that is `trip_id`, as we can see when we print the object:

    A <move2> with `track_id_column` "trip_id" and `time_column` "date_time"

The results have one row per track, in the order of the tracks in the
metadata (see
[`show_meta()`](https://evolecolgroup.github.io/tidytracks/dev/reference/show_meta.md)).
If you group the events yourself, as below, they have one row per group,
sorted by the grouping variables (alphabetically, or by the levels of a
factor). This is also the case if you group by the track id, which gives
the same groups as no grouping, but sorts them by track id rather than
keeping the order of the metadata (see `?tidytracks-grouping`).

To estimate the UD for another unit, group the events by a different
variable: with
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
```

Here, all the isopleths can be drawn. With other data, some might not:
on a grid that is coarse relative to the UD (e.g. for an animal that
spends most of its time in one place), the cells with the highest values
of the UD can hold more of it than the level of an isopleth (e.g. 50%),
so that no cell is within that isopleth.
[`hr_tt_kde()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_kde.md)
then gives a warning that says which isopleths could not be drawn, and
what to do about it (use a finer grid, with a smaller `res`, or a larger
bandwidth `h`). The rows of these isopleths are kept, with an `NA` area
and an empty geometry, so that each bird still has one row per level.
Keep this in mind for further operations on the table: for example,
`sum(shags_females_kde$area)` would then be `NA`, so use
`sum(shags_females_kde$area, na.rm = TRUE)`, or remove those rows first
with `filter(!is.na(area))`.

`shags_females_kde` is an `sf` object, with estimates of the area (in
the units of the projection, in this case m^2) and a geometry column:

``` r

class(shags_females_kde)
#> [1] "hr_tt_poly_tbl" "sf"             "tbl_df"         "tbl"           
#> [5] "data.frame"
shags_females_kde
#> Simple feature collection with 8 features and 10 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -14571.48 ymin: 67.22217 xmax: 20255.08 ymax: 34343.76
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
#>         PARAMETER["Latitude of natural origin",-67.6,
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
#> 1 kb_27   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.5    7642426.
#> 2 kb_27   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.95  93993538.
#> 3 kb_42   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.5    5756980.
#> 4 kb_42   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.95  67759075.
#> 5 kb_43   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.5    4776492.
#> 6 kb_43   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.95  87142721.
#> 7 kb_45   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.5    7216823.
#> 8 kb_45   kde    1102. -39375. -27245. 45558. 57688. 2654.  0.95 189402178.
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
#> Simple feature collection with 8 features and 3 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -14571.48 ymin: 67.22217 xmax: 20255.08 ymax: 34343.76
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
#>         PARAMETER["Latitude of natural origin",-67.6,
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
#> 1 kb_27    0.5    7.64 (((7072.878 5059.766, 6564.391 5932.157, 7072.878 6388.3…
#> 2 kb_27    0.95  94.0  (((4418.728 1645.908, 1923.399 3278.008, 2054.326 5932.1…
#> 3 kb_42    0.5    5.76 (((-8852.017 4842.416, -10096.29 5932.157, -9620.593 858…
#> 4 kb_42    0.95  67.8  (((-14160.32 7973.393, -14571.48 8586.306, -14160.32 901…
#> 5 kb_43    0.5    4.78 (((9727.027 4417.091, 8484.535 5932.157, 9727.027 6865.0…
#> 6 kb_43    0.95  87.1  (((4418.728 4551.281, 2351.996 5932.157, 4418.728 8529.5…
#> 7 kb_45    0.5    7.22 (((15035.32 25973.61, 13103.09 27165.35, 14765.66 29819.…
#> 8 kb_45    0.95 189.   (((-889.5698 7415.69, -1575.76 8586.306, -889.5698 9314.…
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
  hr_tt_kde(res = as_units(100, "m"))
shags_females_ud
#> # A tibble: 4 × 9
#>   bird_id method     h    xmin    ymin   xmax   ymax res ud                
#>   <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl> [m] <named list>      
#> 1 kb_27   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 2 kb_42   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 3 kb_43   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 4 kb_45   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
```

We can visualise the UD with a simple `autoplot`:

``` r

autoplot(shags_females_ud)
#> <SpatRaster> resampled to 500514 cells.
#> <SpatRaster> resampled to 500514 cells.
#> <SpatRaster> resampled to 500514 cells.
#> <SpatRaster> resampled to 500514 cells.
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
#>   bird_id method     h    xmin    ymin   xmax   ymax res ud                
#>   <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl> [m] <PckdSpR_>        
#> 1 kb_27   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 2 kb_42   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 3 kb_43   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 4 kb_45   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
```

Functions in `tidytracks` are able to automatically unwrap the column on
the fly, but if you plan extensive analysis, it will be faster if you
unwrap it explicitly before running further analyses:

``` r

shags_females_ud <- hr_tt_ud_unwrap(shags_females_ud)
shags_females_ud
#> # A tibble: 4 × 9
#>   bird_id method     h    xmin    ymin   xmax   ymax res ud                
#>   <fct>   <chr>    [m]   <dbl>   <dbl>  <dbl>  <dbl> [m] <named list>      
#> 1 kb_27   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 2 kb_42   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 3 kb_43   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
#> 4 kb_45   kde    1102. -39375. -27245. 43825. 57455. 100 <SpatRstr[,832,1]>
```

Home ranges can also be estimated with dynamic Brownian bridges, using
[`hr_tt_dbbmm()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md)
or
[`hr_tt_dbgb()`](https://evolecolgroup.github.io/tidytracks/dev/reference/hr_tt_dbbmm.md),
which require the suggested package `move2utils` (see their help pages,
and the [move2utils
website](https://move2universe.github.io/move2utils/)).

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
#> Bounding box:  xmin: -11645.31 ymin: 2208.374 xmax: 16084.11 ymax: 29209.63
#> Projected CRS: +proj=laea +lon_0=-68.0 +lat_0=-67.6 +units=m +datum=WGS84 +no_defs
#> # A tibble: 8 × 7
#>   bird_id method type      n level      area                            geometry
#> * <fct>   <chr>  <chr> <dbl> <dbl>     [m^2]                  <MULTIPOLYGON [m]>
#> 1 kb_27   locoh  k        10  0.95  4448659. (((7491.701 4906.184, 7313.458 432…
#> 2 kb_27   locoh  k        10  0.5     55946. (((7491.701 4906.184, 7439.958 498…
#> 3 kb_42   locoh  k        10  0.95  2546335. (((-9957.505 7633.437, -10063.01 7…
#> 4 kb_42   locoh  k        10  0.5      4869. (((-10027.9 7721.953, -9965.585 77…
#> 5 kb_43   locoh  k        10  0.95  1694036. (((9008.668 5296.045, 9433.563 576…
#> 6 kb_43   locoh  k        10  0.5     35762. (((8731.46 4613.517, 8755.622 4561…
#> 7 kb_45   locoh  k        10  0.95 44477854. (((16084.11 29166.88, 16024.19 291…
#> 8 kb_45   locoh  k        10  0.5     16837. (((16084.11 29166.88, 16024.19 291…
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
