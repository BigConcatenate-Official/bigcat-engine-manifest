<div align="center">

# 🐱 Bigcat Engine — Kubernetes Manifests

**Ultra-fast, distributed log search & analytics engine designed for cloud-native scale.**  
*Deploy instantly on Kubernetes with AWS S3 or built-in MinIO. 100% Free.*

[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-v1.26+-326ce5.svg?logo=kubernetes&logoColor=white)](https://kubernetes.io)
[![Kustomize](https://img.shields.io/badge/Kustomize-v5.0+-blue?logo=kubernetes&logoColor=white)](https://kustomize.io)
[![Architecture](https://img.shields.io/badge/Arch-AMD64%20%7C%20ARM64-orange)](https://github.com/BigConcatenate-Official/bigcat-engine)
[![Storage](https://img.shields.io/badge/Storage-S3%20%7C%20MinIO-success?logo=amazon-s3&logoColor=white)](https://min.io)

---

[Quick Start](#-quick-start) •
[Architecture](#-architecture--dataflow) •
[Storage Flavors](#-storage-flavors-at-a-glance) •
[Service Directory](#-microservice-directory) •
[Documentation](#-documentation)

</div>

---

## 🌟 Why Bigcat Engine?

Bigcat Engine is a next-generation log search engine engineered in modern C++ and TypeScript. It replaces complex, resource-heavy ELK stacks with a streamlined columnar storage architecture backed by object storage.

- ⚡ **Microsecond Ingestion:** High-throughput HTTP/HTTPS ingest gateway with durable, low-latency Raft WAL replication before asynchronous segment compaction.
- 🔍 **Sub-Second Lucene Search:** Instant columnar search, Term aggregations, Date Histograms, and Stats across distributed segment partitions.
- 💰 **100% Free Edition:** Fully-featured edition without node limits, volume quotas, or expiring trial keys.
- ☁️ **Dual-Mode Object Storage:** Run cloud-native on **AWS S3** using native IAM/IRSA, or run 100% air-gapped/on-premise with built-in **MinIO**.
- 🎯 **Cluster-Tuned Resource Sizing:** Sized from live cluster telemetry with zero CPU/memory limits to enable native Downward API CPU autotuning without CFS quota throttling or OOMKills.
- 🖥️ **Full-Featured Web Console:** Out-of-the-box exploration Search UI (`:3000`), BFF API gateway (`:8080`), and native Grafana plugin support.

---

## 🚀 Quick Start

Deploy Bigcat Engine on your Kubernetes cluster (Kind, Minikube, K3s, EKS, GKE, AKS, or Bare-Metal) in under 60 seconds with a single command.

### Option 1: MinIO Storage (Recommended for Local Dev & On-Premise)

Zero external cloud dependencies. Deploys Bigcat with an in-cluster S3-compatible MinIO instance and persistent volume in a single command:

```bash
kubectl apply -f https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-minio.yaml
```

---

### Option 2: AWS S3 Storage (Recommended for Cloud Production)

Connects Bigcat directly to your AWS S3 bucket using native **IAM Roles for Service Accounts (IRSA)** or **AWS Credentials**.

Deploy directly without cloning:

#### Method 1: Streamed Single Command
Stream the manifest with your S3 bucket, AWS region, and IAM Role ARN directly to `kubectl`:

```bash
curl -s https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-s3.yaml | \
  sed 's|<YOUR_S3_BUCKET>|my-company-bigcat-data|g' | \
  sed 's|<YOUR_AWS_REGION>|ap-southeast-1|g' | \
  sed 's|# eks.amazonaws.com/role-arn:.*|eks.amazonaws.com/role-arn: "arn:aws:iam::<ACCOUNT_ID>:role/BigcatEngineS3Role"|g' | \
  kubectl apply -f -
```

---

#### Method 2: Download Single File & Apply
Download the single YAML manifest file, set your bucket, and apply:

```bash
# 1. Download the single manifest
curl -O https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-s3.yaml

# 2. Set your S3 bucket & region
sed -i '' 's|<YOUR_S3_BUCKET>|my-company-bigcat-data|g' bigcat-s3.yaml
sed -i '' 's|<YOUR_AWS_REGION>|ap-southeast-1|g' bigcat-s3.yaml

# 3. Apply
kubectl apply -f bigcat-s3.yaml
```

> 📖 **Full IAM Policy Details:** See the [AWS S3 Quickstart Guide](docs/quickstart-s3.md) for IAM JSON policy templates and EKS OIDC setup.

## 🌐 Verify & Access Services

Once applied, monitor pod initialization until all services are `Running`:

```bash
kubectl get pods -n bigcat -w
```

### 1. Open the Web Search Console
Forward the Web UI port to explore logs interactively:
```bash
kubectl port-forward -n bigcat svc/bigcat-search-ui-service 3000:3000
```
👉 Open your browser at **[http://localhost:3000](http://localhost:3000)** (auto-authenticates as Administrator).

### 2. (MinIO only) Access MinIO Web Console
```bash
kubectl port-forward -n bigcat svc/minio 9001:9001
```
👉 Open **[http://localhost:9001](http://localhost:9001)** (Default login: `minioadmin` / `minioadmin`).

### 3. Ingest Your First Log Records
Send structured JSON events through the Ingest Gateway:
```bash
# Forward Ingest Gateway port
kubectl port-forward -n bigcat svc/bigcat-ingest-service 8443:8443 &

# Push a sample log record
curl -X POST http://localhost:8443/api/v1/collections/app-logs/ingest \
  -H "Content-Type: application/json" \
  -d '{
    "records": [
      {
        "timestamp": '$(date +%s%3N)',
        "level": "INFO",
        "service": "checkout-api",
        "message": "Payment processed successfully",
        "trace_id": "tr-88f2a1b9c"
      }
    ]
  }'
```

---

## 🏛️ Architecture & Dataflow

```text
               Log Shippers / HTTP Clients (Fluentbit / Vector / Otel)
                                      │
                                      │ HTTPS POST (Port 8443)
                                      ▼
                        ┌───────────────────────────┐
                        │   bigcat-ingest-service   │
                        └─────────────┬─────────────┘
                                      │ gRPC (Port 9092)
                                      ▼
                        ┌───────────────────────────┐
                        │   bigcat-broker-service   │◄─── Partition Raft WAL
                        └──────┬─────────────┬──────┘
                               │             │
                Segment Stream │             │ Compacted WAL
                               ▼             ▼
                 ┌──────────────────┐   ┌───────────────────┐
                 │ bigcat-indexer   │   │ bigcat-maintainer │
                 └────────┬─────────┘   └─────────┬─────────┘
                          │                       │
                          ▼                       ▼
            ═════════════════════════════════════════════════
                 Object Storage Layer (AWS S3  or  MinIO)
            ═════════════════════════════════════════════════
                          ▲                       ▲
                          │ Columnar Segments     │ Schema Sync
                          │                       │
                 ┌────────┴─────────┐   ┌─────────┴─────────┐
                 │  bigcat-search   │   │  bigcat-catalog   │ (Raft Port 10094)
                 └────────▲─────────┘   └───────────────────┘
                          │ gRPC (:9094)
                 ┌────────┴─────────┐
                 │   bigcat-query   │ (Query Coordinator)
                 └────────▲─────────┘
                          │ HTTPS (:8443)
                 ┌────────┴─────────┐
                 │    bigcat-bff    │ (API Gateway & Sessions)
                 └────────┬─────────┘
                          │ HTTP (:8080)
                          ▼
            ┌───────────────────────────┐
            │ bigcat-search-ui (:3000)  │ (Web Search Console)
            └───────────────────────────┘
```

---

## ⚖️ Storage Flavors at a Glance

| Feature | MinIO Edition (`bigcat-minio.yaml`) | AWS S3 Edition (`bigcat-s3.yaml`) |
| :--- | :--- | :--- |
| **Best For** | Local testing, Bare-metal, Edge, Air-gapped clusters | AWS EKS, Hybrid Cloud production workloads |
| **Storage Backend** | Embedded MinIO container (`quay.io/minio/minio`) | Managed AWS S3 Bucket |
| **Authentication** | Kubernetes Secret (`bigcat-s3-secret`) | AWS IAM Roles for Service Accounts (IRSA) |
| **Persistence** | In-cluster PersistentVolumeClaim (default 20Gi) | Unlimited cloud durability & scalability |
| **External Cost** | **$0.00** (Zero external cloud dependencies) | Standard AWS S3 storage pricing |
| **Instant Command** | `kubectl apply -f https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-minio.yaml` | `curl -s https://raw.githubusercontent.com/.../bigcat-s3.yaml \| sed ... \| kubectl apply -f -` |

---

## 📦 Microservice Directory

All Bigcat microservices run with non-root security contexts and request-only resource reservations tuned from live cluster profiling:

| Service Name | Type | Ports | Role & Description |
| :--- | :--- | :--- | :--- |
| **`bigcat-catalog-service`** | StatefulSet | `9095` (gRPC), `10094` (Raft) | Metadata registry, dynamic Schema 1.0 management, and consensus coordinator. |
| **`bigcat-broker-service`** | StatefulSet | `9092` (gRPC), `50052` (BVTP), `10094` (Raft) | High-speed message broker with partition WAL Raft replication. |
| **`bigcat-indexer-service`** | Deployment | `9090` (Metrics) | Inverted index builder, columnar segment packaging, and storage writer. |
| **`bigcat-search-service`** | StatefulSet | `9094` (gRPC), `50052` (BVTP) | Segment search worker executing distributed term/histogram queries. |
| **`bigcat-query-service`** | Deployment | `8443` (HTTPS) | Distributed query coordinator, planner, and result aggregator. |
| **`bigcat-ingest-service`** | DaemonSet | `8443` (HTTPS) | High-throughput entrypoint for log shippers (gzip/NDJSON support). |
| **`bigcat-maintainer-service`** | Deployment | `9090` (Metrics) | Background segment compaction, collection retention enforcement, and cleanup. |
| **`bigcat-bff-service`** | Deployment | `8080` (HTTP) | Backend-For-Frontend serving API session tokens and role-based access. |
| **`bigcat-search-ui-service`** | Deployment | `3000` (HTTP) | Modern Web console for visual log inspection and cluster monitoring. |
| **`minio`** *(free-minio only)* | Deployment | `9000` (API), `9001` (Web) | Embedded S3-compatible object storage server. |

---

## 🏗️ Repository Layout

```text
bigcat-engine-manifest/
├── bigcat-minio.yaml                  # 🚀 Complete Bigcat deployment with MinIO (Ready-to-apply single file)
├── bigcat-s3.yaml                     # 🚀 Complete Bigcat deployment with AWS S3 (Ready-to-apply single file)
├── README.md                          # Documentation and quickstart guide
├── LICENSE                            # Apache 2.0 License
├── docs/                              # Detailed step-by-step guides
│   ├── quickstart-minio.md
│   ├── quickstart-s3.md
│   └── secrets-management.md
└── kustomize/                         # Modular Kustomize sources
    ├── base/                          # 9 Core microservices + Schema 1.0 definitions
    ├── components/                    # Modular storage & ingress components
    └── overlays/                      # Environment overlays (free-minio, free-s3)
```

---

## 🛠️ Instant Deployment Cheatsheet

| Storage Flavor | Instant Deployment Command |
| :--- | :--- |
| **MinIO (Local / On-Premise)** | `kubectl apply -f https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-minio.yaml` |
| **AWS S3 (Cloud / EKS)** | `curl -s https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-s3.yaml \| sed 's\|<YOUR_S3_BUCKET>\|<bucket>\|g' \| sed 's\|<YOUR_AWS_REGION>\|<region>\|g' \| kubectl apply -f -` |

---

## 📖 Documentation

- 📘 **[Quickstart Guide: MinIO Deployment](docs/quickstart-minio.md)**
- ☁️ **[Quickstart Guide: AWS S3 & IRSA Setup](docs/quickstart-s3.md)**
- 🔐 **[Kubernetes Secrets Management & Encryption](docs/secrets-management.md)**
- 💻 **[Upstream Engine Source Code](https://github.com/BigConcatenate-Official/bigcat-engine)**

---

## 📄 License

Licensed under the **Apache License, Version 2.0**. See the [LICENSE](LICENSE) file for complete details.
