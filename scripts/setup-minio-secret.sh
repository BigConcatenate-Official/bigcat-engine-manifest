#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  scripts/setup-minio-secret.sh — Generate MinIO S3 credentials secret
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

NAMESPACE="${NAMESPACE:-bigcat}"
SECRET_NAME="bigcat-s3-secret"

ACCESS_KEY="${1:-$(openssl rand -hex 10)}"
SECRET_KEY="${2:-$(openssl rand -hex 20)}"

echo "==> Bigcat S3 Secret Configuration"
echo "  Namespace:  ${NAMESPACE}"
echo "  Secret:     ${SECRET_NAME}"
echo "  Access Key: ${ACCESS_KEY}"
echo "  Secret Key: (generated)"

if kubectl get namespace "${NAMESPACE}" >/dev/null 2>&1; then
  echo "Applying secret '${SECRET_NAME}' to namespace '${NAMESPACE}'..."
  kubectl create secret generic "${SECRET_NAME}" \
    --namespace="${NAMESPACE}" \
    --from-literal=AWS_ACCESS_KEY_ID="${ACCESS_KEY}" \
    --from-literal=AWS_SECRET_ACCESS_KEY="${SECRET_KEY}" \
    --dry-run=client -o yaml | kubectl apply -f -
  echo "Secret successfully applied!"
else
  echo ""
  echo "Namespace '${NAMESPACE}' not found in cluster."
  echo "You can save the secret locally using the following YAML:"
  cat << SECRET_YAML
---
apiVersion: v1
kind: Secret
metadata:
  name: ${SECRET_NAME}
  namespace: ${NAMESPACE}
type: Opaque
stringData:
  AWS_ACCESS_KEY_ID: "${ACCESS_KEY}"
  AWS_SECRET_ACCESS_KEY: "${SECRET_KEY}"
SECRET_YAML
fi
