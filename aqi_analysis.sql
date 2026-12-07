-- India Air Quality Analysis (2015-2020): analysis queries
-- Author: Mariyam Merchant
-- Run AQI_setup.sql first.

use aqi;

-- DATA COVERAGE AND QUALITY

-- A1. For each city, show the first date, last date and number of days of data in city_day.
SELECT city,
       MIN(`date`) AS first_date,
       MAX(`date`) AS last_date,
       DATEDIFF(MAX(`date`), MIN(`date`)) + 1 AS span_days,
       COUNT(*) AS days_with_data,
       DATEDIFF(MAX(`date`), MIN(`date`)) + 1 - COUNT(*) AS missing_days
FROM city_day
GROUP BY city
ORDER BY first_date, city;
-- city_day has 26 cities and 29,531 rows. All cities end on 2020-07-01, but they start on different dates (2015-01-01 to 2020-03-11).
-- 6 cities (Ahmedabad, Bengaluru, Chennai, Delhi, Lucknow, Mumbai) have the full 2,009 days. Aizawl has only 113.
-- 12 of the 26 cities have less than 1,000 days of data.
-- No city has missing dates (missing_days = 0), so missing data is only NULL values inside the rows.
-- Because coverage is so different, I compare cities year by year or over the same dates.

-- A2. For each city, what percentage of days have a missing AQI? Show the 10 worst.
SELECT city,
       COUNT(*) AS total_days,
       SUM(aqi IS NULL) AS missing_aqi_days,
       ROUND(SUM(aqi IS NULL) * 100.0 / COUNT(*), 2) AS pct_missing
FROM city_day
GROUP BY city
ORDER BY pct_missing DESC
LIMIT 10;
-- Mumbai is missing AQI on 61.42% of its days (1,234 of 2,009), the only city above 50%.
-- Next are Jorapokhar (34.05%), Shillong (33.87%) and Ahmedabad (33.60%).
-- So Mumbai's and Ahmedabad's averages are based on far fewer days than their date range.

-- A3. How many stations does each state have, and how many of them have no rows at all in station_day?
SELECT s.state,
       COUNT(*) AS total_stations,
       SUM(sd.stationid IS NULL) AS stations_without_data
FROM stations s
LEFT JOIN (SELECT DISTINCT stationid FROM station_day) sd
       ON sd.stationid = s.stationid
GROUP BY s.state
ORDER BY total_stations DESC;
-- The stations table has 231 stations in 21 states/UTs, but 120 of them (51.9%) have no data in station_day.
-- All 38 Delhi stations have data. Haryana (25 of 29), Madhya Pradesh (15 of 16) and Punjab (7 of 8) have the most stations with no data.

-- OVERALL POLLUTION PICTURE

-- B1. Which 10 cities have the highest average AQI? Which 5 have the lowest?
SELECT city, ROUND(AVG(aqi), 1) AS avg_aqi, COUNT(aqi) AS days_with_aqi
FROM city_day
GROUP BY city
ORDER BY avg_aqi DESC
LIMIT 10;

SELECT city, ROUND(AVG(aqi), 1) AS avg_aqi, COUNT(aqi) AS days_with_aqi
FROM city_day
GROUP BY city
HAVING COUNT(aqi) > 0
ORDER BY avg_aqi ASC
LIMIT 5;
-- Ahmedabad has the highest average AQI (452.1), 1.74 times Delhi (259.5) at no. 2. Patna, Gurugram and Lucknow come next.
-- Aizawl has the lowest (34.8), but from only 111 days. Among cities with 1,000+ days, Thiruvananthapuram is the cleanest (75.9).

-- B2. What share (%) of all city-days falls into each AQI bucket?
SELECT aqi_bucket,
       COUNT(*) AS days,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct
FROM city_day
WHERE aqi_bucket IS NOT NULL
GROUP BY aqi_bucket
ORDER BY FIELD(aqi_bucket, 'Good', 'Satisfactory', 'Moderate', 'Poor', 'Very Poor', 'Severe');
-- Of the 24,850 days with a bucket, most were Satisfactory (33.09%) or Moderate (35.53%).
-- Only 5.40% were Good, while 25.97% were Poor or worse.
-- Severe days (1,338) were almost as common as Good days (1,341).

