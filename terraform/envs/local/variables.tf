variable "node_image" {
  description = "kind node image, pinned by digest. Keep the minor version in step with the AWS environment."
  type        = string
  default     = "kindest/node:v1.36.4@sha256:099e049362a1526b2db71494e1947aae99bd16290d7c895f2b7ea312e3cbfaed"
}

variable "registry_image" {
  description = "Image for the local registry, pinned by digest."
  type        = string
  default     = "public.ecr.aws/docker/library/registry:3@sha256:b16f50434f3fc0f545c4b340b166b0d80f229c027859729bff1407396d006586"
}

variable "registry_port" {
  description = "Host port for the local registry. scripts/lib.sh expects 5001 (macOS uses 5000 for AirPlay)."
  type        = number
  default     = 5001
}
