locals {
  slug = "${var.student_id}-v${var.variant}"

  labels = {
    "org.bstu.course"     = "RSIOT"
    "org.bstu.variant"    = tostring(var.variant)
    "org.bstu.slug"       = local.slug
    "org.bstu.student.id" = var.student_id
  }

  # Параметры варианта; приложение читает часть ключей из этого же ConfigMap.
  params = {
    IAC_TOOL          = "opentofu"
    APP_NAME          = var.app_name
    APP_PORT          = tostring(var.app_port)
    APP_REPLICAS      = tostring(var.app_replicas)
    STU_ID            = var.student_id
    STU_VARIANT       = tostring(var.variant)
    ALERT_THRESHOLD_C = tostring(var.alert_threshold_c)
  }

  # Окружения приложения: основной стенд и стенд canary-развёртывания.
  environments = merge(
    { main = var.namespace },
    var.install_progressive_delivery ? { canary = "${var.namespace}-canary" } : {},
  )
}

module "stand" {
  source   = "./modules/stand"
  for_each = local.environments

  namespace      = each.value
  config_name    = "${var.app_name}-params"
  config_data    = merge(local.params, { APP_NAMESPACE = each.value })
  common_labels  = local.labels
  component_name = var.app_name
}