-- B3. Show India's average AQI for each year. Is air getting better or worse?
SELECT YEAR(`date`) AS yr, ROUND(AVG(aqi), 1) AS avg_aqi, COUNT(DISTINCT city) AS cities
FROM city_day
GROUP BY YEAR(`date`)
ORDER BY yr;

SELECT YEAR(`date`) AS yr, ROUND(AVG(aqi), 1) AS avg_aqi
FROM city_day
WHERE city IN ('Ahmedabad', 'Bengaluru', 'Chennai', 'Delhi', 'Lucknow', 'Mumbai')
GROUP BY YEAR(`date`)
ORDER BY yr;
-- Across all cities, AQI fell from 212.5 in 2015 to 113.5 in 2020, but the number of cities went from 9 to 26, so this is not a fair comparison.
-- For the 6 cities with full data, AQI did not fall every year: 217.6 (2015), 188.8 (2017), a peak of 240.9 (2018), then 207.1 (2019).
-- 2020 is the lowest (140.1), but it has no data after 1 July, so the bad winter months are missing.

-- B4. Which month of the year has the worst average AQI across all cities, and which has the best?
SELECT MONTH(`date`) AS month_no, MONTHNAME(`date`) AS month_name,
       ROUND(AVG(aqi), 1) AS avg_aqi
FROM city_day
GROUP BY MONTH(`date`), MONTHNAME(`date`)
ORDER BY avg_aqi DESC;
-- November is the worst month (241.7), 2.16 times July (111.9), the cleanest.
-- November, January and December are the top 3, all above 225. June to September are the cleanest months.

-- BAD-AIR DAYS AND SEASONS

-- C1. For each city, what percentage of its days were 'Poor', 'Very Poor' or 'Severe'?
SELECT city,
       COUNT(*) AS days_with_bucket,
       SUM(aqi_bucket IN ('Poor', 'Very Poor', 'Severe')) AS poor_or_worse_days,
       ROUND(SUM(aqi_bucket IN ('Poor', 'Very Poor', 'Severe')) * 100.0 / COUNT(*), 2) AS pct_poor_or_worse
FROM city_day
WHERE aqi_bucket IS NOT NULL
GROUP BY city
ORDER BY pct_poor_or_worse DESC;
-- Ahmedabad had Poor or worse air on 81.86% of its days. Delhi (65.08%), Patna (53.53%) and Gurugram (51.82%) were also above half.
-- Aizawl, Coimbatore, Ernakulam and Shillong never had a Poor or worse day.
-- Among the big cities, Bengaluru (2.15%) and Hyderabad (3.78%) had the fewest bad days.

-- C2. Group months into seasons and show average AQI per season.
SELECT CASE
           WHEN MONTH(`date`) IN (12, 1, 2) THEN 'Winter'
           WHEN MONTH(`date`) IN (3, 4, 5)  THEN 'Summer'
           WHEN MONTH(`date`) BETWEEN 6 AND 9 THEN 'Monsoon'
           ELSE 'Post-monsoon'
       END AS season,
       ROUND(AVG(aqi), 1) AS avg_aqi,
       COUNT(aqi) AS days_with_aqi
FROM city_day
GROUP BY season
ORDER BY avg_aqi DESC;
-- Winter is the worst season (220.6), almost double the Monsoon (115.6).
-- Post-monsoon (215.5) is nearly as bad as Winter, and Summer (147.7) is in between.

-- C3. Compare average AQI on weekdays vs weekends for each city.
SELECT city,
       ROUND(AVG(CASE WHEN DAYOFWEEK(`date`) IN (1, 7) THEN aqi END), 1) AS weekend_avg,
       ROUND(AVG(CASE WHEN DAYOFWEEK(`date`) NOT IN (1, 7) THEN aqi END), 1) AS weekday_avg,
       ROUND(AVG(CASE WHEN DAYOFWEEK(`date`) NOT IN (1, 7) THEN aqi END)
           - AVG(CASE WHEN DAYOFWEEK(`date`) IN (1, 7) THEN aqi END), 1) AS weekday_minus_weekend
