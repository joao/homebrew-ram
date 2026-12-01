#!/bin/bash
# ram [N] — list the top N apps by RAM usage (default 10), with coloured bars
# that shrink to fit the current Terminal window width, followed by a summary
# of total RAM in use vs installed RAM, and swap usage.
# ram -h, ram --help — print usage and exit. "ram help" does the same.

usage() {
  cat <<'EOF'
Usage: ram [N]

List the apps using the most RAM on macOS, default is top 10.

  N                 Optional number of apps to list (default: 10)
  help, -h, --help  Show this help

Each line has a coloured bar sized to the terminal, the memory used,
its share of installed RAM, and the process count.

The summary line shows total memory in use, calculated the same way as
Activity Monitor: app memory (anonymous minus purgeable), wired, and
compressed.
EOF
}

if [ "$#" -gt 1 ]; then
  printf 'ram: unexpected argument: %s\nTry "ram --help" for usage.\n' "$2" >&2
  exit 1
fi

case ${1:-} in
  help|-h|--help)
    usage
    exit 0
    ;;
  '')
    n=10
    ;;
  *[!0-9]*|0)
    printf 'ram: invalid number of apps: %s\nTry "ram --help" for usage.\n' "$1" >&2
    exit 1
    ;;
  *)
    n=$1
    ;;
esac

# Total physical RAM in KB (sysctl gives bytes), used for the % column
total_kb=$(( $(sysctl -n hw.memsize) / 1024 ))

# Current Terminal width in columns; fall back to tput, then to 80
cols=$( { stty size </dev/tty | cut -d' ' -f2; } 2>/dev/null )
[ -z "$cols" ] && cols=$(tput cols 2>/dev/null)
cols=${cols:-80}

# Title
printf '\n\033[1;36m  RAM - Top %s apps\033[0m\n\n' "$n"

# 1) List every process: resident memory (KB) + full executable path
ps -axo rss=,comm= |

