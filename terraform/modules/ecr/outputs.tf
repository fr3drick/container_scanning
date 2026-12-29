output "registry" {
  description = "Registry hostname."
  value       = split("/", values(aws_ecr_repository.this)[0].repository_url)[0]
}

output "pull_policy_json" {
  description = "IAM policy granting read-only pull access to these repositories."
  value       = data.aws_iam_policy_document.pull.json
}
