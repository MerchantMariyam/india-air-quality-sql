-- India Air Quality Analysis (2015-2020): database setup
-- Author: Mariyam Merchant
-- Dataset: "Air Quality Data in India (2015 - 2020)" on Kaggle (CPCB data)
-- Before running, change 'path/to/...' to the folder where the CSV files are saved.

-- Create database and tables
create database aqi;
use aqi;

create table stations
(stationid varchar(10),
stationname varchar(100),
city varchar(40),
state varchar(40),
status varchar(10)
);

create table station_day
(stationid varchar(10),
`date` date,
`pm2.5` float,
`pm10` float,
no float,
no2 float,
nox float,
nh3 float,
co float,
so2 float,
o3 float,
benzene float,
toluene float,
xylene float,
aqi int,
aqi_bucket varchar(20)
);

create table city_day
(city varchar(40),
`date` date,
`pm2.5` float,
`pm10` float,
no float,
no2 float,
nox float,
nh3 float,
co float,
so2 float,
o3 float,
benzene float,
toluene float,
xylene float,
aqi int,
aqi_bucket varchar(20)
);

-- Load data
-- stations.csv was loaded with MySQL Workbench's Table Data Import Wizard.
-- station_day and city_day are large, so I used LOAD DATA. NULLIF turns empty values into NULL instead of 0.
LOAD DATA LOCAL INFILE 'path/to/station_day.csv'
INTO TABLE station_day
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(stationid, `date`, @pm25, @pm10, @no, @no2, @nox, @nh3, @co, @so2, @o3,
 @benzene, @toluene, @xylene, @aqi, @bucket)
SET `pm2.5` = NULLIF(@pm25, ''), pm10 = NULLIF(@pm10, ''), no = NULLIF(@no, ''),
    no2 = NULLIF(@no2, ''), nox = NULLIF(@nox, ''), nh3 = NULLIF(@nh3, ''),
    co = NULLIF(@co, ''), so2 = NULLIF(@so2, ''), o3 = NULLIF(@o3, ''),
    benzene = NULLIF(@benzene, ''), toluene = NULLIF(@toluene, ''),
    xylene = NULLIF(@xylene, ''), aqi = NULLIF(@aqi, ''),
    aqi_bucket = NULLIF(@bucket, '');
    
LOAD DATA LOCAL INFILE 'path/to/city_day.csv'
INTO TABLE city_day
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(city, `date`, @pm25, @pm10, @no, @no2, @nox, @nh3, @co, @so2, @o3,
 @benzene, @toluene, @xylene, @aqi, @bucket)
SET `pm2.5` = NULLIF(@pm25, ''), pm10 = NULLIF(@pm10, ''), no = NULLIF(@no, ''),
    no2 = NULLIF(@no2, ''), nox = NULLIF(@nox, ''), nh3 = NULLIF(@nh3, ''),
    co = NULLIF(@co, ''), so2 = NULLIF(@so2, ''), o3 = NULLIF(@o3, ''),
    benzene = NULLIF(@benzene, ''), toluene = NULLIF(@toluene, ''),
    xylene = NULLIF(@xylene, ''), aqi = NULLIF(@aqi, ''),
    aqi_bucket = NULLIF(@bucket, '');

-- Row check: station_day = 108,035 rows, city_day = 29,531 rows
SELECT COUNT(*), COUNT(aqi) FROM station_day;  
SELECT COUNT(*), COUNT(aqi) FROM city_day;  

-- Duplicate check on the key columns
SELECT stationid, `date`, COUNT(*) AS cnt
FROM station_day
GROUP BY stationid, `date`
HAVING COUNT(*) > 1;

SELECT city, `date`, COUNT(*) AS cnt
FROM city_day
GROUP BY city, `date`
HAVING COUNT(*) > 1;

SELECT stationid, COUNT(*) AS cnt
FROM stations
GROUP BY stationid
HAVING COUNT(*) > 1;
-- No duplicates in any of the three tables.

-- Primary keys and foreign key
alter table city_day 
add primary key(city,date);

alter table station_day
add primary key(stationid,date);

alter table stations
add primary key(stationid);

alter table station_day
add foreign key (stationid) references stations(stationid);


-- Missing values in each column
SELECT COUNT(*) AS total_rows,
       COUNT(*) - COUNT(`pm2.5`) AS pm25_null,
       COUNT(*) - COUNT(pm10)    AS pm10_null,
       COUNT(*) - COUNT(no)      AS no_null,
       COUNT(*) - COUNT(no2)     AS no2_null,
       COUNT(*) - COUNT(nox)     AS nox_null,
       COUNT(*) - COUNT(nh3)     AS nh3_null,
       COUNT(*) - COUNT(co)      AS co_null,
       COUNT(*) - COUNT(so2)     AS so2_null,
       COUNT(*) - COUNT(o3)      AS o3_null,
       COUNT(*) - COUNT(benzene) AS benzene_null,
       COUNT(*) - COUNT(toluene) AS toluene_null,
       COUNT(*) - COUNT(xylene)  AS xylene_null,
       COUNT(*) - COUNT(aqi)     AS aqi_null,
       COUNT(*) - COUNT(aqi_bucket) AS bucket_null
FROM station_day;

SELECT COUNT(*) AS total_rows,
       COUNT(*) - COUNT(`pm2.5`) AS pm25_null,
       COUNT(*) - COUNT(pm10)    AS pm10_null,
       COUNT(*) - COUNT(no)      AS no_null,
       COUNT(*) - COUNT(no2)     AS no2_null,
       COUNT(*) - COUNT(nox)     AS nox_null,
       COUNT(*) - COUNT(nh3)     AS nh3_null,
       COUNT(*) - COUNT(co)      AS co_null,
       COUNT(*) - COUNT(so2)     AS so2_null,
       COUNT(*) - COUNT(o3)      AS o3_null,
       COUNT(*) - COUNT(benzene) AS benzene_null,
       COUNT(*) - COUNT(toluene) AS toluene_null,
       COUNT(*) - COUNT(xylene)  AS xylene_null,
       COUNT(*) - COUNT(aqi)     AS aqi_null,
       COUNT(*) - COUNT(aqi_bucket) AS bucket_null
FROM city_day;

-- Are AQI and AQI_Bucket missing on the same rows?
SELECT SUM(aqi IS NULL AND aqi_bucket IS NOT NULL) AS aqi_null_only,
       SUM(aqi IS NOT NULL AND aqi_bucket IS NULL) AS bucket_null_only
FROM station_day;

SELECT SUM(aqi IS NULL AND aqi_bucket IS NOT NULL) AS aqi_null_only,
       SUM(aqi IS NOT NULL AND aqi_bucket IS NULL) AS bucket_null_only
FROM city_day;

-- Data quality:
-- AQI is missing in 21,010 of 108,035 station-days (19.4%) and 4,681 of 29,531 city-days (15.9%).
-- AQI and AQI_Bucket are always missing on the same rows.
-- Xylene is missing the most (78.8% in station_day, 61.3% in city_day), so I left it out of pollutant comparisons.
-- CO is missing the least (12.0% and 7.0%). PM2.5 is missing in 20.0% and 15.6%.
-- I kept missing values as NULL (not 0, and not deleted), because AVG() skips NULLs and a missing reading does not mean clean air.