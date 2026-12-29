variable "trivy_operator_chart_version" {
  description = "Trivy Operator Helm chart version."
  type        = string
  default     = "0.39.0"
}

variable "trivy_operator_image_tag" {
  description = "Trivy Operator image tag and digest. Must match the chart's appVersion."
  type        = string
  default     = "0.37.0@sha256:4dfe61ed257069e865b695f4bf9b7a03c858507aa14a281358902c7716048a46"
}

variable "trivy_image_tag" {
  description = "Trivy image tag and digest used by scan jobs. Keep in step with scripts/versions.env."
  type        = string
  default     = "0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36"
}

variable "kyverno_chart_version" {
  description = "Kyverno Helm chart version."
  type        = string
  default     = "3.10.0"
}

variable "scan_namespaces" {
  description = "Namespaces Trivy Operator scans."
  type        = list(string)
  default     = ["scanlab"]
}

variable "scan_concurrency" {
  description = "Maximum number of scan jobs running at once."
  type        = number
  default     = 2
}

variable "http_registries" {
  description = "Registries to reach over plain HTTP, keyed by an arbitrary name. Local lab only."
  type        = map(string)
  default     = {}
}
