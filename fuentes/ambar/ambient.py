import datetime
import json
import os
import sys
import time
from pathlib import Path
from urllib.request import urlopen

from storage import write_text
from status import STATE, battery_status, local_address, notices, read_file

from places import coordinates


def forecast(city, refresh=False):
    point = coordinates(city)
    if point is None:
        return ""
    lat, lon = point
    path = STATE / f"weather-{lat:.2f}_{lon:.2f}.json"
    cache = ""
    try:
        if 0 <= time.time() - path.stat().st_mtime < 7200:
            cache = json.loads(path.read_text())["weather"]
            if time.time() - path.stat().st_mtime < 1800:
                return cache
    except (OSError, ValueError, KeyError, TypeError):
        pass
    if refresh:
        url = (f"https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}"
               "&current=temperature_2m,weather_code")
        try:
            with urlopen(url, timeout=5) as response:
                data = json.loads(response.read(65536))["current"]
            code = int(data["weather_code"])
            sky = ("Clear" if code == 0 else "Cloudy" if code < 4 else "Fog" if code < 50
                   else "Storm" if code >= 95 else "Snow" if 71 <= code <= 77 or code in (85, 86) else "Rain")
            value = f"{round(float(data['temperature_2m']))}°  {sky}"
            write_text(path, json.dumps({"weather": value}))
            return value
        except (OSError, ValueError, TypeError, KeyError, OverflowError):
            pass
    return cache + " *" if cache else ""


def upcoming(today):
    for n in range(31):
        day = today + datetime.timedelta(days=n)
        f = STATE / "desk/calendar" / (day.isoformat() + ".txt")
        if f.is_symlink() or not f.is_file():
            continue
        first = read_file(f).splitlines()
        if first:
            return day.strftime("%d %b") + "   " + first[0][:56]
    return ""


def snapshot(opts):
    output = {"caps": any(read_file(f) == "1" for f in Path("/sys/class/leds").glob("*::capslock/brightness"))}
    if opts.get("lockStatus"):
        pct, state = battery_status()
        output.update(link=local_address()[0], pct=pct, state=state)
    if opts.get("lockWeather"):
        output["weather"] = forecast(opts.get("weatherCity"))
    if opts.get("lockAgenda"):
        output["event"] = upcoming(datetime.date.today())
    mode = opts.get("lockAlerts")
    if mode in ("count", "titles"):
        alerts = notices()["notices"]
        if alerts:
            output["notice"] = (str(len(alerts)) + " notifications" if mode == "count"
                                else "   ·   ".join(n["title"][:35] for n in alerts[:2]))
    return output


if __name__ == "__main__":
    if sys.argv[1] == "weather":
        print(json.dumps(dict(city=sys.argv[2], weather=forecast(sys.argv[2], True))))
    else:
        print(json.dumps(snapshot(json.loads(os.environ.get("AMBAR_FACE", "{}")))))
