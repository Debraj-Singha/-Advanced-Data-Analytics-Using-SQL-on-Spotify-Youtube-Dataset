-- create table
DROP TABLE IF EXISTS Sportify_dataset;
CREATE TABLE Sportify_dataset (
    artist VARCHAR(255),
    track VARCHAR(255),
    album VARCHAR(255),
    album_type VARCHAR(50),
    danceability FLOAT,
    energy FLOAT,
    loudness FLOAT,
    speechiness FLOAT,
    acousticness FLOAT,
    instrumentalness FLOAT,
    liveness FLOAT,
    valence FLOAT,
    tempo FLOAT,
    duration_min FLOAT,
    title VARCHAR(255),
    channel VARCHAR(255),
    views FLOAT,
    likes BIGINT,
    comments BIGINT,
    licensed BOOLEAN,
    official_video BOOLEAN,
    stream BIGINT,
    energy_liveness FLOAT,
    most_played_on VARCHAR(50)
);
copy Sportify_dataset
FROM 'C:\Program Files\PostgreSQL\17\Sportify_dataset_utf8.csv'
DELIMITER ','
CSV HEADER;

SELECT * FROM sportify_dataset;
SELECT COUNT(DISTINCT artist) from sportify_dataset;
SELECT COUNT(DISTINCT album) from sportify_dataset;
SELECT DISTINCT album_type from sportify_dataset;
select avg(danceability) from sportify_dataset;
select avg(energy) from sportify_dataset;
select avg(loudness) from sportify_dataset;
select avg(speechiness) from sportify_dataset;
SELECT MAX(DURATION_MIN) FROM SPORTIFY_DATASET;
SELECT MIN(DURATION_MIN) FROM SPORTIFY_DATASET;
SELECT * FROM SPORTIFY_DATASET WHERE DURATION_MIN=0;

DELETE FROM SPORTIFY_DATASET WHERE DURATION_MIN=0

SELECT * FROM SPORTIFY_DATASET WHERE DURATION_MIN=0;

SELECT DISTINCT CHANNEL FROM SPORTIFY_DATASET;

SELECT DISTINCT MOST_PLAYED_ON FROM SPORTIFY_DATASET;

SELECT * FROM SPORTIFY_DATASET;

/* RETRIEVE THE SONGS NAME WHICH HAS MORE THAN 1 BILLION STREAMS*/
SELECT TRACK FROM SPORTIFY_DATASET WHERE STREAM>1000000000;

/*LIST ALL ALBUMS ALONG WITH YOUR RESPECTIVE ARTIST*/

SELECT DISTINCT ALBUM, ARTIST FROM SPORTIFY_DATASET ORDER BY 1;

SELECT DISTINCT ALBUM FROM SPORTIFY_DATASET ORDER BY 1

/*GET THE TOTAL NUMBER OF COMMENTS FOR TRACKS WHERE LICENSED=TRUE*/
SELECT SUM(COMMENTS) AS TOTAL_COMMENTS FROM SPORTIFY_DATASET WHERE LICENSED='TRUE'

'''FIND ALL TRACKS THAT BELONGS TO ALBUM TYPE SINGLE'''
SELECT DISTINCT ALBUM_TYPE FROM SPORTIFY_DATASET;

SELECT TRACK FROM SPORTIFY_DATASET WHERE ALBUM_TYPE='single';

'''COUNT THE TOTAL NUMBER OF TRACKS BY EACH ARTIST'''

SELECT COUNT(TRACK) FROM SPORTIFY_DATASET 

'''COUNT THE TOTAL NUMBER OF TRACK BY EACH ARTIST'''

SELECT ARTIST, COUNT(TRACK) FROM SPORTIFY_DATASET GROUP BY ARTIST ORDER BY 2 ASC;

'''CALCULATE THE AVERAGE DANCEBILITY OF TRACKS IN EACH ALBUM'''
SELECT ALBUM,AVG(DANCEABILITY) FROM SPORTIFY_DATASET GROUP BY ALBUM ORDER BY 2 DESC;

'''FIND THE TOP 5 TRACKS WITH THE HIGHEST ENERGY VALUES'''
SELECT TRACK, AVG(ENERGY) FROM SPORTIFY_DATASET GROUP BY TRACK ORDER BY 2 DESC LIMIT 5

'''LIST ALL TRACKS ALONG WITH THEIR VIEWS AND LIKES WHERE OFFICIAL VIDEO=TRUE'''

SELECT TRACK,SUM(VIEWS) AS TOTAL_VIEWS,SUM(LIKES) AS TOTAL_LIKES FROM SPORTIFY_DATASET WHERE OFFICIAL_VIDEO='true' GROUP BY 1  ORDER BY 2 DESC

'''FOR EACH ALBUM , CALCULATE THE TOTAL VIEWS OF ALL ASSOCIATED TRACKS.'''

SELECT ALBUM, TRACK, SUM(VIEWS) AS TOTAL_VIEWS FROM SPORTIFY_DATASET GROUP BY 1,2 ORDER BY 3 DESC

'''RETRIEVE THE TRACK NAMES THAT HAVE BEEN STREAMED MORE THAN SPORTIFY THAN YOUTUBE'''

