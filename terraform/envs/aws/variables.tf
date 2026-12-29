variable "api_allowed_cidrs" {
  description = "IPv4 ranges allowed to reach the Kubernetes API, e.g. [\"203.0.113.7/32\"]."
  type        = list(string)

  validation {
    condition = length(var.api_allowed_cidrs) > 0 && alltrue([
      for cidr in var.api_allowed_cidrs : can(cidrhost(cidr, 0)) && !endswith(cidr, "/0")
    ])
    error_message = "Provide at least one valid CIDR. Opening the API to the whole internet (/0) is not allowed."
  }
}

variable "name" {
  description = "Name for the cluster, VPC and tags."
  type        = string
  default     = "scanlab"
}

variable "region" {
  type    = string
  default = "eu-west-1"
}

variable "kubernetes_version" {
  description = "Kubernetes minor version. Keep in step with the local kind node image."
  type        = string
  default     = "1.36"
}

variable "node_ami_type" {
  description = "Use AL2023_x86_64_STANDARD with x86 instance types."
  type        = string
  default     = "AL2023_ARM_64_STANDARD"
}

variable "node_instance_types" {
  description = "Architecture must match node_ami_type and the images you push."
  type        = list(string)
  default     = ["t4g.medium"]
}

variable "node_count" {
  type    = number
  default = 2
}

variable "enable_enhanced_scanning" {
  description = "Switch ECR to Amazon Inspector scanning. Account-wide; read the ecr module's variable first."
  type        = bool
  default     = false
}
