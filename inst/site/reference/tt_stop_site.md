# Stop local bundled package website servers

Stops any background 'httpuv' web servers started by
[`tt_browse_site()`](tt_browse_site.md). Servers also stop automatically
when the R session ends.

## Usage

``` r
tt_stop_site()
```

## Value

The number of servers stopped, invisibly.

## See also

[`tt_browse_site()`](tt_browse_site.md)

## Examples

``` r
tt_stop_site()
```
