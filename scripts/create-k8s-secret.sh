#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="${1:-.env}"
NAMESPACE="${2:-food-ordering}"

if [ ! -f "$ENV_FILE" ]; then
  echo "Missing '$ENV_FILE'. Copy .env.example to .env and set database credentials first." >&2
  exit 1
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

for key in MYSQL_DATABASE MYSQL_USER MYSQL_PASSWORD MYSQL_ROOT_PASSWORD; do
  if [ -z "${!key:-}" ]; then
    echo "Required key '$key' is missing or empty in $ENV_FILE." >&2
    exit 1
  fi
done

kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f - >/dev/null

kubectl create secret generic mysql-secret \
  --namespace "$NAMESPACE" \
  --from-literal=MYSQL_DATABASE="$MYSQL_DATABASE" \
  --from-literal=MYSQL_USER="$MYSQL_USER" \
  --from-literal=MYSQL_PASSWORD="$MYSQL_PASSWORD" \
  --from-literal=MYSQL_ROOT_PASSWORD="$MYSQL_ROOT_PASSWORD" \
  --from-literal=SPRING_DATASOURCE_USERNAME="$MYSQL_USER" \
  --from-literal=SPRING_DATASOURCE_PASSWORD="$MYSQL_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Secret 'mysql-secret' applied cleanly in namespace '$NAMESPACE' from '$ENV_FILE'."
