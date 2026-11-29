output "namespace" {
  value = kubernetes_namespace.this.metadata[0].name
}

output "config_map" {
  value = kubernetes_config_map.params.metadata[0].name
}
