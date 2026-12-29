# Container scanning lab. Run "make" for a list of targets.
SHELL := /bin/bash
.DEFAULT_GOAL := help

# Overridable: make build TAG=v2 PLATFORM=linux/arm64
export TAG ?= v1
export PLATFORM
export SCANNER

# Terraform's Docker provider does not read Docker contexts, so pass the socket on.
export DOCKER_HOST ?= $(shell docker context inspect --format '{{.Endpoints.docker.Host}}' 2>/dev/null)

LOCAL := terraform -chdir=terraform/envs/local
AWS := terraform -chdir=terraform/envs/aws

##@ Images (no cluster needed)
.PHONY: build scan scan-any gate scan-config gate-config compare
build: ## Build both sample images
	@scripts/build.sh
scan: ## Scan both images with Trivy and Grype, write SBOMs, compare
	@scripts/scan-image.sh
scan-any: ## Scan any image: make scan-any IMAGE=nginx:1.29
	@scripts/scan-image.sh --any "$(IMAGE)"
gate: ## Pass/fail check for one image: make gate APP=vulnerable
	@scripts/gate.sh $(or $(APP),hardened)
scan-config: ## Scan Dockerfiles, Kubernetes manifests and Terraform
	@scripts/scan-config.sh
gate-config: ## Pass/fail check on configuration
	@scripts/scan-config.sh --gate
compare: ## Compare all results collected so far
	@python3 scripts/compare.py

##@ Local cluster (kind)
.PHONY: local-up local-deploy local-reports local-admission local-down
local-up: ## Create the cluster, registry, Trivy Operator and Kyverno
	@mkdir -p .kube
	@$(LOCAL) init -input=false
	@$(LOCAL) apply -auto-approve
local-deploy: ## Push the images and deploy policies and apps
	@scripts/push.sh local
	@scripts/deploy.sh local
local-reports: ## Collect in-cluster scan and policy results
	@scripts/cluster-reports.sh local
local-admission: ## Check which workloads Kyverno blocks
	@scripts/admission-test.sh local
local-down: ## Delete the local cluster and registry
	@$(LOCAL) destroy -auto-approve
	@rm -f .kube/local.yaml

##@ AWS (costs money while running)
.PHONY: aws-plan aws-up aws-deploy aws-findings aws-reports aws-admission aws-down
aws-plan: ## Show what would be created
	@$(AWS) init -input=false
	@$(AWS) plan
aws-up: ## Create ECR, VPC and EKS (asks for confirmation)
	@$(AWS) init -input=false
	@$(AWS) apply
	@mkdir -p .kube
	@aws eks update-kubeconfig --kubeconfig .kube/aws.yaml \
	  --name "$$($(AWS) output -raw cluster_name)" --region "$$($(AWS) output -raw region)"
aws-deploy: ## Push the images to ECR and deploy policies and apps
	@scripts/push.sh aws
	@scripts/deploy.sh aws
aws-findings: ## Download ECR scan results and compare
	@scripts/ecr-findings.sh
aws-reports: ## Collect in-cluster scan and policy results
	@scripts/cluster-reports.sh aws
aws-admission: ## Check which workloads Kyverno blocks
	@scripts/admission-test.sh aws
aws-down: ## Destroy everything on AWS (asks for confirmation)
	@$(AWS) destroy
	@rm -f .kube/aws.yaml

##@ Project
.PHONY: test clean help
test: ## Run the project's own tests (offline, no AWS account needed)
	@python3 -m unittest discover -s tests
	@terraform fmt -check -recursive terraform
	@$(LOCAL) init -backend=false -input=false >/dev/null && $(LOCAL) validate
	@$(AWS) init -backend=false -input=false >/dev/null && $(AWS) test
	@for dir in k8s/overlays/local k8s/overlays/aws k8s/policies; do \
	  kubectl kustomize $$dir >/dev/null && echo "rendered $$dir" || exit 1; done
clean: ## Delete reports, exported images and vulnerability databases
	@rm -rf reports .cache
help:
	@awk 'BEGIN {FS = ":.*## "} /^##@/ {printf "\n\033[1m%s\033[0m\n", substr($$0, 5)} \
	  /^[a-z-]+:.*## / {printf "  \033[36m%-17s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)
