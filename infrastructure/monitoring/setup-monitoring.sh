#!/usr/bin/env bash
# Sets up cluster monitoring for the DigitalOcean Kubernetes (DOKS) cluster:
#   1. metrics-server, so `kubectl top nodes|pods` works.
#   2. DigitalOcean alert policies (CPU, memory, disk) on every node, emailed to the team.
#
# Safe to re-run: anything that already exists is skipped.
#
# Usage:
#   ALERT_EMAIL=you@example.com ./infrastructure/monitoring/setup-monitoring.sh
#   DRY_RUN=1 ALERT_EMAIL=you@example.com ./infrastructure/monitoring/setup-monitoring.sh   # print only
#
# Requires: doctl (authenticated: `doctl auth init`) and kubectl pointed at the cluster
#   (`doctl kubernetes cluster kubeconfig save <cluster-name>`).
set -euo pipefail

CLUSTER_NAME="${CLUSTER_NAME:-k8s-ece1779}"
ALERT_EMAIL="${ALERT_EMAIL:?Set ALERT_EMAIL to the address that should receive alerts}"
WINDOW="${WINDOW:-5m}"            # how long a threshold must be exceeded before alerting
DRY_RUN="${DRY_RUN:-0}"

run() {
  if [ "$DRY_RUN" = "1" ]; then echo "[dry run] $*"; else "$@"; fi
}

CLUSTER_ID="$(doctl kubernetes cluster get "$CLUSTER_NAME" --format ID --no-header)"
CLUSTER_REGION="$(doctl kubernetes cluster get "$CLUSTER_NAME" --format Region --no-header)"
# doctl names the kubeconfig context do-<region>-<cluster-name>. Passing it explicitly
# avoids acting on whatever cluster (e.g. minikube) kubectl currently points at.
KUBE_CONTEXT="${KUBE_CONTEXT:-do-${CLUSTER_REGION}-${CLUSTER_NAME}}"
echo "Cluster: $CLUSTER_NAME ($CLUSTER_ID), kubectl context: $KUBE_CONTEXT"

# --- 1. metrics-server -------------------------------------------------------
# Installs the DigitalOcean 1-click app into the `metrics-server` namespace.
if [ -n "$(kubectl --context "$KUBE_CONTEXT" get pods -n metrics-server -o name 2>/dev/null)" ]; then
  echo "metrics-server already installed: skipping"
else
  echo "Installing metrics-server"
  run doctl kubernetes 1-click install "$CLUSTER_ID" --1-clicks metrics-server
fi

# --- 2. Alert policies -------------------------------------------------------
# DOKS tags every worker node with `k8s:<cluster-id>`, so tagging the policy with that
# covers all current and future nodes without listing Droplet IDs.
TAG="k8s:${CLUSTER_ID}"
# `doctl monitoring alert list` ignores --format, so read the descriptions from JSON.
# JSON escapes > and < as > / <, so turn them back before comparing.
EXISTING="$(doctl monitoring alert list -o json \
  | grep -o '"description": *"[^"]*"' \
  | sed 's/.*: *"//; s/"$//; s/\\u003e/>/g; s/\\u003c/</g')"

create_alert() {
  local type="$1" value="$2" description="$3"
  if grep -Fxq "$description" <<<"$EXISTING"; then
    echo "Alert exists: $description (skipping)"
    return
  fi
  echo "Creating alert: $description"
  run doctl monitoring alert create \
    --type "$type" --compare GreaterThan --value "$value" --window "$WINDOW" \
    --tags "$TAG" --emails "$ALERT_EMAIL" --description "$description"
}

create_alert "v1/insights/droplet/cpu"                          80 "ECE1779 node CPU > 80%"
create_alert "v1/insights/droplet/memory_utilization_percent"   85 "ECE1779 node memory > 85%"
create_alert "v1/insights/droplet/disk_utilization_percent"     80 "ECE1779 node disk > 80%"

# --- 3. Verify ---------------------------------------------------------------
echo
echo "Verification:"
echo "  kubectl --context $KUBE_CONTEXT top nodes && kubectl --context $KUBE_CONTEXT top pods -n ece1779"
echo "  doctl monitoring alert list"
