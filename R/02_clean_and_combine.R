# =============================================================================
# 02_clean_and_combine.R
# Combine 12 monthly CSVs, clean, and engineer analysis columns.
# Output: data/processed/trips_clean.rds
#         data/processed/summary_cleaning.csv
# =============================================================================

library(tidyverse)
library(lubridate)
library(here)
library(janitor)

# Study window. Divvy files a ride under the month it ended in, so the November
# 2024 file also holds a few rides that started on October 31.
window_start <- ymd("2024-11-01", tz = "UTC")
window_end   <- ymd("2025-11-01", tz = "UTC")

raw_dir <- here("data", "raw")
csv_files <- list.files(raw_dir, pattern = "divvy-tripdata\\.csv$", full.names = TRUE)
stopifnot(length(csv_files) == 12)

message("Reading ", length(csv_files), " files ...")

# Set every column type by name. Station IDs mix digits and text. If a month
# ever held only digits, read_csv would guess a number and the files would no
# longer stack. No month in this window does, so this is a safeguard.
col_types <- cols(
  ride_id            = col_character(),
  rideable_type      = col_character(),
  started_at         = col_datetime(format = ""),
  ended_at           = col_datetime(format = ""),
  start_station_name = col_character(),
  start_station_id   = col_character(),
  end_station_name   = col_character(),
  end_station_id     = col_character(),
  start_lat          = col_double(),
  start_lng          = col_double(),
  end_lat            = col_double(),
  end_lng            = col_double(),
  member_casual      = col_character()
)

trips_raw <- csv_files |>
  map_dfr(~ read_csv(.x, col_types = col_types, progress = FALSE)) |>
  clean_names()

n_raw <- nrow(trips_raw)

# This window has no repeated ride IDs. Other windows do, at the border between
# two monthly files.
trips_raw <- trips_raw |> distinct(ride_id, .keep_all = TRUE)

message("Combined rows: ", scales::comma(n_raw))

# -----------------------------------------------------------------------------
# Cleaning
# -----------------------------------------------------------------------------
trips <- trips_raw |>
  mutate(
    ride_length_min = as.numeric(difftime(ended_at, started_at, units = "mins")),
    day_of_week     = wday(started_at, label = TRUE, abbr = FALSE,
                           week_start = 1, locale = "C"),
    hour_of_day     = hour(started_at),
    month           = floor_date(started_at, unit = "month"),
    season = case_when(
      month(started_at) %in% c(12, 1, 2)  ~ "Winter",
      month(started_at) %in% c(3, 4, 5)   ~ "Spring",
      month(started_at) %in% c(6, 7, 8)   ~ "Summer",
      month(started_at) %in% c(9, 10, 11) ~ "Fall"
    ),
    season = factor(season, levels = c("Winter", "Spring", "Summer", "Fall"))
  ) |>
  # Drop rides under 1 min (false starts/re-docks) and over 24 hrs (likely lost
  # bikes per Divvy documentation). Drop rows with missing timestamps.
  filter(
    !is.na(started_at), !is.na(ended_at),
    started_at >= window_start, started_at < window_end,
    ride_length_min >= 1,
    ride_length_min <= 1440,
    member_casual %in% c("member", "casual")
  )

removed <- n_raw - nrow(trips)
message("Removed ", scales::comma(removed),
        " rows (", scales::percent(removed / n_raw, 0.1), ")")
message("Final rows: ", scales::comma(nrow(trips)))

write_csv(
  tibble(rows_read = n_raw, rows_removed = removed, rows_kept = nrow(trips),
         share_removed = removed / n_raw),
  here("data", "processed", "summary_cleaning.csv")
)

# Save the cleaned dataset
saveRDS(trips, here("data", "processed", "trips_clean.rds"))
message("Saved -> data/processed/trips_clean.rds")
