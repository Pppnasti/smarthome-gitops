package main

import rego.v1

sha := "0123456789abcdef0123456789abcdef01234567"

labels := {"org.bstu.course": "RSIOT", "org.bstu.variant": "40", "org.bstu.slug": "230247-v40"}

good_container := {
	"name": "rules",
	"image": sprintf("ghcr.io/pppnasti/rules:%s", [sha]),
	"resources": {"requests": {"cpu": "50m", "memory": "96Mi"}, "limits": {"cpu": "250m", "memory": "192Mi"}},
	"readinessProbe": {},
	"livenessProbe": {},
	"securityContext": {"allowPrivilegeEscalation": false, "readOnlyRootFilesystem": true},
}

deployment(container, replicas) := {
	"kind": "Deployment",
	"metadata": {"name": "rules", "labels": labels},
	"spec": {
		"replicas": replicas,
		"template": {
			"metadata": {"labels": labels},
			"spec": {"securityContext": {"runAsNonRoot": true}, "containers": [container]},
		},
	},
}

test_good_deployment_passes if {
	count(deny) == 0 with input as deployment(good_container, 2)
}

test_latest_tag_is_denied if {
	bad := object.union(good_container, {"image": "ghcr.io/pppnasti/rules:latest"})
	count(deny) == 1 with input as deployment(bad, 2)
}

test_foreign_registry_is_denied if {
	bad := object.union(good_container, {"image": sprintf("docker.io/library/rules:%s", [sha])})
	count(deny) == 1 with input as deployment(bad, 2)
}

test_missing_limits_are_denied if {
	bad := object.remove(good_container, ["resources"])
	count(deny) == 4 with input as deployment(bad, 2)
}

test_single_replica_is_denied if {
	count(deny) == 1 with input as deployment(good_container, 1)
}

test_load_balancer_service_is_denied if {
	count(deny) == 1 with input as {
		"kind": "Service",
		"metadata": {"name": "rules", "labels": labels},
		"spec": {"type": "LoadBalancer", "ports": [{"port": 8120}]},
	}
}
