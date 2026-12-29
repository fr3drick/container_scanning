variable "name" {
  description = "Name of the cluster."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes minor version."
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Private subnets for nodes and control plane interfaces."
  type        = list(string)
}

variable "api_allowed_cidrs" {
  description = "IPv4 ranges allowed to reach the public Kubernetes API endpoint."
  type        = list(string)
}

variable "node_ami_type" {
  description = "EKS AMI type. Its architecture must match the instance types."
  type        = string
}

variable "node_instance_types" {
  type = list(string)
}

variable "node_count" {
  type = number
}
