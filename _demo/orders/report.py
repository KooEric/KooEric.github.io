"""Render only aggregate values from fons, never individual customer records."""
import csv
import html
import sys
from pathlib import Path

row, = csv.DictReader(sys.stdin)
Path("index.html").write_text(
    '<!doctype html><html lang="en"><meta charset="utf-8"><title>Daily sales</title>'
    '<main><h1>Daily sales</h1>'
    f'<p>{html.escape(row["orders"])} orders</p>'
    f'<p>Revenue: ${html.escape(row["revenue"])}</p></main></html>',
    encoding="utf-8",
)
