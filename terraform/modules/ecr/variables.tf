variable "repositories" {
  description = "Repository names to create."
  type        = list(string)
}

variable "enable_enhanced_scanning" {
  description = <<-EOT
    Use Amazon Inspector enhanced scanning. This changes the scanning settings
    of the whole registry (account and region), costs money per image, and
    disables Inspector's ECR scanning again on destroy. Leave it off if anything
    else in the account relies on ECR scanning.
  EOT
  type        = bool
  default     = false
}
