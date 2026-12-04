#!/usr/bin/env bash
# Uso: ./build.sh [push]

set -e

IMAGE_NAME="dgiorgio/gvm-feed-server"
VERSION="2.5"
TAGS="${VERSION}-$(date +%Y%m%d) ${VERSION} latest"

cd ./build

echo "Building ${IMAGE_NAME}: ${TAGS}"
docker build $(for t in ${TAGS}; do echo "-t ${IMAGE_NAME}:${t}"; done) .

if [ "$1" = "push" ]; then
  for t in ${TAGS}; do
    docker push "${IMAGE_NAME}:${t}"
  done
fi
