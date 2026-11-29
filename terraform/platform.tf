# Платформа стенда. Версии чартов закреплены: повторный apply даёт тот же результат.

resource "helm_release" "argocd" {
  count = var.install_argocd ? 1 : 0

  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.20.0" # Argo CD v3.6.3
  namespace        = "argocd"
  create_namespace = true
  timeout          = 600

  values = [yamlencode({
    global = {
      additionalLabels = local.labels
    }
    configs = {
      cm = {
        # Период сверки с git: на локальном стенде webhook недоступен, поэтому опрос ускорен.
        "timeout.reconciliation"        = "30s"
        "timeout.reconciliation.jitter" = "0s"
      }
    }
    # Единый вход и уведомления на стенде не используются.
    dex           = { enabled = false }
    notifications = { enabled = false }
  })]
}

resource "helm_release" "argo_rollouts" {
  count = var.install_progressive_delivery ? 1 : 0

  name             = "argo-rollouts"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-rollouts"
  version          = "2.43.12" # Argo Rollouts v1.10.2
  namespace        = "argo-rollouts"
  create_namespace = true
  timeout          = 600
}

# Контроллер входящего трафика делит запросы между стабильной и canary-версиями по весу.
resource "helm_release" "ingress_nginx" {
  count = var.install_progressive_delivery ? 1 : 0

  name             = "ingress-nginx"
  repository       = "https://kubernetes.github.io/ingress-nginx"
  chart            = "ingress-nginx"
  version          = "4.15.1"
  namespace        = "ingress-nginx"
  create_namespace = true
  timeout          = 600

  values = [yamlencode({
    controller = {
      service = {
        type      = "NodePort"
        nodePorts = { http = 30080 }
      }
      admissionWebhooks = { enabled = false }
      # В kind нет внешнего балансировщика: адрес в статусе Ingress задаётся явно,
      # иначе Argo CD оставляет ресурс Ingress в состоянии Progressing.
      publishService = { enabled = false }
      extraArgs      = { "publish-status-address" = "127.0.0.1" }
    }
  })]
}
