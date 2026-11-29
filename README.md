# smarthome-gitops

Сервис правил платформы «СмартДом» и конвейер его доставки в кластер по схеме GitOps (вариант 40, slug `230247-v40`).

## Путь коммита

`git push` в `app/` → GitHub Actions: тесты и проверка правил → образ `ghcr.io/pppnasti/rules:<SHA>` → коммит бота
с новым тегом в `infra/` → Argo CD приводит кластер к состоянию git. Доступа к кластеру у конвейера нет.

Тот же конвейер открывает Pull Request в
[smarthome-gitops-infra](https://github.com/Pppnasti/smarthome-gitops-infra); после слияния начинается canary-выкатывание.

## Содержимое

| Путь | Назначение |
| --- | --- |
| `app/` | сервис на FastAPI, тесты, `Dockerfile` |
| `infra/` | `deployment.yaml`, `service.yaml`, `ingress.yaml`; за каталогом следит приложение Argo CD `rules` |
| `terraform/` | стенд на OpenTofu: namespace, ConfigMap, Argo CD, Argo Rollouts, ingress-nginx |
| `policy/` | правила conftest для манифестов и плана OpenTofu, тесты правил |
| `.github/workflows/ci.yml` | тесты → образ → GHCR → бамп тега → Pull Request в infra-репозиторий |
| `.github/workflows/policy.yml` | проверка манифестов и плана OpenTofu |

## Сервис

| Метод и путь | Назначение |
| --- | --- |
| `GET /` | версия (SHA коммита), имя пода, `STU_ID`, `STU_VARIANT` |
| `GET /rules` | действующие правила оценки в порядке проверки |
| `POST /evaluate` | оценка показания `{"device_id": "thermo-01", "temperature_c": 33.0}` |
| `GET /health/live`, `GET /health/ready` | пробы |
| `GET /config` | порог тревоги и признак наличия пароля |
| `GET /metrics` | метрики Prometheus |

Порт 8120, две реплики, namespace `gitops40`.

## Проверки

```powershell
cd app
pip install -r requirements-dev.txt
python -m pytest -v
cd ..
conftest verify --policy policy/manifests
conftest verify --policy policy/terraform
conftest test infra/deployment.yaml infra/service.yaml --policy policy/manifests
```
