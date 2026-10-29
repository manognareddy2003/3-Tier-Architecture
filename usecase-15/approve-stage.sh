#!/bin/bash
set -euo pipefail

echo "=================================="
echo "Use Case 15 - Stage Promotion"
echo "=================================="
echo "Target namespace: claims-stage"
echo "Helm release: uc15-stage"

read -r -p "Approve Stage deployment? (yes/no): " approval

if [[ "$approval" != "yes" ]]; then
  echo "Stage deployment NOT approved."
  exit 1
fi

echo "Stage deployment approved."

helm upgrade --install uc15-stage ./claims-chart \
  --namespace claims-stage \
  -f ./claims-chart/values-common.yaml \
  -f ./claims-chart/values-stage.yaml \
  --wait --timeout 5m
