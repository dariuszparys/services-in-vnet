#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
run_id="vnet-smoke-$$-$RANDOM"
web_image="$run_id-web"
function_image="$run_id-function"
network=
web=
function_app=

cleanup() {
  local status=$?
  for container in "$function_app" "$web"; do
    if [[ -n "$container" ]]; then
      if ((status != 0)); then
        docker logs --tail 60 "$container" >&2 || true
      fi
      docker rm -f "$container" >/dev/null || true
    fi
  done
  if [[ -n "$network" ]]; then
    docker network rm "$network" >/dev/null || true
  fi
  docker image rm "$function_image" "$web_image" >/dev/null 2>&1 || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

docker build --platform linux/amd64 --tag "$web_image" src/flask_app_service
docker build --platform linux/amd64 --tag "$function_image" src/call_any_url

network=$(docker network create --internal "$run_id")
run_options=(--detach --platform linux/amd64 --network "$network" --env 'NO_PROXY=*')
web=$(docker run "${run_options[@]}" --network-alias web "$web_image")
function_app=$(docker run "${run_options[@]}" --network-alias function \
  --env AzureWebJobsSecretStorageType=files --env FUNCTIONS_WORKER_RUNTIME=python "$function_image")

docker exec -i "$web" python - <<'PY'
import platform
import time
from urllib.error import URLError
from urllib.request import urlopen

url = "http://function/api/goto?url=http://web:5000/"
expected = f"Hello, world. (running on {platform.release()})"
deadline = time.monotonic() + 120
while True:
    try:
        with urlopen(url, timeout=5) as response:
            body = response.read().decode()
            if response.status != 200 or body != expected:
                raise SystemExit(f"Unexpected response: HTTP {response.status}, {body!r}")
            print(f"Function called Flask: HTTP {response.status}, {body}")
            break
    except (URLError, ConnectionError, TimeoutError) as error:
        if time.monotonic() >= deadline:
            raise SystemExit(f"Function did not become ready: {error}")
        time.sleep(2)
PY
