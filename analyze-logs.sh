#!/usr/bin/env bash

set -euo pipefail

LOG_URL="https://gist.githubusercontent.com/nilbuild/e66c3b9ea89a1a030d3b739eeeef22d0/raw/77fb3ac837a73c4f0206e78a236d885590b7ae35/nginx-access.log"
LOG_FILE="${1:-nginx-access.log}"

# Download the log file if it isn't already present locally
if [[ ! -f "$LOG_FILE" ]]; then
  echo "Downloading nginx-access.log..."
  curl -fsSL "$LOG_URL" -o "$LOG_FILE"
fi

print_top_5() {
  local title="$1"
  local awk_expr="$2"

  echo "$title"
  awk "$awk_expr" "$LOG_FILE" \
    | sort \
    | uniq -c \
    | sort -nr \
    | head -n 5 \
    | awk '{
        count = $1
        $1 = ""
        sub(/^[[:space:]]+/, "")
        print $0 " - " count " requests"
      }'
  echo ""
}

# 1. Top 5 IP addresses ($1)
print_top_5 "Top 5 IP addresses with the most requests:" '{ print $1 }'

# 2. Top 5 most requested paths (2nd field inside "METHOD /path HTTP/x.x")
print_top_5 "Top 5 most requested paths:" '{
  if (match($0, /"[^"]*"/)) {
    req = substr($0, RSTART + 1, RLENGTH - 2)
    split(req, parts, " ")
    if (length(parts[2]) > 0) print parts[2]
  }
}'

# 3. Top 5 response status codes (first number right after the closing quote of the request)
print_top_5 "Top 5 response status codes:" '{
  if (match($0, /"[^"]*"[[:space:]]+[0-9]{3}/)) {
    segment = substr($0, RSTART, RLENGTH)
    sub(/^"[^"]*"[[:space:]]+/, "", segment)
    print segment
  }
}'

# 4. Top 5 user agents (last quoted string on the line)
print_top_5 "Top 5 user agents:" '{
  if (match($0, /"[^"]*"[[:space:]]*$/)) {
    ua = substr($0, RSTART + 1, RLENGTH - 2)
    if (length(ua) > 0) print ua
  }
}'