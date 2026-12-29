# Container scanning lab

A place to experiment with container vulnerability scanning, first on your own
machine and then on AWS. Two images contain the same small web app: one is
vulnerable on purpose, the other is hardened. Both go through the same stages in
each environment, so you can compare what each scanner finds and misses.

| Stage | Local | AWS |
|---|---|---|
| Registry | Registry container | ECR |
| Image scan | Trivy, Grype, Syft (SBOM) | The same, plus ECR scanning |
| Configuration scan | Trivy on Dockerfiles, Kubernetes and Terraform | The same |
| Cluster | kind | EKS |
| In-cluster scan | Trivy Operator | The same |
| Admission control | Kyverno | The same |

> [!WARNING]
> `apps/vulnerable` has real, known vulnerabilities. Never expose it to a
> network you do not control. The manifests keep it on a ClusterIP service behind
> a network policy.

## Quick start: local

You need Docker (running, with about 8 GB of memory), Terraform 1.11 or later,
kubectl, jq and Python 3. The scanners run in containers, so there is nothing
else to install.

```sh
make build            # build both images
make scan             # scan them and compare the results

make local-up         # create the cluster, registry, Trivy Operator and Kyverno
make local-deploy     # push the images, deploy policies and apps
make local-reports    # collect in-cluster results
make local-admission  # see which workloads Kyverno blocks

make local-down       # delete the cluster and registry
```

Run `make` for every target. Results are written to `reports/`. Vulnerability
databases are cached in `.cache/`, which takes several GB; `make clean` removes it.

## Quick start: AWS

> [!IMPORTANT]
> This costs roughly $0.20 to $0.25 an hour while it is running (EKS control
> plane, two t4g.medium nodes and a NAT gateway). Check current prices for your
> region, and run `make aws-down` after each session.

You also need the AWS CLI, signed in to an account where you can create VPC, EKS,
ECR and IAM resources.

```sh
cp terraform/envs/aws/terraform.tfvars.example terraform/envs/aws/terraform.tfvars
# edit it: set api_allowed_cidrs to your own IP address

make aws-plan
make aws-up           # asks for confirmation
make build PLATFORM=linux/arm64   # nodes are Graviton; needed on x86 machines
make aws-deploy
make aws-findings     # ECR scan results, added to the comparison
make aws-reports
make aws-down         # asks for confirmation
```

ECR tags are immutable. To push a changed image, use a new tag for every step:
`make build aws-deploy aws-findings TAG=v2`.

Terraform state is stored on your machine. If you lose
`terraform/envs/aws/terraform.tfstate`, `make aws-down` can no longer find what
to delete.

## Experiments

1. [Scan images and compare scanners](docs/experiments/01-image-scanning.md)
2. [Scan configuration](docs/experiments/02-config-scanning.md)
3. [Scan inside the cluster](docs/experiments/03-in-cluster-scanning.md)
4. [Block workloads at admission](docs/experiments/04-admission-control.md)
5. [Scan with ECR on AWS](docs/experiments/05-aws-ecr.md)

## Layout

```
apps/                   app.py, plus a vulnerable and a hardened Dockerfile
k8s/base, overlays      the apps, with small local and AWS differences
k8s/policies            Kyverno policies, in audit and enforce versions
k8s/admission-tests     workloads that should be admitted or blocked
terraform/envs          local (kind) and aws (EKS) environments
terraform/modules       ecr, network, eks, and cluster-addons (used by both)
scripts/                what the make targets run; versions.env pins the scanners
```

## Design notes

- **Scanners are treated as untrusted.** Trivy 0.69.4 was a malicious release
  ([GHSA-69fq-xp46-6x23](https://github.com/aquasecurity/trivy/security/advisories/GHSA-69fq-xp46-6x23)).
  Scanners are pinned by digest, and they read an exported image archive instead
  of being given the Docker socket. Use `SCANNER=local` to run your own binaries.
- **Your kubeconfig is left alone.** The lab uses its own files in `.kube/`:
  `KUBECONFIG=.kube/local.yaml kubectl get pods -n scanlab`.
- **ECR access has no stored keys.** Trivy's scan jobs use EKS Pod Identity, with
  read access to the lab's two repositories only.

## Tests and CI

`make test` runs offline and needs no AWS account. AWS calls are mocked, so it
checks this project's logic, not whether AWS accepts the configuration.

The GitHub Actions workflow runs those tests, scans both images, uploads the
hardened image's results to the Security tab, and checks that the gate passes the
hardened image and fails the vulnerable one. New CVEs will eventually fail the
hardened image too; that is the signal to update its base image and packages.
