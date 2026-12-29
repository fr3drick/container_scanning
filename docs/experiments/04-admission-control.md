# 4. Block workloads at admission

Scanning tells you about a problem. Admission control stops it being deployed.
Kyverno checks three policies:

| Policy | Requires |
|---|---|
| `disallow-latest-tag` | A digest, or a tag other than `latest` |
| `restrict-registries` | Images from the lab registry |
| `require-secure-context` | Non-root, no privilege escalation, no capabilities, read-only filesystem |

Each policy is installed twice. The namespace label decides which one applies:

| Namespace | Label | Effect |
|---|---|---|
| `scanlab` | `scanlab.dev/policy: audit` | Violations are reported, so the vulnerable app can run |
| `scanlab-enforced` | `scanlab.dev/policy: enforce` | Violations are blocked |

```sh
make local-admission
```

This sends each file in `k8s/admission-tests/` to the cluster as a dry run, and
checks that the right policy blocked it.

## Things to try

**Get blocked yourself.**

```sh
KUBECONFIG=.kube/local.yaml kubectl -n scanlab-enforced run test --image=nginx
```

**Preview enforcement.** `make local-reports` lists the policy results for
`scanlab`. Anything marked `fail` would be blocked if you enforced the policies
there, which is how you would introduce a policy on a real cluster.

**Add a policy.** Require CPU and memory limits: add a file to `k8s/policies/base`,
list it in the `kustomization.yaml` there, and add a test that names it on the
`# expect:` line.

**Notice what is missing.** None of these policies looks at vulnerabilities, so a
well-configured image full of CVEs would be admitted. One way to close that gap is
to sign a scan result in CI and have Kyverno verify it with an
`ImageValidatingPolicy`.
