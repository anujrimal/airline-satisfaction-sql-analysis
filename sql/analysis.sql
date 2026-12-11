-- Airline Passenger Satisfaction: 15 SQL queries (SQLite)
-- Table: passengers (103,904 rows). Each query starts with "-- Q<n>: title".

-- Q1: Row count and overall satisfaction rate
SELECT COUNT(*) AS passengers,
       SUM(satisfaction = 'satisfied') AS satisfied,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers;

-- Q2: Data quality - missing values, duplicate ids, rating values outside 0-5
SELECT SUM(arrival_delay IS NULL) AS missing_arrival_delay,
       COUNT(*) - COUNT(DISTINCT id) AS duplicate_ids,
       SUM(inflight_wifi_service NOT BETWEEN 0 AND 5 OR cleanliness NOT BETWEEN 0 AND 5
           OR seat_comfort NOT BETWEEN 0 AND 5) AS out_of_range_ratings,
       SUM(age < 10 OR age > 90) AS suspicious_ages
FROM passengers;

-- Q3: Rating of 0 ("not applicable") counts per service column
SELECT 'inflight_wifi_service' AS service, SUM(inflight_wifi_service = 0) AS zero_ratings FROM passengers
UNION ALL SELECT 'time_convenient', SUM(time_convenient = 0) FROM passengers
UNION ALL SELECT 'online_booking', SUM(online_booking = 0) FROM passengers
UNION ALL SELECT 'gate_location', SUM(gate_location = 0) FROM passengers
UNION ALL SELECT 'food_and_drink', SUM(food_and_drink = 0) FROM passengers
UNION ALL SELECT 'online_boarding', SUM(online_boarding = 0) FROM passengers
UNION ALL SELECT 'inflight_entertainment', SUM(inflight_entertainment = 0) FROM passengers
UNION ALL SELECT 'checkin_service', SUM(checkin_service = 0) FROM passengers
ORDER BY zero_ratings DESC;

-- Q4: Satisfaction by travel class
SELECT class, COUNT(*) AS passengers,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers GROUP BY class ORDER BY pct_satisfied DESC;

-- Q5: Satisfaction by customer type and type of travel
SELECT customer_type, type_of_travel, COUNT(*) AS passengers,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers GROUP BY customer_type, type_of_travel ORDER BY pct_satisfied DESC;

-- Q6: Satisfaction by age band (CASE bucketing)
SELECT CASE WHEN age < 20 THEN '1: under 20' WHEN age < 30 THEN '2: 20-29'
            WHEN age < 40 THEN '3: 30-39' WHEN age < 50 THEN '4: 40-49'
            WHEN age < 60 THEN '5: 50-59' ELSE '6: 60+' END AS age_band,
       COUNT(*) AS passengers,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers GROUP BY age_band ORDER BY age_band;

-- Q7: Satisfaction by flight distance band
SELECT CASE WHEN flight_distance < 500 THEN '1: under 500' WHEN flight_distance < 1000 THEN '2: 500-999'
            WHEN flight_distance < 2000 THEN '3: 1000-1999' ELSE '4: 2000+' END AS distance_band,
       COUNT(*) AS passengers,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers GROUP BY distance_band ORDER BY distance_band;

-- Q8: Effect of departure delay on satisfaction
SELECT CASE WHEN departure_delay = 0 THEN '1: on time' WHEN departure_delay <= 15 THEN '2: 1-15 min'
            WHEN departure_delay <= 60 THEN '3: 16-60 min' ELSE '4: over 60 min' END AS delay_band,
       COUNT(*) AS passengers,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers GROUP BY delay_band ORDER BY delay_band;

-- Q9 (CTE): Average rating per service, satisfied vs neutral/dissatisfied, ranked by gap
WITH ratings AS (
  SELECT 'online_boarding' AS service, satisfaction, online_boarding AS r FROM passengers
  UNION ALL SELECT 'inflight_entertainment', satisfaction, inflight_entertainment FROM passengers
  UNION ALL SELECT 'seat_comfort', satisfaction, seat_comfort FROM passengers
  UNION ALL SELECT 'on_board_service', satisfaction, on_board_service FROM passengers
  UNION ALL SELECT 'leg_room_service', satisfaction, leg_room_service FROM passengers
  UNION ALL SELECT 'cleanliness', satisfaction, cleanliness FROM passengers
  UNION ALL SELECT 'inflight_wifi_service', satisfaction, inflight_wifi_service FROM passengers
  UNION ALL SELECT 'baggage_handling', satisfaction, baggage_handling FROM passengers
  UNION ALL SELECT 'checkin_service', satisfaction, checkin_service FROM passengers
  UNION ALL SELECT 'food_and_drink', satisfaction, food_and_drink FROM passengers
  UNION ALL SELECT 'gate_location', satisfaction, gate_location FROM passengers
  UNION ALL SELECT 'time_convenient', satisfaction, time_convenient FROM passengers
)
SELECT service,
       ROUND(AVG(CASE WHEN satisfaction = 'satisfied' THEN r END), 2) AS avg_satisfied,
       ROUND(AVG(CASE WHEN satisfaction <> 'satisfied' THEN r END), 2) AS avg_not_satisfied,
       ROUND(AVG(CASE WHEN satisfaction = 'satisfied' THEN r END)
           - AVG(CASE WHEN satisfaction <> 'satisfied' THEN r END), 2) AS gap
