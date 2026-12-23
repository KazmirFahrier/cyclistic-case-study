# =============================================================================
# 05_web_charts.R
# Draw the five charts on the web page from the summary CSVs.
# Each chart is written into index.html between its two marker comments, for
# example <!-- chart:ride-length --> and <!-- /chart:ride-length -->.
# Do not edit the SVG by hand: the next run replaces it.
# =============================================================================

library(tidyverse)
library(lubridate)
library(here)
library(scales)

page <- here("index.html")

summary_csv <- function(name) {
  read_csv(here("data", "processed", name), show_col_types = FALSE)
}

# -----------------------------------------------------------------------------
# Drawing helpers. The plot area is x 60-620 and y 60-300 in a 640 x 360 box.
# -----------------------------------------------------------------------------
left <- 60; right <- 620; top <- 60; bottom <- 300

num <- function(x) format(round(x, 1), trim = TRUE, nsmall = 0, scientific = FALSE)

y_pos <- function(value, max_value) {
  bottom - value / max_value * (bottom - top)
}

text_at <- function(x, y, label, class = "axis-text", anchor = "middle") {
  label <- str_replace_all(label, "&", "&amp;")
  str_glue('<text class="{class}" x="{num(x)}" y="{num(y)}" text-anchor="{anchor}">{label}</text>')
}

y_axis <- function(ticks, labels, title) {
  max_value <- max(ticks)
  y <- y_pos(ticks, max_value)
  c(
    str_glue('<line class="{if_else(ticks == 0, "axis", "grid-line")}" x1="{left}" x2="{right}" y1="{num(y)}" y2="{num(y)}"/>'),
    text_at(left - 10, y + 4, labels, anchor = "end"),
    str_glue('<text class="axis-text" x="14" y="180" transform="rotate(-90 14 180)" text-anchor="middle">{title}</text>')
  )
}

svg <- function(body, label, height = 360) {
  c(
    str_glue('<svg class="chart" viewBox="0 0 640 {height}" role="img" aria-label="{label}">'),
    paste0("  ", body),
    "</svg>"
  )
}

# Pairs of bars for the seven days, members first
day_bars <- function(data, value, max_value) {
  days <- c("Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday")
  unlist(imap(days, function(day, i) {
    x <- left + 20 + (i - 1) * 75
    bar <- function(rider, dx) {
      v <- data |> filter(day_of_week == day, member_casual == rider) |> pull({{ value }})
      y <- y_pos(v, max_value)
      str_glue('<rect class="bar-{rider} grow-bar" x="{dx}" y="{num(y)}" width="22" height="{num(bottom - y)}"/>')
    }
    c(
      str_glue('<g transform="translate({x},0)">{bar("member", 0)}{bar("casual", 24)}</g>'),
      text_at(x + 23, 320, str_sub(day, 1, 3),
              class = if_else(i >= 6, "axis-text bold", "axis-text"))
    )
  }))
}

# A line with a light fill below it for each rider type
lines <- function(data, x, value, max_value) {
  unlist(map(c("member", "casual"), function(rider) {
    d <- data |> filter(member_casual == rider)
    points <- str_c(num(x), ",", num(y_pos(pull(d, {{ value }}), max_value)), collapse = " L")
    c(
      str_glue('<path class="area-{rider}" d="M{points} L{right},{bottom} L{left},{bottom} Z"/>'),
      str_glue('<path class="line-{rider} draw-on-view" d="M{points}"/>')
    )
  }))
}

by_dow <- summary_csv("summary_by_dow.csv")

# -----------------------------------------------------------------------------
# Chart 1 — Average ride length by day
# -----------------------------------------------------------------------------
ticks <- seq(0, 25, 5)
labels_1 <- by_dow |>
  filter(day_of_week %in% c("Saturday", "Sunday")) |>
  mutate(
    # keep the member label clear of the taller casual bar beside it
    x = left + 20 + if_else(day_of_week == "Saturday", 5, 6) * 75 +
      if_else(member_casual == "member", 21, 35),
    anchor = if_else(member_casual == "member", "end", "middle"),
    y = y_pos(avg_ride_min, max(ticks)) - 6
  )

ride_length <- svg(
  c(
    y_axis(ticks, ticks, "avg minutes"),
    day_bars(by_dow, avg_ride_min, max(ticks)),
    text_at(labels_1$x, labels_1$y, number(labels_1$avg_ride_min, 0.1),
            class = "data-label", anchor = labels_1$anchor)
  ),
  "Average ride length in minutes by day of week. Casual rides are longer than member rides on all seven days."
)

# -----------------------------------------------------------------------------
# Chart 2 — Rides by hour
# -----------------------------------------------------------------------------
by_hour <- summary_csv("summary_by_hour.csv") |> arrange(member_casual, hour_of_day)
ticks <- seq(0, 400000, 100000)
hour_x <- function(h) left + h * (right - left) / 23
hour_name <- function(h) {
  str_c(if_else(h %% 12 == 0, 12, h %% 12), if_else(h < 12, " AM", " PM"))
}

