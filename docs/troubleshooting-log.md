# Troubleshooting & DevSecOps Incident Log

## 1. Local S3 Virtual-Hosted-Style DNS Lookup Failure
- **Symptom:** `terraform apply` failed when creating `aws_s3_bucket.cloudtrail_logs` with `dial tcp: lookup <bucket>.localhost: no such host`.
- **Root Cause:** Terraform defaults to virtual-hosted-style S3 URLs (`<bucket>.localhost:4566`), which Windows DNS cannot resolve locally.
- **Resolution:** Added `s3_use_path_style = true` inside the `provider "aws"` block in `terraform/versions.tf` so Terraform routes S3 API requests to `http://localhost:4566/<bucket>`.

## 2. Checkov Static Analysis Triage & $0 FinOps Guardrails
- **Symptom:** Initial Checkov scan failed on `CKV2_AWS_10` (CloudTrail not integrated with CloudWatch Logs), `CKV_AWS_158` (CloudWatch Log Group not encrypted with a Customer-Managed KMS Key), and `CKV_AWS_356` / `CKV_AWS_111` (IAM `Resource: "*"` on SSM actions).
- **Root Cause:** CloudTrail lacked a CloudWatch Log Group, while KMS CMKs ($1/month/key) conflicted with the $0 FinOps guardrail and AWS SSM Session Manager control-plane APIs do not support resource-level ARN restrictions.
- **Resolution:** Remediated `CKV2_AWS_10` in `terraform/audit.tf` using a 7-day retention CloudWatch Log Group (within the 5 GB Always-Free tier), constrained the SSM IAM policy with an `aws:RequestedRegion` condition in `terraform/iam.tf`, and documented the FinOps exception for `CKV_AWS_158` in `.checkov.yaml`.

## 3. Break-Fix Security Gate Verification (`0.0.0.0/0` SSH & Wildcard IAM)
- **Symptom:** Intentionally introduced an inbound `0.0.0.0/0` port `22` Security Group rule in `terraform/vpc.tf` and an `Action: "*"` wildcard IAM policy in `terraform/iam.tf` on branch `test/insecure-pr`.
- **Root Cause:** Simulated a developer attempting to merge insecure network exposure and over-privileged IAM permissions.
- **Resolution:** Confirmed Checkov failed the CI/CD pipeline prior to `terraform plan`, removed the test branch (`test/insecure-pr`), and verified `main` remained clean.