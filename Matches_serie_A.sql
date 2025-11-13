
USE durna_db
SELECT * FROM dbo.matches_serie_A;
---Date column convert to datetime
ALTER TABLE matches_serie_A
ALTER COLUMN [Date] datetime;
---Change Time columns with intervals(1.morning, 2.afternoon, 3.evening)
SELECT 
    [Time],
    CASE 
        WHEN DATEPART(HOUR, [Time]) BETWEEN 6 AND 11 THEN '1. Morning'
        WHEN DATEPART(HOUR, [Time]) BETWEEN 12 AND 17 THEN '2. Afternoon'
        WHEN DATEPART(HOUR, [Time]) BETWEEN 18 AND 23 THEN '3. Evening'
        ELSE 'Other'
    END AS Time_Interval
FROM matches_serie_A;
--- Change Season columns with date.year datatype
SELECT 
    Season,
    YEAR(CAST(CAST(Season AS varchar(4)) + '-01-01' AS date)) AS Season_Year
FROM matches_serie_A;
---Change Result column (Win, Loss  and draw)
SELECT 
    Result,
    CASE 
        WHEN Result IN ('W') THEN 'Win'
        WHEN Result IN ('L') THEN 'Loss'
        WHEN Result IN ('D') THEN 'Draw'
        ELSE 'Unknown'
    END AS Result_Updated
FROM matches_serie_A;
---Solve null problems certain
SELECT 
    ISNULL(Attendance, 0) AS Attendance,
    ISNULL(Dist, 0) AS Dist,
    ISNULL(FK, 0) AS FK
FROM matches_serie_A;
--- Find per year attendance count
SELECT 
    YEAR([Date]) AS Year,
    SUM(Attendance) AS Total_Attendance
FROM matches_serie_A
GROUP BY YEAR([Date])
ORDER BY Year;
---Find counts of days for per year
SELECT 
    YEAR([Date]) AS Year,
    COUNT(DISTINCT CAST([Date] AS date)) AS Game_Days
FROM matches_serie_A
GROUP BY YEAR([Date])
ORDER BY Year;
---Find top 5 club which they won a lot per year
WITH Wins AS (
    SELECT 
        YEAR([Date]) AS Season_Year,
        CASE 
            WHEN Result = 'Win' THEN Result
            WHEN Result = 'Loss' THEN Result
        END AS WinningTeam
    FROM matches_serie_A
    WHERE Result IN ('Win', 'Loss')
),
RankedWins AS (
    SELECT
        Season_Year,
        WinningTeam,
        COUNT(*) AS WinsCount,
        ROW_NUMBER() OVER(PARTITION BY Season_Year ORDER BY COUNT(*) DESC) AS rn
    FROM Wins
    GROUP BY Season_Year, WinningTeam
)
SELECT Season_Year, WinningTeam, WinsCount
FROM RankedWins
WHERE rn <= 5

WITH Losses AS (
    SELECT 
        YEAR([Date]) AS Season_Year,
        CASE 
            WHEN Result = 'Win' THEN Result
            WHEN Result = 'Loss' THEN Result
        END AS LosingTeam
    FROM matches_serie_A
    WHERE Result IN ('Win', 'Loss')  -- Draw-ları çıxır
),
RankedLosses AS (
    SELECT
        Season_Year,
        LosingTeam,
        COUNT(*) AS LossCount,
        ROW_NUMBER() OVER(PARTITION BY Season_Year ORDER BY COUNT(*) DESC) AS rn
    FROM Losses
    GROUP BY Season_Year, LosingTeam
)
SELECT Season_Year, LosingTeam, LossCount
FROM RankedLosses
WHERE rn <= 5
ORDER BY Season_Year, LossCount DESC;
---Find total gol for each season
SELECT 
    Season,
    SUM(GF) AS Total_Goals
FROM matches_serie_A
GROUP BY Season
ORDER BY Season;
---Find count of referee
SELECT COUNT(DISTINCT Referee) AS Referee_Count
FROM matches_serie_A;
---How many games each referee has officiated:
SELECT 
    Referee,
    COUNT(*) AS Games_Officiated
FROM matches_serie_A
GROUP BY Referee
ORDER BY Games_Officiated DESC;
--- Create new column(Shot percent)
SELECT *,
       CASE 
           WHEN Sh = 0 THEN 0
           ELSE (CAST(SoT AS FLOAT) / Sh) * 100
       END AS Shot_Percent
FROM matches_serie_A;
---Find top 5 shot_percent team last 5 years
WITH ShotData AS (
    SELECT 
        Team,
        (CAST(SoT AS FLOAT) / NULLIF(Sh,0)) * 100 AS Shot_Percent,
        YEAR([Date]) AS Year
    FROM matches_serie_A
    WHERE YEAR([Date]) >= YEAR(GETDATE()) - 5

    UNION ALL

    SELECT 
        Team,
        (CAST(SoT AS FLOAT) / NULLIF(Sh,0)) * 100 AS Shot_Percent,
        YEAR([Date]) AS Year
    FROM matches_serie_A
    WHERE YEAR([Date]) >= YEAR(GETDATE()) - 5
)
SELECT TOP 5
    Team,
    AVG(Shot_Percent) AS Avg_Shot_Percent
FROM ShotData
GROUP BY Team
ORDER BY AVG(Shot_Percent) DESC;
--- Find top 5 shot percent team per year
WITH ShotData AS (
    SELECT 
        Team,
        (CAST(SoT AS FLOAT) / NULLIF(Sh,0)) * 100 AS Shot_Percent,
        YEAR([Date]) AS Year
    FROM matches_serie_A
),
TeamYearAvg AS (
    SELECT
        Year,
        Team,
        AVG(Shot_Percent) AS Avg_Shot_Percent
    FROM ShotData
    GROUP BY Year, Team
),
Ranked AS (
    SELECT
        Year,
        Team,
        Avg_Shot_Percent,
        ROW_NUMBER() OVER(PARTITION BY Year ORDER BY Avg_Shot_Percent DESC) AS rn
    FROM TeamYearAvg
)
SELECT Year, Team, Avg_Shot_Percent
FROM Ranked
WHERE rn <= 5
ORDER BY Year, Avg_Shot_Percent DESC;
