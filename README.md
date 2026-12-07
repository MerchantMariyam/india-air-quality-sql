# India Air Quality Analysis (SQL)

How bad is India's air, where is it worst, and did the 2020 COVID lockdown make it cleaner? I built a MySQL database from CPCB air quality data and answered 30+ questions with SQL.

## Dataset
- [Air Quality Data in India (2015–2020)](https://www.kaggle.com/datasets/rohanrao/air-quality-data-in-india) on Kaggle
- 3 tables:
  - `stations`: 231 monitoring stations
  - `station_day`: 108,035 daily readings per station
  - `city_day`: 29,531 daily readings per city, across 26 cities

## Database design
![ER Diagram](AQI_ER_diagram.png)

- Primary keys: `stations(stationid)`, `station_day(stationid, date)`, `city_day(city, date)`
- Foreign key: `station_day.stationid` → `stations.stationid`

## Data quality
- AQI is missing in 19.4% of station-days and 15.9% of city-days.
- I loaded empty values as NULL (not 0) using NULLIF, so averages are not pulled down by fake "clean air" values.
- 120 of the 231 stations have no readings at all.

## Key findings
- **Lockdown effect:** between 25 Mar and 31 May 2020, AQI fell in 18 of 19 cities compared with the same dates in 2019. Delhi fell 44.4% and Ahmedabad 76.7%.
- **Most polluted city:** Ahmedabad was the most polluted city every year from 2016 to 2020, with Poor or worse air on 81.9% of its days.
- **Winter is the worst season:** November is the most polluted month (average AQI 241.7), more than double July (111.9).
- **Longest bad-air streak:** Patna had 91 days in a row of Very Poor or Severe air (Nov 2015 to Feb 2016).
- **Delhi is improving:** its share of Poor or worse days fell every year, from 85.8% in 2015 to 53.2% in 2019.
- **Data issue spotted:** Ahmedabad has the highest AQI but only half of Delhi's PM2.5, and one day shows an AQI of 2,049, so its readings are worth checking.

## SQL concepts used
Joins (INNER, LEFT), GROUP BY / HAVING, CASE WHEN, subqueries, CTEs, window functions (RANK, DENSE_RANK, ROW_NUMBER, LAG, moving averages, running totals), date functions, views, primary and foreign keys, LOAD DATA

## How to run
1. Download the CSV files from Kaggle.
2. In `AQI_setup.sql`, change `path/to/...` to your folder, then run it to create and load the tables. (Load `stations.csv` with MySQL Workbench's Table Data Import Wizard.)
3. Run the queries in `aqi_analysis.sql`.

## Files
- `AQI_setup.sql`: tables, data loading, keys and data quality checks
- `aqi_analysis.sql`: all questions, queries and insights
- `AQI_ER_diagram.png`: database diagram

## Tools
MySQL, MySQL Workbench
