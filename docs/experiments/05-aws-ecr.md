# 5. Scan with ECR on AWS

Follow the AWS quick start in the README, then run:

```sh
make scan aws-findings
```

ECR scans each image when it is pushed. This adds an `ECR` row to the comparison.

## Things to try

**See what basic scanning misses.** ECR's default scan covers operating system
packages only. The vulnerable app also has outdated Python packages. Check whether
any of those CVEs appear in `reports/vulnerable/ecr.json`:

```sh
jq -r '.Results[] | select(.Class == "lang-pkgs") | .Vulnerabilities[]
  | "\(.VulnerabilityID) \(.PkgName)"' reports/vulnerable/trivy.json | sort -u
```

**Switch to enhanced scanning.** This uses Amazon Inspector, which also covers
language packages. Set `enable_enhanced_scanning = true` in `terraform.tfvars`, run
`make aws-up`, and push with a new `TAG`.

> [!CAUTION]
> Enhanced scanning is a setting for the whole registry (your account in that
> region), not just this lab. It is charged per image, and `make aws-down` turns
> it off again. Do not use it in an account where something else relies on ECR
> scanning.

**Run the same cluster checks.** `make aws-reports` and `make aws-admission` run
the steps from experiments 3 and 4 on EKS, with the same policies.

## Clean up

```sh
make aws-down
```

Then check that nothing is left. This should return an empty list, although
deleted resources can stay in the results for a while:

```sh
aws resourcegroupstaggingapi get-resources --region eu-west-1 \
  --tag-filters Key=Project,Values=scanlab --query 'ResourceTagMappingList[].ResourceARN'
```
