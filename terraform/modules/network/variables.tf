variable "name" {
  description = "Name of the VPC."
  type        = string
}

variable "cidr" {
  description = "IPv4 range of the VPC. Must be a /16."
  type        = string
  default     = "10.42.0.0/16"
}
