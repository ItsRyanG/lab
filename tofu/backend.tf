# State is stored as a Secret in the k3s cluster, so it never touches git and
# the runner pods (which are ephemeral) can share it. The runner authenticates
# with its ServiceAccount (KUBE_IN_CLUSTER_CONFIG=true); from a workstation,
# point KUBE_CONFIG_PATH at a kubeconfig instead.
terraform {
  backend "kubernetes" {
    secret_suffix = "proxmox"
    namespace     = "tofu-state"
  }
}