FROM city_day
GROUP BY city
ORDER BY weekday_minus_weekend DESC;
-- In 22 of 26 cities, AQI is a little higher on weekdays than on weekends.
-- The gap is small almost everywhere (within ±7.3), except Ahmedabad, where weekdays are 16.3 points worse. In Delhi it is only 0.9.

-- C4. Pivot: one row per year, with a column counting days in each AQI bucket.
SELECT YEAR(`date`) AS yr,
       SUM(aqi_bucket = 'Good')         AS good,
       SUM(aqi_bucket = 'Satisfactory') AS satisfactory,
       SUM(aqi_bucket = 'Moderate')     AS moderate,
       SUM(aqi_bucket = 'Poor')         AS poor,
       SUM(aqi_bucket = 'Very Poor')    AS very_poor,
       SUM(aqi_bucket = 'Severe')       AS severe
FROM city_day
GROUP BY YEAR(`date`)
ORDER BY yr;
-- Good days went up every year, from 27 in 2015 to 412 in 2019, and 529 in just the first half of 2020.
-- Severe days were 7.94% of days in 2015 and 7.15% in 2018, then fell to 4.88% in 2019 and 0.86% in 2020.
-- More cities were added each year, so I read these as shares, not raw counts.

-- STATES AND STATIONS

-- D1. Join station_day with stations and show average AQI per state, highest first.
SELECT s.state,
       COUNT(DISTINCT s.stationid) AS stations,
       ROUND(AVG(sd.aqi), 1) AS avg_aqi
FROM station_day sd
JOIN stations s ON s.stationid = sd.stationid
GROUP BY s.state
ORDER BY avg_aqi DESC;
-- Gujarat has the highest average AQI (452.1, from one station), followed by Delhi (238.7, 38 stations), Uttar Pradesh (216.5), Bihar (215.6) and Haryana (211.0).
-- Mizoram (34.8), Meghalaya (53.8) and Kerala (79.7) have the cleanest air.
-- Some states have data from only one city: Gujarat is only Ahmedabad, Haryana only Gurugram, Uttar Pradesh only Lucknow and Bihar only Patna.

-- D2. List stations that exist in the stations table but have no data in station_day.
SELECT s.stationid, s.stationname, s.city, s.state, s.status
FROM stations s
LEFT JOIN station_day sd ON sd.stationid = s.stationid
WHERE sd.stationid IS NULL;
-- 120 stations are in the stations table but have no readings, including both Gaya stations (BR001, BR002) in Bihar.

-- D3. For each city, how many stations reported data, and how does its station_day average compare with city_day?
WITH st AS (
    SELECT s.city,
           COUNT(DISTINCT sd.stationid) AS stations_reporting,
           ROUND(AVG(sd.aqi), 1) AS avg_aqi_station_day
    FROM station_day sd
    JOIN stations s ON s.stationid = sd.stationid
    GROUP BY s.city
),
ct AS (
    SELECT city, ROUND(AVG(aqi), 1) AS avg_aqi_city_day
    FROM city_day
    GROUP BY city
)
SELECT st.city, st.stations_reporting, st.avg_aqi_station_day, ct.avg_aqi_city_day
FROM st
LEFT JOIN ct ON ct.city = st.city
ORDER BY st.stations_reporting DESC;
-- 11 cities have more than one station. Delhi has the most (38), then Bengaluru and Mumbai (10 each).
-- For single-station cities, both tables give the same average. For multi-station cities they differ (for example Delhi 238.7 vs 259.5).
-- So city_day is not a simple average of the stations, and I don't mix the two tables in one comparison.


-- CITIES VS NATIONAL AVERAGE

-- E1. Which cities have an average AQI higher than the national average?
SELECT city,
       ROUND(AVG(aqi), 1) AS avg_aqi,
       (SELECT ROUND(AVG(aqi), 1) FROM city_day) AS national_avg
