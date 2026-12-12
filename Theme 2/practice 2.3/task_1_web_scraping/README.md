# Завдання 1 — вебскрейпінг

Скрипт `web_scraper.py` завантажує сторінку https://knu.ua/news, аналізує HTML через BeautifulSoup та зберігає знайдені заголовки у `news_titles.csv`.

Встановлення: `pip install requests beautifulsoup4 pandas`

Запуск із цієї папки: `python web_scraper.py`

За зміни HTML-структури сайту може знадобитися оновити CSS-селектори.
