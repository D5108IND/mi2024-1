"""Фільтрація Excel: залишаємо рядки, де Value > 1000."""
from pathlib import Path
import pandas as pd

source = Path("data.xlsx")
if not source.exists():
    raise FileNotFoundError("Покладіть вихідний файл data.xlsx у цю папку.")
df = pd.read_excel(source)
if "Value" not in df.columns:
    raise ValueError("У data.xlsx має бути стовпець Value.")
result = df[pd.to_numeric(df["Value"], errors="coerce") > 1000]
result.to_excel("filtered_data.xlsx", index=False)
print(f"Збережено {len(result)} записів у filtered_data.xlsx")