FROM city_day
GROUP BY city
HAVING AVG(aqi) > (SELECT AVG(aqi) FROM city_day)
ORDER BY avg_aqi DESC;
-- Only 6 of 26 cities are above the national average of 166.5: Ahmedabad, Delhi, Patna, Gurugram, Lucknow and Talcher.
-- Talcher (172.9) is just above it, while Ahmedabad (452.1) is 2.7 times it.

-- E2. For each city, find its single worst day (highest AQI) and the date it happened.
WITH ranked AS (
    SELECT city, `date`, aqi,
           ROW_NUMBER() OVER (PARTITION BY city ORDER BY aqi DESC, `date`) AS rn
    FROM city_day
    WHERE aqi IS NOT NULL
)
SELECT city, `date` AS worst_date, aqi AS max_aqi
FROM ranked
WHERE rn = 1
ORDER BY max_aqi DESC;
-- Ahmedabad's worst day (2,049 on 2018-02-19) is more than double any other city's worst day (Guwahati, 956), so it may be a data error.
-- Guwahati, Hyderabad and Amritsar had their worst day in June to August, even though these are usually the cleanest months.
-- Delhi's worst day was 2016-11-07 (AQI 716).

-- E3. Using a CTE, compare each city's average PM2.5 with its average PM10 and show the ratio.
WITH pm AS (
    SELECT city,
           AVG(`pm2.5`) AS avg_pm25,
           AVG(pm10) AS avg_pm10,
           COUNT(*) AS days_both
    FROM city_day
    WHERE `pm2.5` IS NOT NULL AND pm10 IS NOT NULL
    GROUP BY city
)
SELECT city,
       ROUND(avg_pm25, 1) AS avg_pm25,
       ROUND(avg_pm10, 1) AS avg_pm10,
       ROUND(avg_pm25 / avg_pm10, 2) AS pm25_to_pm10,
       days_both
FROM pm
ORDER BY pm25_to_pm10 DESC;
-- Delhi has the highest PM2.5 (119.7) and PM10 (232.8).
-- The PM2.5 to PM10 ratio is highest in Coimbatore (0.77) and lowest in Talcher (0.36) and Mumbai (0.37).
-- Ahmedabad has the highest AQI, but its PM2.5 (49.0) is less than half of Delhi's, so its high AQI is not coming from PM. This looks odd and is worth checking.

-- CITY AND STATIONS RANKINGS

-- F1. Rank cities by average AQI within each year; show the top 3 most polluted cities per year.
WITH yearly AS (
    SELECT YEAR(`date`) AS yr, city, ROUND(AVG(aqi), 1) AS avg_aqi
    FROM city_day
    WHERE aqi IS NOT NULL
    GROUP BY YEAR(`date`), city
),
ranked AS (
    SELECT yearly.*,
           DENSE_RANK() OVER (PARTITION BY yr ORDER BY avg_aqi DESC) AS rnk
    FROM yearly
)
SELECT yr, rnk, city, avg_aqi
FROM ranked
WHERE rnk <= 3
ORDER BY yr, rnk;
-- Ahmedabad was the most polluted city every year from 2016 to 2020. Patna was top only in 2015 (350.6).
-- Only 4 cities ever made the top 3: Ahmedabad, Delhi, Patna and Gurugram.
-- Ahmedabad's worst year was 2018 (622.3), 2.5 times Delhi at no. 2.

-- F2. For each state, find the most polluted station (highest average AQI).
WITH st AS (
    SELECT s.state, s.stationname,
           ROUND(AVG(sd.aqi), 1) AS avg_aqi,
           COUNT(sd.aqi) AS days_with_aqi
    FROM station_day sd
    JOIN stations s ON s.stationid = sd.stationid
    WHERE sd.aqi IS NOT NULL
    GROUP BY s.state, s.stationid, s.stationname
),
ranked AS (
    SELECT st.*, RANK() OVER (PARTITION BY state ORDER BY avg_aqi DESC) AS rnk
    FROM st
)
SELECT state, stationname, avg_aqi, days_with_aqi
FROM ranked
WHERE rnk = 1
ORDER BY avg_aqi DESC;
-- Anand Vihar is Delhi's worst station (355.8 over 1,583 days), 117.1 points above Delhi's state average (238.7).
-- The worst stations in Lucknow (254.0) and Patna (251.1) are also well above their state averages.
-- Even the worst stations in Mizoram (34.8) and Meghalaya (53.8) are in the Good to Satisfactory range.


