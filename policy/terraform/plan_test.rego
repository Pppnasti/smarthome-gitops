package main

import rego.v1

labels := {"org.bstu.course": "RSIOT", "org.bstu.variant": "40", "org.bstu.slug": "230247-v40"}

ns_change(actions, name) := {"resource_changes": [{
	"address": "kubernetes_namespace.stand",
	"type": "kubernetes_namespace",
	"change": {"actions": actions, "after": {"metadata": [{"name": name, "labels": labels}]}},
}]}

test_creating_variant_namespace_passes if {
	count(deny) == 0 with input as ns_change(["create"], "gitops40")
}

test_replacing_namespace_is_denied if {
	count(deny) == 1 with input as ns_change(["delete", "create"], "gitops40")
}

test_foreign_namespace_is_denied if {
	count(deny) == 1 with input as ns_change(["create"], "prod")
}

test_secret_in_config_map_is_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "kubernetes_config_map.params",
		"type": "kubernetes_config_map",
		"change": {"actions": ["create"], "after": {"data": {"DB_PASSWORD": "x"}}},
	}]}
}

test_unpinned_chart_is_denied if {
	count(deny) == 1 with input as {"resource_changes": [{
		"address": "helm_release.argocd",
		"type": "helm_release",
		"change": {"actions": ["create"], "after": {"chart": "argo-cd", "version": null}},
	}]}
}
