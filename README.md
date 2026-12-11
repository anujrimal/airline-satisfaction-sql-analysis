# Airline Passenger Satisfaction: SQL Analysis

A SQL analysis of 103,904 airline passenger survey responses, written in SQLite. It uses 15 queries (CTEs, window functions, CASE bucketing, joins and data-quality checks) to find which passengers are satisfied and which service ratings separate satisfied from unsatisfied passengers.

## Key findings

- **43.3% of passengers were satisfied** (45,025 of 103,904).
- **Class matters most.** 69.4% of Business passengers were satisfied, against 24.6% in Eco Plus and 18.6% in Eco. Business class holds 76.6% of all satisfied passengers.
- **Purpose of travel changes the picture.** Loyal customers flying for business were 70.6% satisfied, while loyal customers flying for personal reasons were only 10.1% satisfied. Business class beats Eco by 42.4 points on business trips but only 2.0 points on personal trips (Q12).
- **The biggest service gap is online boarding.** Satisfied passengers rated it 4.03 on average against 2.66 for the rest (gap 1.37), followed by inflight entertainment (1.07) and seat comfort (0.93). Gate location and departure/arrival time convenience show no meaningful gap.
- **Long flights score higher.** Satisfaction rises from 33.3% on flights under 500 miles to 69.6% on flights of 2,000 or more.
- **Delays hurt, but modestly.** Satisfaction falls from 45.8% for on-time departures to 35.7% for delays over 60 minutes.
- **Age follows an arch.** Satisfaction is lowest under 20 (17.9%), peaks at 40 to 49 (58.1%), and drops again at 60 and over (27.1%).
- **Good digital ratings do not guarantee satisfaction.** 24.0% of passengers who rated both online boarding and wifi 4 or higher were still not satisfied (Q14).

Full output is in [`results/results.md`](results/results.md).

## Queries

| # | Question | Techniques |
|---|---|---|
| Q1 | Overall satisfaction rate | Aggregation |
| Q2 | Missing values, duplicate ids, out-of-range ratings | Data-quality checks |
| Q3 | Count of "0 = not applicable" ratings per service | UNION ALL |
| Q4 to Q5 | Satisfaction by class, customer type, travel purpose | GROUP BY |
| Q6 to Q8 | Satisfaction by age band, distance band, delay band | CASE bucketing |
| Q9 | Rating gap between satisfied and unsatisfied passengers | CTE, conditional aggregation |
| Q10 | Top 3 services per class | CTE, RANK() window function |
| Q11 | Each class's share of satisfied passengers | Window SUM, running total |
| Q12 | Business vs Eco satisfaction gap by travel purpose | Joined subqueries |
| Q13 | Lowest-satisfaction segments | HAVING, multi-column grouping |
| Q14 | Passengers with high digital ratings but low satisfaction | Subquery |
| Q15 | Delay recovery by flight-distance quartile | CTE, NTILE() window function |

## Data notes

- **Source:** [Airline Passenger Satisfaction on Kaggle](https://www.kaggle.com/datasets/teejmahal20/airline-passenger-satisfaction), `train.csv` (103,904 rows, 23 columns plus an index and id). The CSV is not stored in this repo, so download it into `data/train.csv`.
- **Missing values:** 310 rows have no arrival delay. They are excluded only in Q15.
- **Ratings of 0:** In the survey, 0 means "not applicable". Q3 counts them. Averages in Q9 and Q10 include them, so the averages for wifi, online booking, online boarding and time convenience are slightly lower than if those rows were excluded.
- **Ages:** 1,894 passengers are under 10. They are kept because the age values are plausible for children.
- **Survey data:** This is correlational survey data, so the findings show association, not cause.

## How to run

```bash
pip install pandas
# place train.csv in data/
python build_db.py      # loads the CSV into airline.db (SQLite)
python run_queries.py   # runs sql/analysis.sql and writes results/results.md
```

You can also open `airline.db` in any SQLite client and run the queries in `sql/analysis.sql` directly.

## Repository layout

```
build_db.py          loads the CSV into SQLite with clean column names
run_queries.py       runs each query and writes results/results.md
sql/analysis.sql     the 15 queries
results/results.md   query output
```
