#!/usr/bin/env bash
#
# The gate for this repo: the GitHub workflow runs this script and nothing
# else, so a local pass is a CI pass. Run it before committing.
#
# The broker test needs the gwbase dev broker (gw-dev-rabbit, started from
# gridworks-base with ./arm.sh or ./x86.sh). When one answers on
# localhost:5672 the script points GWMM_TEST_RABBIT_URL at its d1__1 vhost;
# without one the test self-skips.
#
# Usage: ./ci.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

step() { printf '\n=== %s ===\n' "$1"; shift; "$@"; }

step "uv sync (locked)" uv sync --all-groups --locked
step "ruff check" uv run ruff check --no-fix .
step "ruff format --check" uv run ruff format --check .
step "pyright" uv run pyright
# -P keeps the snapshot folder off sys.path: run from inside it, its
# `types/` package would shadow the standard library's.
step "sema snapshot staging check" uv run python -P \
  src/gwmm/sema/check_staging.py src/gwmm/sema_seed_request.yaml \
  --deploy-branch main

if nc -z localhost 5672 2>/dev/null; then
  export GWMM_TEST_RABBIT_URL="${GWMM_TEST_RABBIT_URL:-amqp://smqPublic:smqPublic@localhost:5672/d1__1}"
else
  echo "NOTE: no broker on localhost:5672 — the broker test will self-skip."
fi
step "tests" uv run pytest -q

printf '\nAll checks passed.\n'
