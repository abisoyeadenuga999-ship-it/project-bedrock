# Project Bedrock — Online Boutique on Amazon EKS

Production deployment of Google Online Boutique (`v0.10.7`) on Amazon EKS `1.37` (`us-east-1`), backed by Amazon ElastiCache for Redis, Amazon ECR, AWS Load Balancer Controller (EKS Pod Identity), kube-prometheus-stack monitoring, and keyless GitHub Actions OIDC CI/CD.

## Architecture

![Project Bedrock Architecture](architecture.png)

Shoppers connect over HTTP `:80` through an internet-facing ALB (`boutique-ingress`) in the public subnets (`10.0.1.0/24`, `10.0.2.0/24`) of `project-bedrock-vpc` (`10.0.0.0/16`) across `us-east-1a` and `us-east-1b`. The ALB forwards traffic directly to `frontend` pod IPs on the 3-node `bedrock-nodes` (`t3.medium`, AL2023) group in the private subnets (`10.0.11.0/24`, `10.0.12.0/24`), using a single NAT Gateway in `us-east-1a` for outbound access. `cartservice` persists carts in `bedrock-cart-redis` (`cache.t4g.micro`, TCP `:6379`) via AWS Secrets Manager (`project-bedrock/cart-redis`).

## Prerequisites

- Git, Docker Desktop (`buildx`, 4 CPUs, 4.4+ GiB RAM, 20+ GB disk)
- Terraform `>= 1.11`, AWS CLI v2, `kubectl`, Helm 3, and `jq`
- IAM admin credentials (MFA on root) and S3 bucket `bedrock-tfstate-bar0133`

## Rehearsal on the AWS Emulator

1. Build and start the `aws-emulator` Docker container on `https://127.0.0.1:9297` mounting `~/.aws/emulator`.
2. Unset real AWS credentials and export `AWS_ENDPOINT_URL=https://127.0.0.1:9297` plus the emulator CA bundle and credentials path.
3. Add git-ignored `terraform/emulator_override.tf` setting `backend "local" { path = "emulator.tfstate" }`.
4. Run `TF_DATA_DIR=.terraform-emulator terraform init`, then `apply` and `plan` with `-var-file=emulator.tfvars`, saving `evidence/emulator-apply.txt` and `evidence/emulator-replan.txt`.

## Deploy

1. Create `bedrock-tfstate-bar0133` in `us-east-1` (versioning + Block Public Access), then run `terraform init` and `terraform apply` in `terraform/`.
2. Run `aws eks update-kubeconfig --name project-bedrock-cluster --region us-east-1` and install `eks/aws-load-balancer-controller` in `kube-system`.
3. Build and push all 11 `linux/amd64` images to `project-bedrock/<service>` tagged with the 40-char Git SHA.
4. Fetch `project-bedrock/cart-redis` from Secrets Manager, install `onlineboutique` via Helm with `helm/values-eks.yaml`, apply `k8s/ingress.yaml`, and install `kube-prometheus-stack` (`kps`) in `monitoring` with `monitoring/kps-values.yaml`.

## Pipeline

GitHub Actions uses OIDC (`token.actions.githubusercontent.com`) to assume `arn:aws:iam::334298573726:role/bedrock-github-actions` with zero stored AWS keys:

- `terraform.yml`: Runs `fmt -check`, `validate`, and `plan` on PRs under `terraform/**` (posting `### Terraform plan`), and runs `terraform apply -auto-approve` on `main` behind the `production` environment approval gate.
- `deploy.yml`: Builds all 11 `linux/amd64` images in parallel tagged with `${{ github.sha }}`, upgrades `onlineboutique` via Helm, applies `k8s/ingress.yaml`, and verifies `http://$ALB/_healthz` returns `200`.

## Teardown

Run steps 1 to 3 at the end of every work session (and step 4 only after final grades are published):

1. `kubectl delete -f k8s/ingress.yaml`, then wait until the ALB is gone from the EC2 console.
2. `helm uninstall kps -n monitoring`, `helm uninstall onlineboutique -n online-boutique` and `helm uninstall aws-load-balancer-controller -n kube-system`.
3. `terraform destroy`.
4. Delete the access key of `bedrock-dev-view` if Terraform did not, then empty and delete the state bucket.

---

*this page was created by me(BISOYE)*
