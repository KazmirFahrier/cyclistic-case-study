# Cyclistic Bike-Share: How Members and Casual Riders Differ

**Author:** Kazmir Fahrier
**Role:** Junior Data Analyst, Cyclistic Marketing Analytics Team
**Date:** April 2026 (revised December 2026)
**Tools:** R · tidyverse · ggplot2

---

## 1. Business Task

Cyclistic's marketing director, Lily Moreno, believes future growth depends on converting **casual riders** (single-ride and full-day pass users) into **annual members**, who are significantly more profitable. To design a targeted conversion campaign, the marketing team needs a clear, evidence-backed answer to one question:

> **How do annual members and casual riders use Cyclistic bikes differently?**

This report answers that question using 12 months of historical trip data and translates the findings into three concrete recommendations the executive team can act on.

---

## 2. Data Sources

| Item | Detail |
|------|--------|
| Provider | Divvy / Lyft (Cyclistic is a fictional stand-in) |
| Period | November 2024 – October 2025 (12 months) |
| Files | 12 monthly CSVs from `divvy-tripdata.s3.amazonaws.com` |
| Volume | ~5M+ trip records, 13 fields each |
| License | [Divvy Data License Agreement](https://divvybikes.com/data-license-agreement) |
| PII | None — the files contain no rider identifiers |

**ROCCC check:** Reliable (operator-owned), Original (first-party), Comprehensive (all rides), Current (monthly updates), Cited (clear license). The data is fit for the business question.

**Known limitation:** Without rider-level identifiers, we cannot tell whether a "casual" rider is a one-time tourist or a repeat customer who could plausibly convert. This shapes how aggressively we can interpret station-level findings.

**Missing stations:** About 20% of rides have no start station name, because electric bikes can be parked away from a station. Station rankings cover the other 80%.

---

## 3. Data Preparation

All processing is in R using the tidyverse. The full pipeline lives in [`R/`](../R/) and runs end-to-end via `source("R/run_all.R")`.

**Cleaning steps (`R/02_clean_and_combine.R`):**

1. Read all 12 CSVs with explicit column types to avoid type-coercion errors when combining.
2. Combined into a single dataframe via `bind_rows`.
3. Engineered five analysis fields:
   - `ride_length_min` — duration in minutes
   - `day_of_week` — Monday … Sunday (ordered factor)
   - `hour_of_day` — 0–23
   - `month` — first day of the month
   - `season` — Winter / Spring / Summer / Fall
4. Removed rows where:
   - Either timestamp was missing
   - The ride started outside the study window (32 rides from October 31, 2024 that would otherwise be kept)
   - `ride_length_min < 1` (false starts and re-docks, per Divvy documentation)
   - `ride_length_min > 1440` (>24 hr — likely lost or stolen bikes)
   - `member_casual` was not "member" or "casual"

These filters drop 148,221 of 5,569,279 records (2.7%) and keep 5,421,058.

One station needed a correction in the analysis step. Divvy renamed Streeter Dr & Grand Ave to Navy Pier in late July 2025, without moving it. Both names are counted as Navy Pier.

The generated chart PNGs referenced below are included in the repository. The
full cleaned dataset artifact `data/processed/trips_clean.rds` is regenerated
locally because it is too large to store in Git.

---

## 4. Analysis & Findings

### Finding 1 — Casual rides average about 65% longer than member rides

Members average around **12 minutes** per ride; casual riders average about **20 minutes** (19.9 against 12.1). The averages are pulled up by a small number of long rides, so the typical gap is smaller: the median casual ride is 11.9 minutes against 8.7, or 37% longer. The gap holds every day of the week and is widest on weekends. This is the single most important behavioral signal in the dataset: it strongly suggests members use bikes as a **transportation tool** while casuals use them as a **leisure activity**.

![Average ride length by day](../output/figures/02_avg_length_by_dow.png)

### Finding 2 — Members commute, casuals cruise

The hourly pattern makes the use-case difference unmistakable:

- **Members** show a classic two-peak commute curve at **8 AM** and **5 PM**.
- **Casuals** build through the day to a single peak at **5 PM**, with only a small bump in the morning.

![Rides by hour of day](../output/figures/03_rides_by_hour.png)

By day of week, members lead on all seven days. Casual ride volume jumps on Saturday and Sunday and comes close: 89% of member volume on Saturday and 84% on Sunday, against 39–44% from Monday to Thursday.

![Rides by day of week](../output/figures/01_rides_by_dow.png)

### Finding 3 — Both groups are seasonal, but casuals swing harder

Both segments peak in summer (June–August) and bottom out in January–February. The casual-rider curve is much steeper: August has about 14× the casual rides of January, versus 4× for members. This means **summer is the high-leverage conversion window**.

![Monthly rides](../output/figures/04_rides_by_month.png)

### Finding 4 — The busiest casual stations are on or near the lakefront

The top 15 casual start stations are led by Navy Pier, the DuSable Lake Shore Dr stations, Michigan Ave & Oak St, and Millennium Park, all leisure/tourist locations. Casual riding is somewhat more concentrated than member riding: each group's own top 15 stations hold 17% of casual rides and 11% of member rides with a known start station. Most casual rides still begin elsewhere.

![Top casual stations](../output/figures/06_top_casual_stations.png)

### Finding 5 — Bike-type preferences differ modestly

Casual riders are slightly more likely than members to choose electric bikes (64% of rides against 62%). The larger difference is in ride length: on classic bikes casual rides average 28.9 minutes against 13.3, while on electric bikes the gap is small (14.9 against 11.3). Useful for product/inventory teams but not the primary marketing lever.

![Bike type](../output/figures/05_bike_type.png)

---

## 5. Summary

| Dimension | Members | Casual riders |
|-----------|--------:|--------------:|
| Avg ride length | ~12 min | ~20 min |
| Peak hours | 8 AM, 5 PM | 5 PM |
| Peak days | Tue–Thu | Sat, Sun |
| Peak season | Summer (4× January) | Summer (14× January) |
| Top 15 stations (share of rides with a known start) | 11% | 17%, mostly lakefront/tourist stations |
| Dominant use case | Commuting | Leisure / sightseeing |

Members and casual riders aren't slightly different versions of the same customer — they are using the same product for **fundamentally different jobs**. Any conversion strategy that treats them as the same customer with different price tolerance will underperform.

---

## 6. Top Three Recommendations

### 1. Launch a "Weekend & Leisure" membership tier

A standard annual membership is built for daily commuters. Casual riders ride long, on weekends, in summer — they don't see themselves in that product. A lower-priced **Weekend Membership** (Fri–Sun unlimited rides up to 60 minutes, valid March–October) would sell against a need casual riders demonstrably already have.

The price has two limits. Two to three day passes cost about $40–$60 a month, but the full annual membership is only $143.90 a year. Over eight months, a weekend tier costs less than that only below about **$18 a month** ($143.90 ÷ 8). Because it has to be that cheap, the test should also track how many current members switch down to it. Prices are Divvy list prices from December 2026.

### 2. Run geo-targeted summer campaigns at the top 15 casual stations

The top casual stations are physical, repeatable, high-traffic touchpoints. Recommended actions:

- In-app push notifications when a casual rider docks at one of these stations: *"You've spent $X on day passes this month — see what a Weekend Membership would have cost."*
- Static signage at the docks themselves with QR-code conversion offers.
- Concentrate paid social geo-fences on these station footprints, May through September.

### 3. Time the conversion push to the May–July ramp

Casual ridership roughly triples between April and July. A rider who joins in May has the whole summer ahead to use the membership, while for one who joins in August most of it is over. Marketing spend should be **front-loaded in spring**, not spread evenly across the year, with the offer message focused on cost-per-ride math rather than commuting benefits.

---

## 7. Next Steps & Suggested Future Data

- **A/B test** the Weekend Membership price point with a holdout group before full launch.
- **Acquire weather data** (NOAA Chicago) to separate seasonality from weather effects and refine campaign timing.
- **Add anonymized rider-level identifiers** so we can distinguish one-time tourists (low conversion potential) from repeat casual riders (high potential) — this is the single biggest analytical gap in the current dataset.
- **Survey casual riders** at top stations to validate the "leisure vs. commute" framing with stated-preference data.

---

*Code, charts, and reproducible pipeline:* [github.com/KazmirFahrier/cyclistic-case-study](https://github.com/KazmirFahrier/cyclistic-case-study)
