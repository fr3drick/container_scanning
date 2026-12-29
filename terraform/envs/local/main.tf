locals {
  name          = "scanlab"
  registry_name = "scanlab-registry"
  registry_host = "${local.registry_name}:5000"
}

# Tell containerd that the lab registry speaks plain HTTP.
resource "local_file" "registry_hosts" {
  filename = "${path.module}/.generated/certs.d/${local.registry_host}/hosts.toml"
  content  = <<-EOT
    server = "http://${local.registry_host}"

    [host."http://${local.registry_host}"]
      capabilities = ["pull", "resolve"]
  EOT
}

resource "kind_cluster" "this" {
  name            = local.name
  node_image      = var.node_image
  wait_for_ready  = true
  kubeconfig_path = abspath("${path.module}/../../../.kube/local.yaml")

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"

      extra_mounts {
        host_path      = abspath("${path.module}/.generated/certs.d")
        container_path = "/etc/containerd/certs.d"
        read_only      = true
      }
    }
  }

  depends_on = [local_file.registry_hosts]
}

resource "docker_image" "registry" {
  name         = var.registry_image
  keep_locally = true
}

# Joins kind's network, so nodes and scan jobs can reach it by container name.
resource "docker_container" "registry" {
  name    = local.registry_name
  image   = docker_image.registry.image_id
  restart = "unless-stopped"

  # Loopback only: the registry has no authentication.
  ports {
    internal = 5000
    external = var.registry_port
    ip       = "127.0.0.1"
  }

  networks_advanced {
    name = "kind"
  }

  depends_on = [kind_cluster.this]
}

module "addons" {
  source = "../../modules/cluster-addons"

  http_registries = { lab = local.registry_host }

  depends_on = [docker_container.registry]
}
