module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.31.0"

  name               = var.name
  kubernetes_version = var.kubernetes_version
  vpc_id             = var.vpc_id
  subnet_ids         = var.subnet_ids

  endpoint_public_access       = true
  endpoint_public_access_cidrs = var.api_allowed_cidrs

  # Whoever runs Terraform becomes cluster admin.
  enable_cluster_creator_admin_permissions = true

  # Never drift into extended support, which costs more per hour.
  upgrade_policy = { support_type = "STANDARD" }

  # EKS already encrypts API data with an AWS-owned key. Skipping a customer
  # managed key means destroy leaves nothing pending deletion.
  create_kms_key    = false
  encryption_config = null

  enabled_log_types                      = ["audit"]
  cloudwatch_log_group_retention_in_days = 7

  addons = {
    vpc-cni = {
      before_compute = true
      # Without this, EKS accepts NetworkPolicies but does not enforce them.
      configuration_values = jsonencode({ enableNetworkPolicy = "true" })
    }
    eks-pod-identity-agent = { before_compute = true }
    kube-proxy             = {}
    coredns                = {}
  }

  eks_managed_node_groups = {
    lab = {
      ami_type       = var.node_ami_type
      instance_types = var.node_instance_types
      capacity_type  = "ON_DEMAND"
      min_size       = 1
      max_size       = 3
      desired_size   = var.node_count
    }
  }
}
