#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/vellankikoti/git-docker-kubernetes-zero-to-hero.git"
WORK_DIR="$(cd "$(dirname "$0")/.." && pwd)/.upstream-app"

if [[ ! -d "$WORK_DIR/.git" ]]; then
  git clone --depth 1 "$REPO_URL" "$WORK_DIR"
else
  git -C "$WORK_DIR" pull --ff-only
fi

APP_DIR="$WORK_DIR/apps/api"
test -f "$APP_DIR/app.py"
test -f "$APP_DIR/static/index.html"

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
docker build -f "$ROOT_DIR/Dockerfile" \
  --build-arg APP_VERSION=1.0.0 \
  -t cats-vs-dogs:1.0.0 "$APP_DIR"

docker build -f "$ROOT_DIR/Dockerfile" \
  --build-arg APP_VERSION=2.0.0 \
  -t cats-vs-dogs:2.0.0 "$APP_DIR"

echo
echo "Built images:"
docker images cats-vs-dogs
