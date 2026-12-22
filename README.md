# hikari 光

**Today's light, from first light to last.**

hikari draws the day as light. Across the top is the Sun's real path over your city, from midnight to midnight, set against the colour of the sky at each hour. Below it is a ribbon of the day: night, blue hour, golden hour, daylight, and back again. A marker shows where you are in it now, and one line tells you what the light is doing and what comes next: *golden hour in 30 min (16:10)*.

It's made for anyone who walks, photographs or just likes to notice the evening coming.

![hikari in Kyoto on the winter solstice, half an hour before golden hour](docs/preview.png)

![Kyoto at midsummer, polar night in Tromsø, and Tromsø's midnight sun](docs/places.png)

## Install

**macOS 13 or later**, Apple Silicon or Intel, in Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/binaryofbaaj/hikari/main/install.sh | sh
hikari --city Lisbon      # once, with your own city
hikari
```

**Windows 10 or 11**, in PowerShell or Windows Terminal:

```powershell
irm https://raw.githubusercontent.com/binaryofbaaj/hikari/main/install.ps1 | iex
```

**From source:** `git clone https://github.com/binaryofbaaj/hikari && cd hikari && make install` (on Windows, with [Swift](https://www.swift.org/install/windows/) installed: `.\build.ps1`)

**Uninstall:** `rm ~/.local/bin/hikari && rm -rf ~/.config/hikari` (on Windows: `Remove-Item -Recurse $env:LOCALAPPDATA\Programs\hikari`)

## Use

```sh
hikari                    # today (← → other days, t back to today, q quit)
hikari --line             # ☀ golden hour in 30 min (16:10) · sunset 16:49
hikari --date 2027-06-21  # another day
hikari --here 38.7,-9.1   # set your place by coordinates, which are never sent anywhere
hikari --once             # print once
```

Before you set a place, hikari uses the main city of your Mac's time zone. If you've set one in hoshi, tsuki or kissa, it uses that instead.

## The moments

| | The Sun is |
| --- | --- |
| first light / last light | 12° below the horizon: the sky starts to show colour |
| blue hour | 6° to 4° below: deep, even blue |
| golden hour | 4° below to 6° above: low, warm light, the photographers' hour |
| sunrise / sunset | its top edge on the horizon, allowing for the air bending the light |
| solar noon | at its highest |

You also get the length of the day, and how much longer or shorter it is than yesterday. Near the poles hikari shows polar night and midnight sun. The Sun's position comes from its orbit (Paul Schlyter's formulas) and is good to a minute or two.

## Build

```sh
make            # .build/hikari
make install    # ~/.local/bin/hikari
make dist       # universal release package: dist/hikari-macos.tar.gz
.\build.ps1 -Package   # Windows release package: dist\hikari-windows-x64.zip
```
