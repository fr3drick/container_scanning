# 2. Scan configuration

An image with no CVEs can still be deployed dangerously. Trivy also checks
Dockerfiles, Kubernetes manifests and Terraform:

```sh
make scan-config   # report everything, including the planted problems
make gate-config   # pass/fail, leaving out the parts that are bad on purpose
```

## Things to try

**Compare the two deployments.** Look at the findings for
`k8s/base/vulnerable-app.yaml`, then see how `k8s/base/hardened-app.yaml` avoids
each one.

**Break the Terraform.** In `terraform/modules/ecr/main.tf`, change `IMMUTABLE` to
`MUTABLE` and run `make gate-config`.

**Read the exceptions.** `.trivyignore.yaml` accepts three findings on the EKS
setup, each with a reason. Delete an entry to see the finding, and decide whether
you agree with the reason.
