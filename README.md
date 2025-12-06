# Space Dashboard (Bash) 🚀

A Bash command-line tool that shows live space data:

- NASA Astronomy Picture of the Day (APOD)
- Current ISS position
- Next SpaceX launch

## Requirements

- `bash`
- `curl`
- `jq`
- Internet connection
- (Optional) a NASA API key (`NASA_API_KEY` env var). Defaults to `DEMO_KEY`.

## Usage

```bash
./space-dashboard.sh apod      # today's APOD info
./space-dashboard.sh iss       # current ISS coordinates
./space-dashboard.sh spacex    # next SpaceX launch
./space-dashboard.sh help      # usage info

