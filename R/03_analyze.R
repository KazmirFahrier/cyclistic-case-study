# =============================================================================
# 03_analyze.R
# Descriptive analysis comparing members vs casual riders.
# Output: data/processed/summary_*.csv files
# =============================================================================

library(tidyverse)
library(here)
library(scales)

trips <- readRDS(here("data", "processed", "trips_clean.rds")) |>
  # Divvy renamed Streeter Dr & Grand Ave to Navy Pier on July 24-25, 2025. The
  # position and the station code (CHI01747) stayed the same, so count it once.
  # The smaller "Streeter Dr/Grand Ave" dock nearby had its own code, so it stays
  # separate.
  mutate(start_station_name = if_else(
    start_station_name %in% c("Streeter Dr & Grand Ave", "NAVY PIER"),
    "Navy Pier", start_station_name
  ))

# -----------------------------------------------------------------------------
# 1. Headline numbers
# -----------------------------------------------------------------------------
overview <- trips |>
  group_by(member_casual) |>
  summarise(
    rides            = n(),
    avg_ride_min     = mean(ride_length_min),
    median_ride_min  = median(ride_length_min),
    max_ride_min     = max(ride_length_min),
    .groups = "drop"
  ) |>
  mutate(share_of_rides = rides / sum(rides))

write_csv(overview, here("data", "processed", "summary_overview.csv"))
print(overview)

# -----------------------------------------------------------------------------
# 2. Day-of-week pattern
# -----------------------------------------------------------------------------
by_dow <- trips |>
  group_by(member_casual, day_of_week) |>
  summarise(
    rides        = n(),
    avg_ride_min = mean(ride_length_min),
    .groups = "drop"
  )

write_csv(by_dow, here("data", "processed", "summary_by_dow.csv"))

# -----------------------------------------------------------------------------
# 3. Hour-of-day pattern
# -----------------------------------------------------------------------------
by_hour <- trips |>
  group_by(member_casual, hour_of_day) |>
  summarise(rides = n(), .groups = "drop")

write_csv(by_hour, here("data", "processed", "summary_by_hour.csv"))

# -----------------------------------------------------------------------------
# 4. Seasonality / monthly trend
# -----------------------------------------------------------------------------
by_month <- trips |>
  group_by(member_casual, month) |>
  summarise(rides = n(), .groups = "drop")

write_csv(by_month, here("data", "processed", "summary_by_month.csv"))

by_season <- trips |>
  group_by(member_casual, season) |>
  summarise(
    rides        = n(),
    avg_ride_min = mean(ride_length_min),
    .groups = "drop"
  )

write_csv(by_season, here("data", "processed", "summary_by_season.csv"))

# -----------------------------------------------------------------------------
# 5. Bike type preference
# -----------------------------------------------------------------------------
by_bike <- trips |>
  group_by(member_casual, rideable_type) |>
  summarise(rides = n(), .groups = "drop") |>
  group_by(member_casual) |>
  mutate(share = rides / sum(rides)) |>
  ungroup()

write_csv(by_bike, here("data", "processed", "summary_by_bike.csv"))

length_by_bike <- trips |>
  group_by(member_casual, rideable_type) |>
  summarise(
    rides           = n(),
    avg_ride_min    = mean(ride_length_min),
    median_ride_min = median(ride_length_min),
    .groups = "drop"
  )

write_csv(length_by_bike,
          here("data", "processed", "summary_length_by_bike.csv"))

# -----------------------------------------------------------------------------
# 6. Top start stations for casual riders (conversion-targeting opportunity)
# -----------------------------------------------------------------------------
top_casual_stations <- trips |>
  filter(member_casual == "casual", !is.na(start_station_name)) |>
  count(start_station_name, sort = TRUE) |>
  slice_head(n = 15)

write_csv(top_casual_stations,
          here("data", "processed", "top_casual_stations.csv"))

# -----------------------------------------------------------------------------
# 7. How concentrated is each group? Share of rides at its own top 15 stations
# -----------------------------------------------------------------------------
station_share <- trips |>
  count(member_casual, start_station_name, name = "n", sort = TRUE) |>
  group_by(member_casual) |>
  summarise(
    rides              = sum(n),
    rides_with_station = sum(n[!is.na(start_station_name)]),
    top_15_rides       = sum(head(n[!is.na(start_station_name)], 15)),
    .groups = "drop"
  ) |>
  mutate(
    share_with_station = rides_with_station / rides,
    top_15_share       = top_15_rides / rides_with_station
  )

write_csv(station_share,
          here("data", "processed", "summary_station_share.csv"))

message("Analysis complete. Summaries written to data/processed/")
