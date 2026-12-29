#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export ANSIBLE_NOCOLOR=1
play=(ansible-playbook -c local -i localhost, -e
  "basic_user=admin basic_password=pass domain_name=test.local acme_email=test@test.local" test.yml)
"${play[@]}"
echo 'Checking idempotence on the same container'
"${play[@]}" | tee /tmp/grid-recap.log
grep -Eq '^localhost +: .*changed=0 +unreachable=0 +failed=0 .*ignored=0' /tmp/grid-recap.log || {
  echo 'Second run must complete without changes or ignored errors' >&2
  exit 1
}

# Compose must preserve the bcrypt dollar signs from the rendered .env file.
cd /opt/ui-tests-infra
docker compose config --format json | python3 -c '
import json, pathlib, sys
labels = json.load(sys.stdin)["services"]["selenium-hub"]["labels"]
entry = pathlib.Path(".htpasswd").read_text().strip()
if not entry.startswith("admin:$2") or labels["traefik.http.middlewares.auth.basicauth.users"].replace("$$", "$") != entry:
    sys.exit("Compose did not preserve the Basic Auth entry")
'
