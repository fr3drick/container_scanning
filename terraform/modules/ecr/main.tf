resource "aws_ecr_repository" "this" {
  for_each = toset(var.repositories)

  name                 = each.value
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true # lab only: lets destroy remove repositories that hold images

  # Basic scanning: OS packages only. See enable_enhanced_scanning for more.
  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }
}

resource "aws_ecr_lifecycle_policy" "this" {
  for_each   = aws_ecr_repository.this
  repository = each.value.name

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Keep the ten most recent images"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 10
      }
      action = { type = "expire" }
    }]
  })
}

# Enhanced scanning (Amazon Inspector) also covers language packages.
# Both resources below are ACCOUNT-WIDE for the region, hence opt-in.
resource "aws_inspector2_enabler" "ecr" {
  count = var.enable_enhanced_scanning ? 1 : 0

  account_ids    = [data.aws_caller_identity.current.account_id]
  resource_types = ["ECR"]
}

resource "aws_ecr_registry_scanning_configuration" "enhanced" {
  count = var.enable_enhanced_scanning ? 1 : 0

  scan_type = "ENHANCED"

  dynamic "rule" {
    for_each = toset(var.repositories)
    content {
      scan_frequency = "SCAN_ON_PUSH"
      repository_filter {
        filter      = rule.value
        filter_type = "WILDCARD"
      }
    }
  }

  depends_on = [aws_inspector2_enabler.ecr]
}

data "aws_caller_identity" "current" {}

# Read-only pull access to just these repositories.
data "aws_iam_policy_document" "pull" {
  statement {
    sid       = "Login"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # this action does not support resource-level permissions
  }

  statement {
    sid = "Pull"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]
    resources = [for repo in aws_ecr_repository.this : repo.arn]
  }
}
