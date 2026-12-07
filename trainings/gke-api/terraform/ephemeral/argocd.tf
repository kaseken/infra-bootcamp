# Bootstrap: install Argo CD and register one root Application. From then on,
# Argo CD pulls everything in var.gitops_path from Git and applies it.

resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.18.2"
  wait             = true

  values = [yamlencode({
    # Not exposed outside the cluster.
    server = { service = { type = "ClusterIP" } }
    # Features not used here.
    dex           = { enabled = false }
    notifications = { enabled = false }
  })]

  depends_on = [google_container_node_pool.main]
}

resource "helm_release" "root_app" {
  name       = "root-app"
  namespace  = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = "2.0.8"

  values = [yamlencode({
    applications = {
      api = {
        namespace = "argocd"
        project   = "default"
        # Deleting the Application deletes everything it manages (including
        # the Gateway, and with it the load balancer). `make down` relies on it.
        finalizers = ["resources-finalizer.argocd.argoproj.io"]
        source = {
          repoURL        = var.gitops_repo_url
          targetRevision = var.gitops_revision
          path           = var.gitops_path
        }
        destination = {
          server    = "https://kubernetes.default.svc"
          namespace = "api"
        }
        syncPolicy = {
          automated   = { prune = true, selfHeal = true }
          syncOptions = ["CreateNamespace=true"]
        }
      }
    }
  })]

  depends_on = [helm_release.argocd, helm_release.application_bootstrap]
}
