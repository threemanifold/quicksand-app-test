#!/usr/bin/env bash
#
# lint.sh — a tiny, dependency-free Markdown linter.
#
# Checks every .md file tracked by git for:
#   - lines with trailing spaces
#   - lines containing a tab character
#   - files that do not end with a newline
#
# Reports file and line number for each problem, checks every file before
# finishing, and exits 1 if any problems were found, 0 otherwise.
#
# Portable: POSIX-ish bash, works on macOS (BSD) and Linux (GNU).

set -u

# Run from the repository root so git paths resolve consistently.
repo_root="$(git rev-parse --show-toplevel)" || {
  echo "lint: not inside a git repository" >&2
  exit 2
}
cd "$repo_root" || exit 2

TAB="$(printf '\t')"
problems=0

# -z gives NUL-separated names, so paths with spaces or newlines are safe.
while IFS= read -r -d '' file; do
  # Skip anything that isn't a regular readable file (e.g. a deleted path
  # still tracked, or a symlink to nowhere).
  [ -f "$file" ] || continue

  # 1) Trailing spaces: one or more spaces at end of line.
  while IFS= read -r lineno; do
    [ -n "$lineno" ] || continue
    echo "$file:$lineno: trailing space"
    problems=$((problems + 1))
  done < <(grep -nE ' +$' -- "$file" | cut -d: -f1)

  # 2) Tab anywhere in the line.
  while IFS= read -r lineno; do
    [ -n "$lineno" ] || continue
    echo "$file:$lineno: contains a tab"
    problems=$((problems + 1))
  done < <(grep -nF "$TAB" -- "$file" | cut -d: -f1)

  # 3) Missing final newline. A non-empty file whose last byte is not a
  #    newline: tail -c1 returns that byte, and command substitution strips
  #    a trailing newline, so a well-terminated file yields an empty string.
  if [ -s "$file" ] && [ -n "$(tail -c1 -- "$file")" ]; then
    # Report the last line number so the location is actionable.
    last_line="$(grep -c '' -- "$file")"
    echo "$file:$last_line: no newline at end of file"
    problems=$((problems + 1))
  fi
done < <(git ls-files -z '*.md')

if [ "$problems" -ne 0 ]; then
  echo "lint: found $problems problem(s)" >&2
  exit 1
fi

echo "lint: no problems found"
exit 0
