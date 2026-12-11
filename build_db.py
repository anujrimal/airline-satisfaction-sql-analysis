"""Load data/train.csv into a SQLite database (airline.db) with clean column names."""
import sqlite3, pandas as pd, re, os
df = pd.read_csv("data/train.csv").drop(columns=["Unnamed: 0"])
df.columns = [re.sub(r"[^a-z0-9]+", "_", c.lower()).strip("_") for c in df.columns]
df = df.rename(columns={"departure_delay_in_minutes": "departure_delay", "arrival_delay_in_minutes": "arrival_delay",
                        "departure_arrival_time_convenient": "time_convenient", "ease_of_online_booking": "online_booking"})
if os.path.exists("airline.db"): os.remove("airline.db")
con = sqlite3.connect("airline.db")
df.to_sql("passengers", con, index=False)
con.execute("CREATE INDEX idx_sat ON passengers(satisfaction)")
con.commit(); print(df.shape); print(list(df.columns))
