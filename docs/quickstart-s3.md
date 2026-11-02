# Quickstart: Deploy Bigcat Engine with AWS S3

This guide explains how to deploy Bigcat Engine Free Edition connected to an AWS S3 bucket.

---

## 1. Prerequisites

1. An AWS S3 bucket created (e.g. `my-company-bigcat-data`) in your target AWS region (e.g. `us-east-1` or `ap-southeast-1`).
2. Kubernetes Cluster running in AWS (EKS) with OIDC Provider enabled.
3. AWS IAM Role for Service Accounts (IRSA) with read/write permissions to the S3 bucket:
   ```json
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Effect": "Allow",
         "Action": [
           "s3:GetObject",
           "s3:PutObject",
           "s3:DeleteObject",
           "s3:ListBucket"
         ],
         "Resource": [
           "arn:aws:s3:::<YOUR_S3_BUCKET>",
           "arn:aws:s3:::<YOUR_S3_BUCKET>/*"
         ]
       }
     ]
   }
   ```

---

## 2. Configuration

Edit `kustomize/components/storage-s3/s3-configmap.yaml` (or override in `kustomize/overlays/free-s3/configmaps.yaml`):

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: bigcat-s3-config
data:
  BIGCAT_S3_BACKEND: "aws"
  BIGCAT_S3_BUCKET: "my-company-bigcat-data"
  BIGCAT_S3_REGION: "ap-southeast-1"
```

To annotate the ServiceAccount with your IRSA Role ARN, update `kustomize/base/serviceaccounts.yaml` or use a patch:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: bigcat-engine
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::<ACCOUNT_ID>:role/BigcatEngineS3AccessRole
```

*Tip: You can also configure the bucket, region, and IAM Role directly via `kubectl` CLI without editing YAML:*
```bash
# Set S3 bucket & region
kubectl set data configmap/bigcat-s3-config -n bigcat \
  BIGCAT_S3_BUCKET="<YOUR_S3_BUCKET>" \
  BIGCAT_S3_REGION="<YOUR_AWS_REGION>"

# Attach IRSA IAM Role to ServiceAccount
kubectl annotate sa bigcat-engine -n bigcat \
  eks.amazonaws.com/role-arn="arn:aws:iam::<ACCOUNT_ID>:role/BigcatEngineS3AccessRole" \
  --overwrite
```

---

## 3. Deploy

```bash
# Option A: Deploy single manifest file
kubectl apply -f bigcat-s3.yaml

# Or via remote URL without cloning:
kubectl apply -f https://raw.githubusercontent.com/BigConcatenate-Official/bigcat-engine-manifest/main/bigcat-s3.yaml

# Option B: Deploy via Kustomize overlay
kubectl apply -k kustomize/overlays/free-s3
```

---

## 4. Verification

Verify that Bigcat pods assume the IRSA role and connect to S3:

```bash
kubectl logs -n bigcat -l app.kubernetes.io/name=bigcat-indexer-service --tail=50
```
