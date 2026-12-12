#!/usr/bin/env python3
"""API の金額の記録（search-data の data/api/cost.csv）。

  kosuto.py sum <search-data>                          … 今月（クレジットが入る毎月3日から）の合計ドル
  kosuto.py add <search-data> <仕事> <サイト> <結果> <ターン> <ドル>  … 1行足す
"""
import csv
import datetime
import pathlib
import sys

JST = datetime.timezone(datetime.timedelta(hours=9))


def cycle_start(now):
    # Ultra の API クレジットは毎月3日に入る（繰り越しなし）
    y, m = now.year, now.month
    if now.day < 3:
        m -= 1
        if m == 0:
            y, m = y - 1, 12
    return datetime.date(y, m, 3).isoformat()


def total(sd):
    start = cycle_start(datetime.datetime.now(JST))
    s = 0.0
    for path, dcol in [(sd / "data/api/cost.csv", "日時"), (sd / "data/weekly/cost.csv", "日付")]:
        if not path.exists():
            continue
        with open(path, encoding="utf-8") as f:
            for r in csv.DictReader(f):
                if (r.get(dcol) or "")[:10] >= start:
                    try:
                        s += float(r.get("ドル") or 0)
                    except ValueError:
                        pass
    return s


def add(sd, job, site, result, turns, usd):
    path = sd / "data/api/cost.csv"
    path.parent.mkdir(parents=True, exist_ok=True)
    new = not path.exists()
    with open(path, "a", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["日時", "仕事", "サイト", "結果", "ターン", "ドル"])
        w.writerow([datetime.datetime.now(JST).strftime("%Y-%m-%d %H:%M"), job, site, result, turns, usd])


if __name__ == "__main__":
    cmd, sd = sys.argv[1], pathlib.Path(sys.argv[2])
    if cmd == "sum":
        print(f"{total(sd):.4f}")
    elif cmd == "add":
        add(sd, *sys.argv[3:8])
    else:
        sys.exit(f"知らないコマンド: {cmd}")
