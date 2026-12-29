# In-cluster scanning (Trivy Operator) and admission control (Kyverno).
# Used unchanged by both the local and AWS environments.

resource "helm_release" "trivy_operator" {
  name             = "trivy-operator"
  namespace        = "trivy-system"
  create_namespace = true
  repository       = "https://aquasecurity.github.io/helm-charts/"
  chart            = "trivy-operator"
  version          = var.trivy_operator_chart_version
  timeout          = 600

  values = [yamlencode({
    # Scan only the lab's workloads, to keep the results readable.
    targetNamespaces = join(",", var.scan_namespaces)

    # Pinned by digest, for the reason given in scripts/versions.env.
    image = { tag = var.trivy_operator_image_tag }

    operator = {
      scanJobsConcurrentLimit = var.scan_concurrency
      # Each scan job downloads the vulnerability database first.
      scanJobTimeout = "10m"
      # Node and CIS benchmark scans need privileged collectors; off for the lab.
      infraAssessmentScannerEnabled = false
      clusterComplianceEnabled      = false
    }

    trivy = {
      image            = { tag = var.trivy_image_tag }
      nonSslRegistries = var.http_registries
      resources = {
        requests = { cpu = "100m", memory = "256M" }
        limits   = { cpu = "1", memory = "1Gi" }
      }
    }
  })]
}

resource "helm_release" "kyverno" {
  name             = "kyverno"
  namespace        = "kyverno"
  create_namespace = true
  repository       = "https://kyverno.github.io/kyverno/"
  chart            = "kyverno"
  version          = var.kyverno_chart_version
  timeout          = 600

  # One replica each is fine for a lab. Production needs three admission replicas.
  values = [yamlencode({
    admissionController  = { replicas = 1 }
    backgroundController = { replicas = 1 }
    cleanupController    = { replicas = 1 }
    reportsController    = { replicas = 1 }
  })]
}
