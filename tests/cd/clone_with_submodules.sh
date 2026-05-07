#!/bin/bash
# Probably replaceable by a call to imsi
###############################################################################
# clone_with_submodules.sh
#
# Clone a git repository (branch/tag/commit) AND all its submodules,
# recursively, to minimal depth, for minimal disk usage/fast CI setup.
#
# Usage:
#   ./clone_with_submodules.sh <ref> [repo-url] [target-dir]
#
# Arguments:
#   <ref>       Branch, tag, or commit hash to check out (required)
#   [repo-url]  Optional: git repo URL (default: git@gitlab.science.gc.ca:CanESM/CanESM5.git)
#   [target-dir] Optional: Dir to clone into (default: uses <ref> as directory)
#
# Example:
#   ./clone_with_submodules.sh v2.4.0
#   ./clone_with_submodules.sh develop https://gitlab.com/foo/bar.git mydir
#
###############################################################################

set -e

DEFAULT_REPO_URL="git@gitlab.science.gc.ca:CanESM/CanESM5.git"

# --- Usage/help ---
usage() {
  grep '^#' "$0" | cut -c 3-
  exit 1
}

[ "$1" = "-h" ] || [ "$1" = "--help" ] && usage

# --- Positional arguments ---
REF="$1"
REPO_URL="${2:-$DEFAULT_REPO_URL}"
TARGET_DIR="${3:-$REF}"

if [ -z "$REF" ]; then
  echo "Error: No <ref> specified."
  usage
fi

if [ -e "$TARGET_DIR" ]; then
  echo "Error: Target directory '$TARGET_DIR' already exists. Refusing to overwrite."
  exit 1
fi

echo "Cloning '$REPO_URL' at ref '$REF' into directory '$TARGET_DIR'..."

# --- Clone ---
git clone --branch "$REF" "$REPO_URL" "$TARGET_DIR"

CWD=$(pwd)
cd "$TARGET_DIR"

echo "Initializing submodules (shallow, recursively)..."
git submodule update --init --recursive 

echo "Clone completed for ref '$REF' in '$TARGET_DIR'."
cd $CWD