SELECT * FROM
(SELECT 
  TRACK,
  COALESCE(SUM(CASE WHEN MOST_PLAYED_ON='Youtube' THEN STREAM END),0) AS STREAMED_ON_YOUTUBE,
  COALESCE(SUM(CASE WHEN MOST_PLAYED_ON='Spotify' THEN STREAM END),0) AS STREAMED_ON_Sportify
FROM SPORTIFY_DATASET
GROUP BY 1)
AS t1
WHERE 
  STREAMED_ON_Sportify>STREAMED_ON_YOUTUBE
  AND
  STREAMED_ON_YOUTUBE<>0

'''FIND THE TOP 3 MOST VIEWED TRACKS FOR EACH ARTISTS USING WINDOW FUNCTION'''

WITH RANKING_ARTIST
AS (SELECT ARTIST,TRACK,SUM(VIEWS) AS TOTAL_VIEWS, DENSE_RANK() OVER(PARTITION BY ARTIST ORDER BY SUM(VIEWS)DESC)AS RANK
FROM SPORTIFY_DATASET
GROUP BY 1,2
ORDER BY 1,3 DESC)
SELECT * FROM RANKING_ARTIST
WHERE RANK<=3;

'''WRITE A QUERY TO FIND TRACKS WHERE THE LIVELINESS SCORE IS ABOVE AVERAGE'''

SELECT TRACK,ARTIST,LIVENESS FROM SPORTIFY_DATASET WHERE LIVENESS>(SELECT AVG(LIVENESS)FROM SPORTIFY_DATASET)

'''USE A WITH CLAUSE TO CALCULATE THE DIFFERENCE BETWEEN THE HIGHEST AND LOWEST ENERGY VALUES FOR TRACKS OF EACH ALBUM'''

WITH CTE AS (SELECT ALBUM, MAX(ENERGY) AS HIGHEST_ENERGY, MIN(ENERGY) AS LOWEST_ENERGY FROM SPORTIFY_DATASET GROUP BY 1)
SELECT ALBUM, HIGHEST_ENERGY-LOWEST_ENERGY AS ENERGY_DIFFERENCE FROM CTE

'''FIND TRACKS WHERE THE ENERGY TO LIVENESS RATIO IS GREATER THAN 1.2'''

SELECT 
    track,
    artist,
    energy,
    liveness,
    (energy / NULLIF(liveness,0)) AS energy_liveness_ratio
FROM sportify_dataset
WHERE (energy / NULLIF(liveness,0)) > 1.2;


'''CALCULATE THE CUMULATE SUM OF LIKES FOR TRACKS ORDERED BY THE NUMBER OF VIEWS, USING WINDOW FUNCTION'''

SELECT 
    track,
    artist,
    views,
    likes,
    SUM(likes) OVER (ORDER BY views ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_likes
FROM sportify_dataset
ORDER BY views DESC;


'''Artists with only 1 track but very high streams.'''

WITH artist_tracks AS (
    SELECT artist, COUNT(DISTINCT track) AS track_count, SUM(stream) AS total_streams
    FROM sportify_dataset
    GROUP BY artist
)
SELECT *
FROM artist_tracks
WHERE track_count = 1
ORDER BY total_streams DESC
LIMIT 10;


'''Outlier Detection in Streams (Above Mean + 2×SD)'''

WITH stats AS (
    SELECT AVG(stream) AS avg_stream, STDDEV(stream) AS sd_stream
    FROM sportify_dataset
)
SELECT track, artist, stream
FROM sportify_dataset, stats
WHERE stream > avg_stream + 2 * sd_stream
ORDER BY stream DESC;

'''Correlation Between Streams and YouTube Views'''

SELECT CORR(stream, views) AS corr_streams_views
FROM sportify_dataset;

'''Dominant Artists in Albums (>50% of album streams)'''

WITH album_totals AS (
    SELECT album, SUM(stream) AS album_streams
    FROM sportify_dataset
    GROUP BY album
),
artist_album AS (
    SELECT album, artist, SUM(stream) AS artist_streams
    FROM sportify_dataset
    GROUP BY album, artist
)
SELECT 
    aa.album,
    aa.artist,
    aa.artist_streams,
    at.album_streams,
    ROUND(aa.artist_streams * 100.0 / NULLIF(at.album_streams, 0), 2) AS dominance_pct
FROM artist_album aa
JOIN album_totals at ON aa.album = at.album
WHERE (aa.artist_streams * 1.0 / NULLIF(at.album_streams, 0)) > 0.5
ORDER BY dominance_pct DESC;

'''Rolling Average of Streams by Views (Moving Window = 5)'''

SELECT 
    track,
    artist,
    views,
    stream,
    AVG(stream) OVER (ORDER BY views ROWS BETWEEN 4 PRECEDING AND CURRENT ROW) AS moving_avg_streams
FROM sportify_dataset
ORDER BY views DESC;


'''Like-to-Comment Ratio Leaders'''

SELECT 
    track,
    artist,
    likes,
    comments,
    ROUND(likes::numeric / NULLIF(comments,0), 2) AS like_comment_ratio
FROM sportify_dataset
WHERE comments > 0
ORDER BY like_comment_ratio DESC
LIMIT 10;


'''Cumulative Likes by Views '''


SELECT 
    track,
    artist,
    views,
    likes,
    SUM(likes) OVER (ORDER BY views DESC) AS cumulative_likes
FROM sportify_dataset
ORDER BY views DESC;

