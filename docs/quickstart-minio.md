# Quickstart: Deploy Bigcat Engine with MinIO (Zero-Cloud-Cost)

This guide walks you through deploying Bigcat Engine Free Edition using **MinIO** as the S3-compatible storage backend. This setup requires no external cloud resources and is ideal for local testing (Kind, Minikube, K3s, OrbStack) or on-premise clusters.

---

## 1. Prerequisites

- Kubernetes Cluster (v1.26+)
- `kubectl` with Kustomize support (`kubectl kustomize`)
- A default StorageClass provisioned (for MinIO PVC and catalog/broker/search persistent volume claims)

---

## 2. Single-File Quick Install

Apply the single manifest directly:

```bash
# If cloned locally:
kubectl apply -f bigcat-minio.yaml

# Or via remote URL without cloning:
kubectl apply -f https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-minio.yaml
```

---

## 3. Option B: Kustomize Install

Deploy using the Kustomize overlay:

```bash
# 1. (Optional) Customize storage credentials
./scripts/setup-minio-secret.sh

# 2. Deploy free-minio overlay
kubectl apply -k kustomize/overlays/free-minio
```

---

## 4. Verification

Check pod startup status:

```bash
kubectl get pods -n bigcat -w
```

All 9 services + MinIO will initialize:
```text
NAME                                         READY   STATUS    RESTARTS   AGE
bigcat-bff-service-xxxxxxxx-xxxxx           1/1     Running   0          1m
bigcat-broker-service-0                     1/1     Running   0          1m
bigcat-catalog-service-0                    1/1     Running   0          1m
bigcat-indexer-service-xxxxxxxx-xxxxx       1/1     Running   0          1m
bigcat-ingest-service-xxxxx                 1/1     Running   0          1m
bigcat-maintainer-service-xxxxxxxx-xxxxx    1/1     Running   0          1m
bigcat-query-service-xxxxxxxx-xxxxx         1/1     Running   0          1m
bigcat-search-service-0                     1/1     Running   0          1m
bigcat-search-ui-service-xxxxxxxx-xxxxx     1/1     Running   0          1m
minio-xxxxxxxx-xxxxx                        1/1     Running   0          1m
```

---

## 5. Accessing Services

Forward ports to access the web UI and MinIO Console locally:

- **Bigcat Search UI**:
  ```bash
  kubectl port-forward -n bigcat svc/bigcat-search-ui-service 3000:3000
  ```
  Open browser: `http://localhost:3000`

- **MinIO Web Console**:
  ```bash
  kubectl port-forward -n bigcat svc/minio 9001:9001
  ```
  Open browser: `http://localhost:9001` (Default credentials: `minioadmin` / `minioadmin`)

- **BFF / API Ingest**:
  ```bash
  kubectl port-forward -n bigcat svc/bigcat-bff-service 8080:8080
  ```