FROM ratings GROUP BY service ORDER BY gap DESC;

-- Q10 (window function): Rank services within each class by average rating
WITH class_ratings AS (
  SELECT class, 'online_boarding' AS service, AVG(online_boarding) AS avg_rating FROM passengers GROUP BY class
  UNION ALL SELECT class, 'inflight_entertainment', AVG(inflight_entertainment) FROM passengers GROUP BY class
  UNION ALL SELECT class, 'seat_comfort', AVG(seat_comfort) FROM passengers GROUP BY class
  UNION ALL SELECT class, 'on_board_service', AVG(on_board_service) FROM passengers GROUP BY class
  UNION ALL SELECT class, 'leg_room_service', AVG(leg_room_service) FROM passengers GROUP BY class
  UNION ALL SELECT class, 'cleanliness', AVG(cleanliness) FROM passengers GROUP BY class
  UNION ALL SELECT class, 'inflight_wifi_service', AVG(inflight_wifi_service) FROM passengers GROUP BY class
  UNION ALL SELECT class, 'baggage_handling', AVG(baggage_handling) FROM passengers GROUP BY class
)
SELECT * FROM (
  SELECT class, service, ROUND(avg_rating, 2) AS avg_rating,
         RANK() OVER (PARTITION BY class ORDER BY avg_rating DESC) AS rank_in_class
  FROM class_ratings
) WHERE rank_in_class <= 3 ORDER BY class, rank_in_class;

-- Q11 (window function): Each class's share of all satisfied passengers, with running total
SELECT class, satisfied, SUM(satisfied) OVER (ORDER BY satisfied DESC) AS running_satisfied,
       ROUND(100.0 * satisfied / SUM(satisfied) OVER (), 1) AS pct_of_all_satisfied
FROM (SELECT class, SUM(satisfaction = 'satisfied') AS satisfied FROM passengers GROUP BY class)
ORDER BY satisfied DESC;

-- Q12 (join of two subqueries): Satisfaction gap between business and economy travelers by travel purpose
SELECT b.type_of_travel,
       ROUND(b.pct, 1) AS business_class_pct,
       ROUND(e.pct, 1) AS eco_class_pct,
       ROUND(b.pct - e.pct, 1) AS gap_points
FROM (SELECT type_of_travel, 100.0 * AVG(satisfaction = 'satisfied') AS pct FROM passengers
      WHERE class = 'Business' GROUP BY type_of_travel) b
JOIN (SELECT type_of_travel, 100.0 * AVG(satisfaction = 'satisfied') AS pct FROM passengers
      WHERE class = 'Eco' GROUP BY type_of_travel) e USING (type_of_travel);

-- Q13: Segments with the lowest satisfaction (class x travel type x customer type), at least 1,000 passengers
SELECT class, type_of_travel, customer_type, COUNT(*) AS passengers,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM passengers GROUP BY class, type_of_travel, customer_type
HAVING COUNT(*) >= 1000 ORDER BY pct_satisfied ASC LIMIT 5;

-- Q14: Passengers who rated both online boarding and wifi 4+ yet were not satisfied
SELECT COUNT(*) AS high_digital_ratings_not_satisfied,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM passengers WHERE online_boarding >= 4 AND inflight_wifi_service >= 4), 1) AS pct_of_high_raters
FROM passengers WHERE online_boarding >= 4 AND inflight_wifi_service >= 4 AND satisfaction <> 'satisfied';

-- Q15 (window function NTILE): Delay recovery (arrival minus departure delay) by flight-distance quartile
WITH d AS (
  SELECT satisfaction, arrival_delay - departure_delay AS recovered_minutes,
         NTILE(4) OVER (ORDER BY flight_distance) AS distance_quartile
  FROM passengers WHERE arrival_delay IS NOT NULL
)
SELECT distance_quartile, COUNT(*) AS passengers,
       ROUND(AVG(recovered_minutes), 2) AS avg_arrival_minus_departure,
       ROUND(100.0 * AVG(satisfaction = 'satisfied'), 1) AS pct_satisfied
FROM d GROUP BY distance_quartile ORDER BY distance_quartile;
