#!/bin/bash
set -euo pipefail

echo "=================================="
echo "Use Case 15 - Stage Rollback"
echo "=================================="
echo "Release: uc15-stage"
echo "Namespace: claims-stage"
echo "Rollback target: Revision 1"

read -r -p "Approve Stage rollback? (yes/no): " approval

if [[ "$approval" != "yes" ]]; then
  echo "Stage rollback NOT approved."
  exit 1
fi

echo "Stage rollback approved."

helm rollback uc15-stage 1 \
  --namespace claims-stage \
  --wait --timeout 5m

echo "Stage rollback completed."
