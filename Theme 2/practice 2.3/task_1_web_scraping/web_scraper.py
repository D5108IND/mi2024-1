"""Збір заголовків новин КНУ у CSV."""
import requests
import pandas as pd
from bs4 import BeautifulSoup

URL = "https://knu.ua/news"
response = requests.get(URL, headers={"User-Agent":"Mozilla/5.0"}, timeout=20)
response.raise_for_status()
response.encoding = response.apparent_encoding or "utf-8"
soup = BeautifulSoup(response.text, "html.parser")
titles = []
for tag in soup.select("article h1, article h2, article h3, .news h2, .news h3, h1, h2, h3, article a"):
    title = " ".join(tag.get_text(" ", strip=True).split())
    if len(title) >= 8:
        titles.append(title)
titles = list(dict.fromkeys(titles))
if not titles:
    raise RuntimeError("Заголовки не знайдено; перевірте селектори HTML.")
pd.DataFrame({"Заголовок":titles}).to_csv("news_titles.csv",index=False,encoding="utf-8-sig")
print(f"Збережено {len(titles)} заголовків.")
