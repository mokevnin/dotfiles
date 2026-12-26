#!/usr/bin/env bash
# One-line status line:
# model effort | directory | branch and git state | lines changed | context | rate limits | account.
# Any piece whose data is missing is left out.
input=$(cat)

# One jq pass over the input; fields are joined with the unit separator,
# because a whitespace IFS would collapse empty fields.
IFS=$'\x1f' read -r model effort fast dir ctx added removed five five_reset week week_reset < <(
  jq -r '[
    .model.display_name, .effort.level, .fast_mode,
    (.workspace.current_dir // .cwd),
    .context_window.used_percentage,
    .cost.total_lines_added, .cost.total_lines_removed,
    .rate_limits.five_hour.used_percentage, .rate_limits.five_hour.resets_at,
    .rate_limits.seven_day.used_percentage, .rate_limits.seven_day.resets_at
  ] | map(if . == null then "" else tostring end) | join("\u001f")' <<<"$input"
)

# The logged-in account lives in .claude.json and changes on /login.
account=$(jq -r '.oauthAccount.emailAddress // empty' "${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json" 2>/dev/null)
[ -z "$account" ] && [ -n "$ANTHROPIC_API_KEY" ] && account="API key"

branch="" ahead="" behind="" dirty=""
if [ -n "$dir" ]; then
  gs=$(git --no-optional-locks -C "$dir" status --porcelain=v2 --branch 2>/dev/null)
  if [ -n "$gs" ]; then
    branch=$(sed -n 's/^# branch\.head //p' <<<"$gs")
    [ "$branch" = "(detached)" ] && branch=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null)
    read -r ahead behind < <(sed -n 's/^# branch\.ab +\([0-9]*\) -\([0-9]*\)$/\1 \2/p' <<<"$gs")
    grep -qv '^#' <<<"$gs" && dirty="*"
  fi
fi

now=$(date +%s)
# Time left until a unix timestamp: 5d3h, 2h10m or 42m.
left() {
  local s=$(( $1 - now )) d h m
  (( s < 0 )) && s=0
  d=$(( s / 86400 )) h=$(( s % 86400 / 3600 )) m=$(( s % 3600 / 60 ))
  if (( d > 0 )); then echo "${d}d${h}h"; elif (( h > 0 )); then echo "${h}h${m}m"; else echo "${m}m"; fi
}

sep=$(printf ' \033[2m|\033[0m ')
out=""
add() { if [ -n "$out" ]; then out="$out$sep$1"; else out="$1"; fi; }

if [ -n "$model" ]; then
  m=$(printf '\033[35m%s\033[0m' "$model")
  [ -n "$effort" ] && m="$m $(printf '\033[2m%s\033[0m' "$effort")"
  [ "$fast" = "true" ] && m="$m $(printf '\033[33mfast\033[0m')"
  add "$m"
fi

[ -n "$dir" ] && add "$(printf '\033[36m%s\033[0m' "${dir##*/}")"

if [ -n "$branch" ]; then
  b=$(printf '\033[34m%s\033[0m' "$branch")
  [ -n "$dirty" ] && b="$b$(printf '\033[33m*\033[0m')"
  [ "${ahead:-0}" -gt 0 ] && b="$b $(printf '\033[32m↑%s\033[0m' "$ahead")"
  [ "${behind:-0}" -gt 0 ] && b="$b $(printf '\033[31m↓%s\033[0m' "$behind")"
  add "$b"
fi

if [ "${added:-0}" -gt 0 ] || [ "${removed:-0}" -gt 0 ]; then
  add "$(printf '\033[32m+%s\033[0m \033[31m−%s\033[0m' "${added:-0}" "${removed:-0}")"
fi

[ -n "$ctx" ] && add "$(printf '\033[33mctx %.0f%%\033[0m' "$ctx")"

limits=""
if [ -n "$five" ]; then
  limits=$(printf '\033[32m5h %.0f%%\033[0m' "$five")
  [ -n "$five_reset" ] && limits="$limits $(printf '\033[2m↻%s\033[0m' "$(left "$five_reset")")"
fi
if [ -n "$week" ]; then
  w=$(printf '\033[32m7d %.0f%%\033[0m' "$week")
  [ -n "$week_reset" ] && w="$w $(printf '\033[2m↻%s\033[0m' "$(left "$week_reset")")"
  limits="${limits:+$limits }$w"
fi
[ -n "$limits" ] && add "$limits"

[ -n "$account" ] && add "$(printf '\033[2m%s\033[0m' "$account")"

printf '%s' "$out"
