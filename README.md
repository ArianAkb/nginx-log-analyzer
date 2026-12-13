# Nginx Log Analyzer

A Bash script that reads a raw Nginx access log and reports the top 5 values for the fields that matter during triage: client IPs, requested paths, HTTP status codes, and user agents.

It answers the first questions you ask when traffic or errors look wrong — *who is hitting us, what are they requesting, and what are we returning?*

## What it reports

- Top 5 client IP addresses by request count
- Top 5 most requested paths
- Top 5 response status codes
- Top 5 user agents

## Requirements

- `bash`
- `awk`, `sort`, `uniq`, `head`, `curl`

No external packages or language runtimes are needed.

## Usage

```bash
chmod +x analyze-logs.sh

# Analyze the bundled sample log (downloaded on first run if not present)
./analyze-logs.sh

# Analyze a specific file, e.g. a server log you copied locally
./analyze-logs.sh /var/log/nginx/access.log
```

If the default log file is missing, the script downloads a public sample Nginx access log with `curl` so the analyzer can be tried without a server.

## Example output

```text
Top 5 IP addresses with the most requests:
178.128.94.113 - 1087 requests
142.93.136.176 - 1087 requests
138.68.248.85 - 1087 requests
159.89.185.30 - 1086 requests
86.134.118.70 - 277 requests

Top 5 most requested paths:
/v1-health - 4560 requests
/ - 270 requests
/v1-me - 232 requests
/v1-list-workspaces - 127 requests
/v1-list-timezone-teams - 75 requests

Top 5 response status codes:
200 - 5740 requests
404 - 937 requests
304 - 621 requests
400 - 260 requests
403 - 23 requests

Top 5 user agents:
DigitalOcean Uptime Probe 0.22.0 (https://digitalocean.com) - 4347 requests
Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36 - 513 requests
Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/129.0.0.0 Safari/537.36 - 332 requests
Custom-AsyncHttpClient - 294 requests
Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36 - 282 requests
```

## What the sample reveals

The numbers are more useful than they first appear:

- **Most traffic is synthetic.** 4,347 requests come from `DigitalOcean Uptime Probe`, and 4,560 of the 5,740 `200` responses are to `/v1-health`. Actual user traffic is a small fraction of the total, so raw request counts overstate real usage.
- **404 is the second most common status code** (937), ahead of `304` (621), `400` (260), and `403` (23). That is the first thing worth investigating: missing routes, stale links, or scanners.
- **A small set of IPs dominates volume**, each with roughly 1,087 requests — consistent with a small number of health-checking sources rather than organic distribution.

This is exactly the reasoning a log summary is for: separate signal from noise before digging into the log itself.

## How it works

The script runs with `set -euo pipefail`, so a failed download, an unreadable file, or an error inside a pipeline stops execution instead of producing misleading output.

All four reports go through one helper, `print_top_5`, which receives a title and an `awk` expression, then applies the same pipeline:

```text
awk '<expression>' "$LOG_FILE" | sort | uniq -c | sort -nr | head -n 5
```

The expressions differ in how they pull the field out of a combined-format line:

- **IP addresses** — the first whitespace-separated field (`$1`).
- **Paths** — the request is quoted (`"GET /path HTTP/1.1"`). The script matches the quoted segment, splits it, and takes the second token.
- **Status codes** — matches a quoted request followed by a three-digit code, then extracts the code.
- **User agents** — the last quoted string on the line.

Because Nginx records the request and user agent as quoted strings containing spaces, plain field splitting does not work; the regex-based extraction is what makes the analysis reliable.

## Limitations and roadmap

- **Whole file only.** There is no time-window filtering yet, so a multi-day log is summarized as one block.
- **Text output only.** Consumption by another tool requires parsing.
- **Not a log platform.** For high-volume or retained logs, Loki, Elasticsearch, or a hosted logging service is the right tool; this script is for quick offline triage.
- **Planned improvements:** `--since` / `--until` filtering, `--json` output, configurable top-N, and a Prometheus textfile mode so results can be graphed in Grafana alongside other host and service metrics.

## License

MIT
