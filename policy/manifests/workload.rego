# Правила для манифестов, за которыми следит Argo CD (Deployment, Rollout, Service).
package main

import rego.v1

required_labels := {"org.bstu.course", "org.bstu.variant", "org.bstu.slug"}

is_workload if input.kind in {"Deployment", "Rollout"}

containers contains c if {
	is_workload
	some c in input.spec.template.spec.containers
}

id := sprintf("%s/%s", [input.kind, input.metadata.name])

# Изменяемые теги (latest, main) запрещены: по тегу должен однозначно находиться коммит.
deny contains msg if {
	some c in containers
	not regex.match(`^ghcr\.io/pppnasti/rules:[0-9a-f]{40}$`, c.image)
	msg := sprintf("%s: образ %q запрещён, нужен ghcr.io/pppnasti/rules с тегом SHA коммита (40 знаков)", [id, c.image])
}

deny contains msg if {
	some c in containers
	some kind in ["requests", "limits"]
	some name in ["cpu", "memory"]
	not c.resources[kind][name]
	msg := sprintf("%s: у контейнера %q не задано resources.%s.%s", [id, c.name, kind, name])
}

deny contains msg if {
	some c in containers
	some probe in ["readinessProbe", "livenessProbe"]
	not c[probe]
	msg := sprintf("%s: у контейнера %q нет %s", [id, c.name, probe])
}

deny contains msg if {
	is_workload
	not input.spec.template.spec.securityContext.runAsNonRoot == true
	msg := sprintf("%s: требуется securityContext.runAsNonRoot: true", [id])
}

deny contains msg if {
	some c in containers
	not c.securityContext.allowPrivilegeEscalation == false
	msg := sprintf("%s: у контейнера %q не запрещено повышение привилегий", [id, c.name])
}

deny contains msg if {
	some c in containers
	not c.securityContext.readOnlyRootFilesystem == true
	msg := sprintf("%s: у контейнера %q корневая файловая система доступна на запись", [id, c.name])
}

deny contains msg if {
	is_workload
	input.spec.replicas < 2
	msg := sprintf("%s: меньше двух реплик, обновление без простоя не гарантируется", [id])
}

deny contains msg if {
	some label in required_labels
	not input.metadata.labels[label]
	msg := sprintf("%s: нет метки %s", [id, label])
}

deny contains msg if {
	is_workload
	some label in required_labels
	not input.spec.template.metadata.labels[label]
	msg := sprintf("%s: у шаблона пода нет метки %s", [id, label])
}

deny contains msg if {
	input.kind == "Service"
	object.get(input.spec, "type", "ClusterIP") != "ClusterIP"
	msg := sprintf("%s: разрешён только тип ClusterIP, внешний доступ выполняется через Ingress", [id])
}

deny contains msg if {
	input.kind == "Service"
	some port in input.spec.ports
	port.port != 8120
	msg := sprintf("%s: порт %d не совпадает с портом приложения 8120", [id, port.port])
}
