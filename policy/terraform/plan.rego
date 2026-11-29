# Правила для плана OpenTofu в формате JSON (tofu show -json).
package main

import rego.v1

required_labels := {"org.bstu.course", "org.bstu.variant", "org.bstu.slug"}

changed contains rc if {
	some rc in input.resource_changes
	rc.change.actions != ["no-op"]
}

# Удаление namespace уничтожает все объекты в нём, в том числе развёрнутые Argo CD.
deny contains msg if {
	some rc in changed
	rc.type == "kubernetes_namespace"
	"delete" in rc.change.actions
	msg := sprintf("%s: план удаляет или пересоздаёт namespace", [rc.address])
}

deny contains msg if {
	some rc in changed
	rc.type == "kubernetes_namespace"
	rc.change.after != null
	some label in required_labels
	not rc.change.after.metadata[0].labels[label]
	msg := sprintf("%s: у namespace нет метки %s", [rc.address, label])
}

deny contains msg if {
	some rc in changed
	rc.type == "kubernetes_namespace"
	rc.change.after != null
	not startswith(rc.change.after.metadata[0].name, "gitops40")
	msg := sprintf("%s: namespace вне стенда варианта 40", [rc.address])
}

# ConfigMap не предназначен для секретов: значения видны всем, кто читает namespace и план.
deny contains msg if {
	some rc in changed
	rc.type == "kubernetes_config_map"
	some key, _ in rc.change.after.data
	regex.match(`(?i)(password|passwd|secret|token|private_key)`, key)
	msg := sprintf("%s: ключ %q похож на секрет", [rc.address, key])
}

# Чарт без закреплённой версии делает повторный apply невоспроизводимым.
deny contains msg if {
	some rc in changed
	rc.type == "helm_release"
	rc.change.after != null
	object.get(rc.change.after, "version", "") in {"", null}
	msg := sprintf("%s: не закреплена версия чарта", [rc.address])
}
