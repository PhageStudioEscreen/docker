#!/usr/bin/env bash
set -euo pipefail
image=${1:?Usage: bash verify.sh IMAGE}
docker run --rm -i --network none --cap-drop ALL --security-opt no-new-privileges \
    --read-only --tmpfs /tmp:exec,mode=1777 --mount type=volume,target=/output \
    "$image" bash -s < check.sh
home=$(docker volume create)
trap 'docker volume rm "$home" >/dev/null' EXIT
args=(--rm --network none --cap-drop ALL --security-opt no-new-privileges
      --mount "type=volume,src=$home,dst=/home/builder" -w /home/builder/rk3506)
docker run "${args[@]}" "$image" sh -ec 'test -w .; echo persisted > .test-build'
docker run "${args[@]}" "$image" sh -ec 'test "$(cat .test-build)" = persisted'
echo 'Persistent firmware home check passed.'
