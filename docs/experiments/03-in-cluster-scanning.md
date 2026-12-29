# 3. Scan inside the cluster

A scan at build time goes out of date as new CVEs are published. Trivy Operator
scans what is actually running, and does it again every 24 hours.

```sh
make local-up local-deploy local-reports
```

Results are ordinary Kubernetes objects:

```sh
export KUBECONFIG=.kube/local.yaml
kubectl -n scanlab get vulnerabilityreports,exposedsecretreports,configauditreports
kubectl -n scanlab describe vulnerabilityreport <name>
```

If a report is missing, look at the scan jobs with
`kubectl -n trivy-system get pods`. Each job downloads the vulnerability database
before it starts.

## Things to try

**Compare severities.** `make local-reports` adds the operator to the comparison.
It finds the same 493 CVEs as the Trivy CLI, but rates many of them differently:

| | Critical | High | Medium | Low | Other |
|---|---:|---:|---:|---:|---:|
| Trivy CLI | 11 | 113 | 224 | 107 | 38 |
| Trivy Operator | 11 | 59 | 66 | 59 | 298 |

All of the differences are CVEs that neither Debian nor NVD has rated. The CLI
still shows a severity for most of them, but the operator reports `UNKNOWN`. An
alert on `HIGH` in the cluster would miss 54 findings that the CLI calls high.

**Trigger a scan.** Deploy a new version with
`make build local-deploy local-reports TAG=v2`.

**Widen the scope.** Add `kube-system` to `scan_namespaces` in
`terraform/modules/cluster-addons/variables.tf`, then run `make local-up`.
