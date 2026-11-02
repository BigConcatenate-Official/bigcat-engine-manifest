# Secrets Management

When managing Kubernetes manifests, sensitive credentials like `AWS_SECRET_ACCESS_KEY` or MinIO root credentials must **never** be stored in plaintext.

Here are recommended patterns for managing secrets with this repository:

---

## 1. Local Development (Ignored `.env`)

In development, Kustomize can generate secrets from a local `.env` file that is excluded in `.gitignore`:

```bash
./scripts/setup-minio-secret.sh
```

---

## 2. Sealed Secrets (Bitnami)

Encrypt the secret client-side with `kubeseal`:

```bash
kubectl create secret generic bigcat-s3-secret \
  --namespace=bigcat \
  --from-literal=AWS_ACCESS_KEY_ID="minioadmin" \
  --from-literal=AWS_SECRET_ACCESS_KEY="secure-password" \
  --dry-run=client -o yaml | \
  kubeseal -o yaml > kustomize/overlays/free-minio/sealed-secret.yaml
```

Commit `sealed-secret.yaml` safely to Git. The SealedSecrets controller inside the cluster decrypts it automatically.

---

## 3. External Secrets Operator (ESO) / HashiCorp Vault / AWS Secrets Manager

Define an `ExternalSecret` resource that syncs from AWS Secrets Manager or Vault:

```yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: bigcat-s3-secret
  namespace: bigcat
spec:
  refreshInterval: "1h"
  secretStoreRef:
    name: aws-secrets-manager
    kind: ClusterSecretStore
  target:
    name: bigcat-s3-secret
  data:
    - secretKey: AWS_ACCESS_KEY_ID
      remoteRef:
        key: bigcat/storage
        property: access_key
    - secretKey: AWS_SECRET_ACCESS_KEY
      remoteRef:
        key: bigcat/storage
        property: secret_key
```
