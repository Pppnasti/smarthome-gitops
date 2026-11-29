resource "kubernetes_namespace" "this" {
  metadata {
    name   = var.namespace
    labels = var.common_labels
  }
}

resource "kubernetes_config_map" "params" {
  metadata {
    name      = var.config_name
    namespace = kubernetes_namespace.this.metadata[0].name
    labels    = merge(var.common_labels, { app = var.component_name })
  }

  data = var.config_data
}
