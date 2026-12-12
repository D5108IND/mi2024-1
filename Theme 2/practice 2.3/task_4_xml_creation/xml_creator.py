"""Створення XML із навчальними відомостями про підрозділи."""
import xml.etree.ElementTree as ET
from xml.dom import minidom

units = [
    {"name":"Навчальний підрозділ Альфа","quantity":100,"status":"Активний"},
    {"name":"Навчальний підрозділ Браво","quantity":80,"status":"Неактивний"},
    {"name":"Навчальний підрозділ Чарлі","quantity":120,"status":"Активний"},
]
root = ET.Element("Units")
for unit in units:
    node = ET.SubElement(root, "Unit")
    ET.SubElement(node, "Name").text = unit["name"]
    ET.SubElement(node, "Quantity").text = str(unit["quantity"])
    ET.SubElement(node, "Status").text = unit["status"]

xml = ET.tostring(root, encoding="utf-8")
pretty = minidom.parseString(xml).toprettyxml(indent="  ", encoding="utf-8")
with open("unit_data.xml", "wb") as file:
    file.write(pretty)
print("Створено unit_data.xml")
