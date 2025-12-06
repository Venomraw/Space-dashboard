#!/usr/bin/env bash
# space-dashboard.sh - small Bash CLI for live space data
# Features:
#   - NASA Astronomy Picture of the Day (APOD)
#   - Current ISS position
#   - Next SpaceX launch

set -euo pipefail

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
}

iss_position() {
  print_header "Current ISS Position"
  local url="http://api.open-notify.org/iss-now.json"
  local json
  json="$(curl -sS "$url")"

  local ts lat lon
  ts="$(jq -r '.timestamp' <<< "$json")"
  lat="$(jq -r '.iss_position.latitude' <<< "$json")"
  lon="$(jq -r '.iss_position.longitude' <<< "$json")"

  echo "Timestamp: $ts"
  echo "Latitude : $lat"
  echo "Longitude: $lon"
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
}

usage() {
  cat <<EOF
space-dashboard.sh - small CLI for space data

Usage:
  $0 apod        # NASA Astronomy Picture of the Day
  $0 iss         # current ISS position
  $0 spacex      # next SpaceX launch
  $0 help        # show this help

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
    iss)    iss_position ;;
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

