output "cluster_name" {
  value = module.eks.cluster_name
}

output "region" {
  value = var.region
}

output "registry" {
  description = "ECR registry hostname."
  value       = module.ecr.registry
}

output "image_platform" {
  description = "Platform the images must be built for."
  value       = strcontains(var.node_ami_type, "ARM") ? "linux/arm64" : "linux/amd64"
}