-- TRENDS OVER TIME 

-- F3. For Delhi, show average AQI per month and the change from the previous month.
WITH monthly AS (
    SELECT DATE_FORMAT(`date`, '%Y-%m') AS yr_month, ROUND(AVG(aqi), 1) AS avg_aqi
    FROM city_day
    WHERE city = 'Delhi'
    GROUP BY DATE_FORMAT(`date`, '%Y-%m')
)
SELECT yr_month, avg_aqi,
       LAG(avg_aqi) OVER (ORDER BY yr_month) AS prev_month_aqi,
       ROUND(avg_aqi - LAG(avg_aqi) OVER (ORDER BY yr_month), 1) AS change_from_prev
FROM monthly
ORDER BY yr_month;
-- Delhi's AQI fell 71.8 points from February to March 2015 (327.9 to 256.1).
-- In 2020, it went up 35.6 points from April (113.0) to May (148.6), then dropped in June (125.7).
-- July 2020 (101.0) is from just one day, because the data ends on 1 July.

-- F4. For each city, show average AQI per year and the % change from the previous year.
WITH yearly AS (
    SELECT city, YEAR(`date`) AS yr, AVG(aqi) AS avg_aqi
    FROM city_day
    WHERE aqi IS NOT NULL
    GROUP BY city, YEAR(`date`)
)
SELECT city, yr,
       ROUND(avg_aqi, 1) AS avg_aqi,
       ROUND((avg_aqi - LAG(avg_aqi) OVER (PARTITION BY city ORDER BY yr)) * 100
             / LAG(avg_aqi) OVER (PARTITION BY city ORDER BY yr), 1) AS pct_change
FROM yearly
ORDER BY city, yr;
-- Ahmedabad's AQI jumped 80.2% in 2017, rose another 11.4% in 2018 (to 622.3), then fell 17.0% in 2019.
-- Visakhapatnam went from +37.6% (2017) to -31.4% (2020, half year), so yearly averages can swing a lot.

