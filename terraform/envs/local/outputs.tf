output "kubeconfig" {
  description = "Path to the lab's kubeconfig."
  value       = kind_cluster.this.kubeconfig_path
}

output "push_registry" {
  description = "Registry address from your machine."
  value       = "localhost:${var.registry_port}"
}
