#!/usr/bin/env bash
# Copies the exercise template (lecture_service/exercises-template/) into the exercises/
# folder of a lecture: for the first setup and for updates (`make update` in exercises/).
# Run it from the lecture root:
#
#   bash exercises/_quarto/update-exercises.sh [<branch>]    # <branch> of lecture_service, default main
#
# Replaces _quarto.yml, quarto.mk, Makefile, .gitignore, README.md and the whole _quarto/
# folder; touches nothing else (README.md#files-and-ownership). Needs bash, curl and tar.

set -euo pipefail

# The braces make bash read the whole script before it runs: the update replaces this file.
{
  [[ -d exercises ]] || { echo "error: no exercises/ folder here; run this from the lecture root" >&2; exit 1; }
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "https://api.github.com/repos/slds-lmu/lecture_service/tarball/${1:-main}" |
    tar -xz -C "$tmp" --strip-components=1
  template="$tmp/exercises-template"
  cp "$template"/{_quarto.yml,quarto.mk,Makefile,.gitignore,README.md} exercises/
  rm -rf exercises/_quarto
  cp -R "$template/_quarto" exercises/_quarto
  echo "Updated exercises/ from lecture_service (${1:-main}). Review the changes (git diff) before committing them."
  exit
}
