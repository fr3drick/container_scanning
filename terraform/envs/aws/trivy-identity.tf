# Trivy's scan jobs pull images from ECR themselves, so they need credentials.
# EKS Pod Identity gives only their service account read access to the lab's
# repositories, with no stored keys.

data "aws_iam_policy_document" "pod_identity_trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "trivy" {
  name_prefix        = "${var.name}-trivy-"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_trust.json
}

resource "aws_iam_role_policy" "trivy_ecr_pull" {
  name   = "ecr-pull"
  role   = aws_iam_role.trivy.id
  policy = module.ecr.pull_policy_json
}

resource "aws_eks_pod_identity_association" "trivy" {
  cluster_name    = module.eks.cluster_name
  namespace       = "trivy-system"
  service_account = "trivy-operator"
  role_arn        = aws_iam_role.trivy.arn
}