-- F5. For Delhi, show daily AQI and a 7-day moving average.
SELECT `date`, aqi,
       ROUND(AVG(aqi) OVER (ORDER BY `date` ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS moving_avg_7
FROM city_day
WHERE city = 'Delhi'
ORDER BY `date`;
-- The moving average smooths out sudden jumps. On 2015-01-03, Delhi's AQI fell to 143 from 454 the day before, but the 7-day average stayed at 356.3.
-- On the last day (2020-07-01), AQI was 101, below the 7-day average of 135.1.

-- F6. For each year, show a running count of 'Severe' days in Delhi, month by month.
WITH monthly AS (
    SELECT YEAR(`date`) AS yr, MONTH(`date`) AS mn,
           SUM(CASE WHEN aqi_bucket = 'Severe' THEN 1 ELSE 0 END) AS severe_days
    FROM city_day
    WHERE city = 'Delhi'
    GROUP BY YEAR(`date`), MONTH(`date`)
)
SELECT yr, mn, severe_days,
       SUM(severe_days) OVER (PARTITION BY yr ORDER BY mn) AS severe_days_so_far
FROM monthly
ORDER BY yr, mn;
-- Delhi had the most Severe days in 2016 (85), more than double any other year.
-- 60 of those 85 days came in October to December.
-- July to September had zero Severe days in every year from 2015 to 2019.
-- In 2020 there were only 3 Severe days, all in January.

-- BAD-AIR STREAKS AND LOCKDOWN IMPACT

-- G1. Find the longest streak of consecutive 'Very Poor' or 'Severe' days for each city.
WITH flagged AS (
    SELECT city, `date`,
           CASE WHEN aqi_bucket IN ('Very Poor', 'Severe') THEN 1 ELSE 0 END AS bad,
           ROW_NUMBER() OVER (PARTITION BY city ORDER BY `date`) AS rn_all
    FROM city_day
),
grouped AS (
    SELECT city, `date`, bad,
           rn_all - ROW_NUMBER() OVER (PARTITION BY city, bad ORDER BY `date`) AS grp
    FROM flagged
),
streaks AS (
    SELECT city, COUNT(*) AS streak_days, MIN(`date`) AS start_date, MAX(`date`) AS end_date
    FROM grouped
    WHERE bad = 1
    GROUP BY city, grp
),
best AS (
    SELECT streaks.*,
           ROW_NUMBER() OVER (PARTITION BY city ORDER BY streak_days DESC, start_date) AS rn
    FROM streaks
)
SELECT city, streak_days, start_date, end_date
FROM best
WHERE rn = 1
ORDER BY streak_days DESC;
-- Patna had the longest streak: 91 days in a row of Very Poor or Severe air (2015-11-05 to 2016-02-03).
-- Ahmedabad's longest streak (87 days) was in June to September 2018, the months that are usually the cleanest.
-- Delhi's longest streak was 52 days (Oct-Nov 2016). Bengaluru, Chandigarh and Mumbai never had 2 such days in a row.

-- G2. Compare each city's average AQI and PM2.5 between 25 Mar-31 May 2020 (lockdown) and the same dates in 2019.
WITH periods AS (
    SELECT city,
           AVG(CASE WHEN `date` BETWEEN '2019-03-25' AND '2019-05-31' THEN aqi END) AS aqi_2019,
           AVG(CASE WHEN `date` BETWEEN '2020-03-25' AND '2020-05-31' THEN aqi END) AS aqi_2020,
           AVG(CASE WHEN `date` BETWEEN '2019-03-25' AND '2019-05-31' THEN `pm2.5` END) AS pm25_2019,
           AVG(CASE WHEN `date` BETWEEN '2020-03-25' AND '2020-05-31' THEN `pm2.5` END) AS pm25_2020
    FROM city_day
    WHERE `date` BETWEEN '2019-03-25' AND '2019-05-31'
       OR `date` BETWEEN '2020-03-25' AND '2020-05-31'
    GROUP BY city
)
SELECT city,
       ROUND(aqi_2019, 1) AS aqi_2019,
       ROUND(aqi_2020, 1) AS aqi_2020,
       ROUND((aqi_2020 - aqi_2019) * 100 / aqi_2019, 1) AS aqi_pct_change,
       ROUND(pm25_2019, 1) AS pm25_2019,
       ROUND(pm25_2020, 1) AS pm25_2020,
       ROUND((pm25_2020 - pm25_2019) * 100 / pm25_2019, 1) AS pm25_pct_change
FROM periods
WHERE aqi_2019 IS NOT NULL AND aqi_2020 IS NOT NULL
ORDER BY aqi_pct_change;
-- During the lockdown, AQI fell in 18 of 19 cities compared with the same dates in 2019. Only Jorapokhar went up (+2.1%).
-- Ahmedabad fell the most (-76.7%), followed by Lucknow (-45.3%), Delhi (-44.4%) and Gurugram (-41.9%).
-- PM2.5 fell most in Ahmedabad (-62.1%), Chennai (-53.6%) and Amritsar (-50.3%). In Mumbai it barely changed (-0.6%), even though Mumbai's AQI fell 27.0%.

-- G3. Create a VIEW city_year_summary that a dashboard could read from.
CREATE OR REPLACE VIEW city_year_summary AS
SELECT city,
       YEAR(`date`) AS yr,
       ROUND(AVG(aqi), 1) AS avg_aqi,
       COUNT(aqi) AS days_with_aqi,
       ROUND(SUM(aqi_bucket IN ('Poor', 'Very Poor', 'Severe')) * 100.0 / COUNT(aqi_bucket), 2) AS pct_poor_or_worse
FROM city_day
GROUP BY city, YEAR(`date`);

SELECT * FROM city_year_summary WHERE city = 'Delhi' ORDER BY yr;
-- Delhi's share of Poor or worse days fell every year, from 85.75% in 2015 to 53.15% in 2019 (and 32.79% in the first half of 2020).
-- Its average AQI also fell every year after 2016, from 301.4 to 232.1 in 2019.