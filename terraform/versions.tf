terraform {
  required_version = ">= 1.8.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.0"
    }
  }

  # Удалённый backend: state хранится в Secret кластера, а не в файле рабочего каталога.
  # Блокировка от одновременного apply обеспечивается объектом Lease.
  backend "kubernetes" {
    secret_suffix  = "gitops40"
    namespace      = "default"
    config_path    = "~/.kube/config"
    config_context = "kind-gitops-lab"
  }

  # Шифрование на стороне клиента (возможность OpenTofu): в backend и в файл плана
  # попадает только шифротекст. Парольная фраза в репозитории не хранится.
  encryption {
    key_provider "pbkdf2" "stand" {
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "stand" {
      keys = key_provider.pbkdf2.stand
    }

    state {
      method   = method.aes_gcm.stand
      enforced = true
    }

    plan {
      method   = method.aes_gcm.stand
      enforced = true
    }
  }
}
