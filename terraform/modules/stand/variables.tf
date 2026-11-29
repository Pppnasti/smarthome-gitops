variable "namespace" {
  description = "Имя создаваемого namespace."
  type        = string
}

variable "config_name" {
  description = "Имя ConfigMap с параметрами варианта."
  type        = string
}

variable "config_data" {
  description = "Параметры варианта (секретов не содержат)."
  type        = map(string)
}

variable "common_labels" {
  description = "Метки org.bstu.* для всех объектов."
  type        = map(string)
}

variable "component_name" {
  description = "Значение метки app."
  type        = string
}
