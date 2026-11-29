output "namespace" {
  description = "Namespace приложения."
  value       = module.stand["main"].namespace
}

output "namespaces" {
  description = "Namespace всех окружений приложения."
  value       = { for key, env in module.stand : key => env.namespace }
}

output "config_map" {
  description = "ConfigMap с параметрами варианта."
  value       = module.stand["main"].config_map
}

output "slug" {
  value = local.slug
}
