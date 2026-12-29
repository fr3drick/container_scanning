# Offline checks: providers are mocked, so no AWS account is needed.
# They cover this configuration's logic, not whether AWS accepts it.

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-1a", "eu-west-1b", "eu-west-1c"] }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws", dns_suffix = "amazonaws.com" }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111122223333", arn = "arn:aws:iam::111122223333:user/test" }
  }
  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::111122223333:user/test" }
  }
}

mock_provider "helm" {}

variables {
  api_allowed_cidrs = ["203.0.113.7/32"]
}

run "defaults" {
  command = plan

  assert {
    condition     = output.image_platform == "linux/arm64"
    error_message = "Default nodes are Graviton, so images must be linux/arm64."
  }
}

run "x86_nodes_need_amd64_images" {
  command = plan

  variables {
    node_ami_type       = "AL2023_x86_64_STANDARD"
    node_instance_types = ["t3.medium"]
  }

  assert {
    condition     = output.image_platform == "linux/amd64"
    error_message = "x86 nodes need linux/amd64 images."
  }
}

run "rejects_api_open_to_the_internet" {
  command = plan

  variables {
    api_allowed_cidrs = ["0.0.0.0/0"]
  }

  expect_failures = [var.api_allowed_cidrs]
}

run "rejects_invalid_cidr" {
  command = plan

  variables {
    api_allowed_cidrs = ["203.0.113.7"]
  }

  expect_failures = [var.api_allowed_cidrs]
}
