# Automated GitOps Platform & Zero-Orphan Infrastructure Pipeline on AWS EKS

An end-to-end Infrastructure as Code (IaC) and GitOps automation platform on AWS built with modular Terraform, GitHub Actions, Helm, and Argo CD. It provisions a custom VPC and Amazon EKS cluster via one-click workflows (`workflow_dispatch`), automates Docker image builds and GitOps image tag rollouts, and executes a dependency-safe teardown that prevents orphaned cloud resources such as Application Load Balancers (ALBs) and ENIs.

---

## Architecture Overview

```text
[GitHub Actions: Cluster Setup]
        │
        ├── 1. infrastructure/  ──► VPC, Subnets, Route Tables, NAT Gateways
        ├── 2. cluster/         ──► Amazon EKS Control Plane, Private Node Group, VPC CNI, IRSA
        └── 3. resources/       ──► Helm & K8s Manifests (AWS Load Balancer Controller, Argo CD, App)

[GitHub Actions: App CI/CD (on `src/` change)]
        │
        ├── Build & push Docker image ──► Docker Hub
        └── Update Helm chart tag in Git ──► Argo CD detects change & syncs EKS cluster

[GitHub Actions: Teardown / Destroy]
        │
        ├── Trigger Argo CD foreground cascading finalizers & clean up Ingress/resources
        ├── Poll AWS ELBv2 tags (`elbv2.k8s.aws/cluster`) until ALBs/ENIs are removed
        └── Run `terraform destroy` cleanly with zero orphaned resources