peaks <- bind_rows(
  by_hour |> filter(member_casual == "member", hour_of_day < 12) |> slice_max(rides, n = 1),
  by_hour |> filter(member_casual == "member", hour_of_day >= 12) |> slice_max(rides, n = 1),
  by_hour |> filter(member_casual == "casual") |> slice_max(rides, n = 1)
) |>
  mutate(x = hour_x(hour_of_day), y = y_pos(rides, max(ticks)))

rides_by_hour <- svg(
  c(
    y_axis(ticks, if_else(ticks == 0, "0", str_c(ticks / 1000, "K")), "rides in the year"),
    lines(by_hour, hour_x(0:23), rides, max(ticks)),
    text_at(peaks$x, peaks$y - 10, str_c(hour_name(peaks$hour_of_day), " peak"), class = "annotation"),
    text_at(hour_x(c(0, 4, 8, 12, 16, 20, 23)), 320, c(0, 4, 8, 12, 16, 20, 23)),
    text_at(340, 345, "hour of day")
  ),
  "Rides by hour of day. Members peak in the morning and in the early evening. Casual riders build to one early evening peak."
)

# -----------------------------------------------------------------------------
# Chart 3 — Rides by day
# -----------------------------------------------------------------------------
ticks <- seq(0, 600000, 200000)

rides_by_day <- svg(
  c(
    y_axis(ticks, if_else(ticks == 0, "0", str_c(ticks / 1000, "K")), "rides in the year"),
    day_bars(by_dow, rides, max(ticks)),
    '<line x1="442" x2="442" y1="50" y2="300" stroke="#B8AC92" stroke-dasharray="3 4" stroke-width="1"/>',
    text_at(434, 50, "weekdays", class = "annotation", anchor = "end"),
    text_at(450, 50, "weekend", class = "annotation", anchor = "start")
  ),
  "Number of rides by day of week. Members ride more on all seven days, and casual riders come closest on Saturday and Sunday."
)

# -----------------------------------------------------------------------------
# Chart 4 — Rides by month
# -----------------------------------------------------------------------------
by_month <- summary_csv("summary_by_month.csv") |>
  mutate(month = as.Date(month)) |>
  arrange(member_casual, month)
months <- sort(unique(by_month$month))
month_x <- left + (seq_along(months) - 1) * (right - left) / (length(months) - 1)
ramp <- month_x[month(months) %in% 5:7]
ticks <- seq(0, 500000, 100000)

rides_by_month <- svg(
  c(
    str_glue('<rect x="{num(min(ramp))}" y="50" width="{num(max(ramp) - min(ramp))}" height="250" fill="#F6E27A" opacity="0.28"/>'),
    y_axis(ticks, if_else(ticks == 0, "0", str_c(ticks / 1000, "K")), "rides in the month"),
    lines(by_month, month_x, rides, max(ticks)),
    text_at(mean(range(ramp)), 44, "may → jul", class = "annotation"),
    text_at(month_x, 320, str_sub(month.abb[month(months)], 1, 1)),
    text_at(340, 345, str_c("month (", month.abb[month(min(months))], " ", year(min(months)), " – ",
                            month.abb[month(max(months))], " ", year(max(months)), ")"))
  ),
  "Rides by month. Both groups are lowest in January and highest in August, and casual riding rises much more steeply."
)

# -----------------------------------------------------------------------------
# Chart 5 — Top casual start stations
# -----------------------------------------------------------------------------
stations <- summary_csv("top_casual_stations.csv") |>
  slice_head(n = 10) |>
  mutate(
    label = str_replace(start_station_name, "DuSable Lake Shore Dr", "DuSable LSD"),
    width = n / max(n) * 310,
    y     = 30 + (row_number() - 1) * 32
  )

top_stations <- svg(
  c(
    text_at(240, stations$y + 15, stations$label,
            class = if_else(stations$y == 30, "axis-text bold", "axis-text"), anchor = "end"),
    str_glue('<rect class="bar-casual grow-barh" x="250" y="{num(stations$y)}" width="{num(stations$width)}" height="22"/>'),
    text_at(256 + stations$width, stations$y + 15, comma(stations$n), class = "data-label", anchor = "start"),
    '<line class="axis" x1="250" x2="250" y1="20" y2="350"/>',
    text_at(430, 370, "casual rides started (10 busiest stations)")
  ),
  "The ten busiest start stations for casual riders, led by Navy Pier.",
  height = 380
)

# -----------------------------------------------------------------------------
# Write the charts into the page
# -----------------------------------------------------------------------------
insert_chart <- function(html, name, chart) {
  open  <- str_c("<!-- chart:", name, " -->")
  close <- str_c("<!-- /chart:", name, " -->")
  stopifnot(str_count(html, fixed(open)) == 1, str_count(html, fixed(close)) == 1)
  before <- str_split_fixed(html, fixed(open), 2)[, 1]
  after  <- str_split_fixed(html, fixed(close), 2)[, 2]
  body   <- str_c("        ", chart, collapse = "\n")
  str_c(before, open, "\n", body, "\n        ", close, after)
}

read_file(page) |>
  insert_chart("ride-length", ride_length) |>
  insert_chart("rides-by-hour", rides_by_hour) |>
  insert_chart("rides-by-day", rides_by_day) |>
  insert_chart("rides-by-month", rides_by_month) |>
  insert_chart("top-stations", top_stations) |>
  write_file(page)

message("Wrote five charts into index.html")
