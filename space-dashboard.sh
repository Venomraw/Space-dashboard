#!/usr/bin/env bash
# space-dashboard.sh - small Bash CLI for live space data
# Features:
#   - NASA Astronomy Picture of the Day (APOD)
#   - Current ISS position
#   - Next SpaceX launch

set -euo pipefail
NASA_API_KEY="${NASA_API_KEY:-DEMO_KEY}"
LOG_FILE="${HOME}/.space-dashboard.log"

log_event() {
  local msg="$1"
  printf '%s %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')" "$msg" >> "$LOG_FILE"
}


NASA_API_KEY="${NASA_API_KEY:-DEMO_KEY}"   # you can export your own key later

# ---------- helpers ----------

require_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command '$cmd' not found in PATH." >&2
    exit 1
  fi
}

color() { # usage: color RED "text"
  local code reset="\033[0m"
  case "$1" in
    RED)   code="\033[31m" ;;
    GREEN) code="\033[32m" ;;
    YEL)   code="\033[33m" ;;
    BLUE)  code="\033[34m" ;;
    CYAN)  code="\033[36m" ;;
    *)     code="" ;;
  esac
  shift
  printf "%b%s%b\n" "$code" "$*" "$reset"
}

print_header() {
  color BLUE "==============================="
  color CYAN "  $*"
  color BLUE "==============================="
}

# ---------- features ----------

apod_today() {
  print_header "NASA Astronomy Picture of the Day"
  local url="https://api.nasa.gov/planetary/apod?api_key=${NASA_API_KEY}&thumbs=true"
  local json
  json="$(curl -sS "$url")"

  local date title media_type image_url explanation
  date="$(jq -r '.date' <<< "$json")"
  title="$(jq -r '.title' <<< "$json")"
  media_type="$(jq -r '.media_type' <<< "$json")"
  image_url="$(jq -r '.url' <<< "$json")"
  explanation="$(jq -r '.explanation' <<< "$json")"

  echo "Date:        $date"
  echo "Title:       $title"
  echo "Media type:  $media_type"
  echo "URL:         $image_url"
  echo
  echo "Summary:"
  echo "$explanation" | fold -s -w 80

log_event "[apod] fetched APOD"

}

iss_position() {
  # optional args: --distance lat,lon
  local mode="${1:-}"
  local coord="${2:-}"

  print_header "Current ISS Position"
  local url="http://api.open-notify.org/iss-now.json"
  local json

  if ! json="$(curl -fsS "$url")"; then
    echo "Error: failed to fetch ISS position." >&2
    return 1
  fi

  local ts lat lon
  ts="$(jq -r '.timestamp' <<< "$json")"
  lat="$(jq -r '.iss_position.latitude' <<< "$json")"
  lon="$(jq -r '.iss_position.longitude' <<< "$json")"

  echo "Timestamp: $ts"
  echo "Latitude : $lat"
  echo "Longitude: $lon"

  # If no distance mode requested, we're done
  if [[ "$mode" != "--distance" ]]; then
	    log_event "[iss] fetched ISS position lat=$lat lon=$lon"	
    return 0
  fi

  # We expect coord as "lat,lon"
  if [[ -z "$coord" ]]; then
    echo "Error: --distance requires lat,lon (e.g. 39.76,-84.19)" >&2
    return 1
  fi

  local user_lat user_lon
  IFS=',' read -r user_lat user_lon <<< "$coord"

  if [[ -z "$user_lat" || -z "$user_lon" ]]; then
    echo "Error: could not parse coordinates. Use format lat,lon (e.g. 39.76,-84.19)." >&2
    return 1
  fi

  # We need python3 for Haversine distance
  require_cmd python3

  # Compute great-circle distance using Haversine formula (in km)
  local distance
  distance="$(
    ISS_LAT="$lat" ISS_LON="$lon" USER_LAT="$user_lat" USER_LON="$user_lon" \
    python3 - << 'PY'
import math, os

iss_lat = float(os.environ["ISS_LAT"])
iss_lon = float(os.environ["ISS_LON"])
user_lat = float(os.environ["USER_LAT"])
user_lon = float(os.environ["USER_LON"])

R = 6371.0  # Earth radius in km

phi1 = math.radians(user_lat)
phi2 = math.radians(iss_lat)
dphi = math.radians(iss_lat - user_lat)
dlambda = math.radians(iss_lon - user_lon)

a = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlambda / 2) ** 2
c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
d = R * c
print(f"{d:.1f}")
PY
  )"

  echo
  echo "Approximate distance from (${user_lat}, ${user_lon}) to ISS: ${distance} km"
  log_event "[iss] position lat=$lat lon=$lon, distance_from_user=${distance}km"
}

spacex_next() {
  print_header "Next SpaceX Launch"
  local url="https://api.spacexdata.com/v4/launches/next"
  local json
  json="$(curl -sS "$url")"

  local name date_utc details
  name="$(jq -r '.name' <<< "$json")"
  date_utc="$(jq -r '.date_utc' <<< "$json")"
  details="$(jq -r '.details // "No details provided yet."' <<< "$json")"

  echo "Mission:    $name"
  echo "Date (UTC): $date_utc"
  echo
  echo "Details:"
  echo "$details" | fold -s -w 80
  log_event "[spacex] next launch '$name' at $date_utc"

}

usage() {
  cat <<EOF
space-dashboard.sh - small CLI for space data

Usage:
  $0 apod       		 # NASA Astronomy Picture of the Day
  $0 iss [--distance lat,lon]    # current ISS position (optionally distance from lat,lon)
  $0 spacex     		 # next SpaceX launch
  $0 help       		 # show this help

Env:
  	NASA_API_KEY   set your NASA API key (optional, DEMO_KEY used by default)
EOF
}
	
# ---------- main ----------

main() {
  require_cmd curl
  require_cmd jq

  local cmd="${1:-help}"

  case "$cmd" in
    apod)   apod_today ;;
    iss)    iss_position "${2:-}" "${3:-}" ;;
    spacex) spacex_next ;;
    help|--help|-h) usage ;;
    *)
      echo "Unknown command: $cmd" >&2
      usage
      exit 1
      ;;
  esac
}

main "$@"

