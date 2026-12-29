module "ecr" {
  source = "../../modules/ecr"

  repositories             = ["scanlab/vulnerable-app", "scanlab/hardened-app"]
  enable_enhanced_scanning = var.enable_enhanced_scanning
}

module "network" {
  source = "../../modules/network"

  name = var.name
}

module "eks" {
  source = "../../modules/eks"

  name                = var.name
  kubernetes_version  = var.kubernetes_version
  vpc_id              = module.network.vpc_id
  subnet_ids          = module.network.private_subnet_ids
  api_allowed_cidrs   = var.api_allowed_cidrs
  node_ami_type       = var.node_ami_type
  node_instance_types = var.node_instance_types
  node_count          = var.node_count
}

module "addons" {
  source = "../../modules/cluster-addons"

  # The identity must exist first: credentials are injected at pod creation.
  depends_on = [module.eks, aws_eks_pod_identity_association.trivy]
}
