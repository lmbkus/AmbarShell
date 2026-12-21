import json
import re
import sys
import unicodedata
from urllib.parse import urlencode
from urllib.request import urlopen

LEGACY = {
    "Montevideo": (-34.90, -56.16),
    "Salto": (-31.38, -57.96),
    "Maldonado": (-34.90, -54.95),
    "Colonia": (-34.47, -57.84),
}


def coordinates(value):
    if not isinstance(value, str):
        return None
    if value in LEGACY:
        return LEGACY[value]
    parts = value.split("|")
    if len(parts) != 3 or not 1 <= len(parts[0]) <= 120 or not parts[0].isprintable():
        return None
    if not all(re.fullmatch(r"-?[0-9]{1,3}(?:\.[0-9]{1,5})?", s) for s in parts[1:]):
        return None
    lat, lon = map(float, parts[1:])
    if abs(lat) <= 90 and abs(lon) <= 180:
        return lat, lon


def clean(value):
    if not isinstance(value,str):
        return ""
    return " ".join("".join(c for c in value if c.isprintable() and c != "|").split())[:55]


def place(name, region, country, lat, lon):
    name, region, country = map(clean, (name, region, country))
    lat, lon = float(lat), float(lon)
    if not name or not (abs(lat) <= 90 and abs(lon) <= 180):
        raise ValueError
    label = ", ".join(dict.fromkeys(t for t in [name,region,country] if t))[:120]
    return dict(name=name, area=" · ".join(t for t in (region,country) if t),
                value=f"{label}|{lat:.2f}|{lon:.2f}")


def get(url):
    with urlopen(url, timeout=6) as response:
        data = json.loads(response.read(262144))
    if not isinstance(data,dict) or data.get("error") or data.get("success") is False:
        raise ValueError
    return data


def normalize(s):
    return "".join(c for c in unicodedata.normalize("NFKD", s.casefold()) if not unicodedata.combining(c))


def lookup(query, detect=False):
    if detect:
        data = get("https://ipwho.is/?fields=success,city,region,country,latitude,longitude")
        return [place(data.get("city"),data.get("region"),data.get("country"),data["latitude"],data["longitude"])]
    name, _, country = query.strip().partition(",")
    name, country = name.strip(),country.strip()
    if re.fullmatch(r"-?\d{1,3}(?:\.\d+)?",name) and re.fullmatch(r"-?\d{1,3}(?:\.\d+)?",country):
        return [place("My location","","",name,country)]
    if not 2 <= len(name) <= 80 or len(country) > 60:
        return []
    params = dict(name=name, count=40 if country else 12, language="es", format="json")
    if re.fullmatch("[a-zA-Z]{2}",country):
        params["countryCode"] = country.upper()
        country = ""
    data = get("https://geocoding-api.open-meteo.com/v1/search?" + urlencode(params))
    rows = []
    for r in data.get("results") or []:
        if not isinstance(r,dict):
            continue
        if country and normalize(country) not in (normalize(clean(r.get("country"))),normalize(clean(r.get("admin1")))):
            continue
        try:
            row = place(r["name"],r.get("admin1"),r.get("country") or r.get("country_code"),r["latitude"],r["longitude"])
        except (ValueError,TypeError,OverflowError,KeyError):
            continue
        if row not in rows:
            rows.append(row)
        if len(rows) >= 12:
            break
    return rows


if __name__ == "__main__":
    detect = sys.argv[1] == "detect"
    try:
        result = {"rows":lookup(sys.argv[2] if len(sys.argv)>2 else "",detect)}
    except (OSError,ValueError,KeyError,TypeError,OverflowError):
        result = {"error":"Could not detect your location. Search by city." if detect else "Search unavailable. Try again or use latitude, longitude."}
    print(json.dumps(result))