# 2) Group processes by app and add up their memory
awk '
  {
    rss = $1
    path = $0; sub(/^ *[0-9]+ +/, "", path)     # strip the number, keep the path
    if (match(path, /[^\/]+\.app\//))            # inside an .app bundle?
      name = substr(path, RSTART, RLENGTH - 5)   #   use the first .app name (Firefox, Claude...)
    else {                                       # otherwise (system tools, daemons)
      k = split(path, a, "/"); name = a[k]       #   use the executable name
    }
    mem[name] += rss                             # total memory per app
    cnt[name]++                                  # number of processes per app
  }
  END { for (x in mem) printf "%d\t%d\t%s\n", mem[x], cnt[x], x }' |

# 3) Biggest first, keep the top N
sort -rn | head -n "$n" |

# 4) Draw each line: rank, name, bar, size, % of RAM, process count
awk -F'\t' -v total="$total_kb" -v n="$n" -v cols="$cols" '
  BEGIN {
    # Fixed-width parts of a line take ~35 columns, plus the name column.
    # Whatever is left goes to the bar (max 30). In narrow windows the bar
    # shrinks first; below 8 columns the name column shrinks too (min 12).
    nw = 26
    bw = cols - 35 - nw
    if (bw > 30) bw = 30
    if (bw < 8) {
      nw -= (8 - bw); if (nw < 12) nw = 12
      bw = cols - 35 - nw
    }
    if (bw < 3) bw = 3
  }
  NR == 1 { max = $1 }                           # the biggest app sets the full bar length
  {
    # Human-readable size
    mb = $1 / 1024
    size = (mb >= 1024) ? sprintf("%.2f GB", mb / 1024) : sprintf("%.0f MB", mb)

    # Bar: solid blocks for this app share, dots for the rest
    w = int(bw * $1 / max); if (w < 1) w = 1
    bar = ""
    for (i = 0; i < bw; i++) bar = bar (i < w ? "█" : "·")

    # Colour by position in the list: top third red, middle yellow, bottom green
    r = (NR - 1) / (n > 1 ? n - 1 : 1)
    c = (r < 0.34) ? "\033[1;31m" : (r < 0.67) ? "\033[1;33m" : "\033[1;32m"

    # Shorten long names and mark them with ~
    name = $3
    if (length(name) > nw) name = substr(name, 1, nw - 1) "~"

    # Print the line (the name column width nw is built into the format)
    fmt = "  \033[2m%2d\033[0m  \033[1m%-" nw "s\033[0m %s%s %9s\033[0m  \033[2m%4.1f%%  %3d proc\033[0m\n"
    printf fmt, NR, name, c, bar, size, 100 * $1 / total, $2
  }'

# 5) Summary: RAM in use vs total RAM, and swap.
#    "Used" is calculated the same way as Activity Monitor's "Memory Used":
#    app memory (anonymous - purgeable) + wired + compressed.
echo

vm_stat |
awk -v total="$(sysctl -n hw.memsize)" -v swap="$(sysctl -n vm.swapusage)" -v cols="$cols" '
  # Bytes -> "12.34 GB" or "512 MB"
  function h(b) { return (b >= 1073741824) ? sprintf("%.2f GB", b / 1073741824) : sprintf("%.0f MB", b / 1048576) }

  # "1024.50M" / "2.00G" (from vm.swapusage) -> bytes
  function tobytes(x,   u, v) {
    u = substr(x, length(x)); v = x + 0
    return (u == "G") ? v * 1073741824 : (u == "M") ? v * 1048576 : (u == "K") ? v * 1024 : v
  }

  # Bar of width bw, filled to fraction f, in colour c
  function bar(f, bw, c,   w, s, i) {
    w = int(bw * f + 0.5); if (f > 0 && w < 1) w = 1; if (w > bw) w = bw
    s = ""
    for (i = 0; i < bw; i++) s = s (i < w ? "█" : "·")
    return c s "\033[0m"
  }

  # Pull the numbers we need out of vm_stat (values are in pages)
  /page size of/            { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]+$/) ps = $i }
  /Anonymous pages/         { anon  = $NF + 0 }
  /Pages purgeable/         { purg  = $NF + 0 }
  /Pages wired down/        { wired = $NF + 0 }
  /occupied by compressor/  { comp  = $NF + 0 }

  END {
    if (ps == 0) ps = 4096
    app  = (anon - purg) * ps; if (app < 0) app = 0
    wd   = wired * ps
    cp   = comp * ps
    used = app + wd + cp

    # RAM line: green < 60%, yellow < 85%, red above
    pct = 100 * used / total
    c = (pct < 60) ? "\033[1;32m" : (pct < 85) ? "\033[1;33m" : "\033[1;31m"

    # Swap in use, shown dimmed at the end of the line. vm.swapusage looks like:
    #   total = 2048.00M  used = 1024.50M  free = 1023.50M  (encrypted)
    split(swap, s, " ")
    su = tobytes(s[6])
    if (su < 0) su = 0

    # Same column layout as the app list: work out its name width (nw) and
    # bar width (bw) so the RAM bar starts in the same column and is never longer
    nw = 26
    bw = cols - 35 - nw
    if (bw > 30) bw = 30
    if (bw < 8) {
      nw -= (8 - bw); if (nw < 12) nw = 12
      bw = cols - 35 - nw
    }

    # The text after the bar is longer than in the app lines, so shrink the
    # bar further if needed to keep the whole line inside the window
    tail = sprintf(" %9s / %s  %.0f%%", h(used), h(total), pct)
    room = cols - (7 + nw) - length(tail)
    if (bw > room) bw = room
    if (bw < 3) bw = 3

    # Used size is right-aligned in 9 columns, like the app sizes above,
    # so its unit lines up with theirs
    fmt = "      \033[1m%-" nw "s\033[0m %s \033[1m%9s\033[0m / %s  \033[2m%.0f%%\033[0m\n"
    printf fmt, "Total", bar(used / total, bw, c), h(used), h(total), pct

    # Swap on its own line, dimmed, with its unit lined up the same way
    # printf "%" (7 + nw + bw) "s \033[2m%9s swap\033[0m\n", "", h(su)
  }'
echo
