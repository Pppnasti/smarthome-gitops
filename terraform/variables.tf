variable "state_passphrase" {
  description = "Парольная фраза шифрования state и плана; передаётся переменной окружения TF_VAR_state_passphrase."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.state_passphrase) >= 16
    error_message = "Парольная фраза должна содержать не менее 16 символов."
  }
}

variable "kubeconfig_path" {
  description = "Путь к kubeconfig с контекстом стенда."
  type        = string
  default     = "~/.kube/config"
}

variable "kube_context" {
  description = "Контекст кластера kind; см. kubectl config current-context."
  type        = string
  default     = "kind-gitops-lab"
}

# Параметры варианта 40.
variable "variant" {
  description = "Номер варианта."
  type        = number
  default     = 40
}

variable "student_id" {
  description = "Номер студенческого билета."
  type        = string
  default     = "230247"
}

variable "app_name" {
  description = "Имя приложения (параметр app)."
  type        = string
  default     = "rules"
}

variable "namespace" {
  description = "Namespace приложения (параметр ns)."
  type        = string
  default     = "gitops40"
}

variable "app_port" {
  description = "Порт приложения (параметр port)."
  type        = number
  default     = 8120
}

variable "app_replicas" {
  description = "Число реплик (параметр replicas)."
  type        = number
  default     = 2
}

variable "alert_threshold_c" {
  description = "Порог температуры сервиса правил, градусы Цельсия."
  type        = number
  default     = 32
}

# Компоненты платформы. Отключение нужно, если компонент уже установлен другим способом.
variable "install_argocd" {
  description = "Установить Argo CD Helm-провайдером."
  type        = bool
  default     = true
}

variable "install_progressive_delivery" {
  description = "Установить Argo Rollouts, ingress-nginx и namespace для canary-развёртывания."
  type        = bool
  default     = true
}
