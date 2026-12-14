# ☁️ Azure AKS Platform: landing zone de Kubernetes com Terraform e GitOps

[![terraform-ci](https://github.com/Ds411225/azure-aks-platform/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/Ds411225/azure-aks-platform/actions/workflows/terraform-ci.yml)
[![app-ci](https://github.com/Ds411225/azure-aks-platform/actions/workflows/app-ci.yml/badge.svg)](https://github.com/Ds411225/azure-aks-platform/actions/workflows/app-ci.yml)

**Plataforma de referência no Azure para rodar aplicações em AKS com segurança, custo controlado e zero segredos.** Toda a infraestrutura é Terraform modular, o deploy das aplicações é GitOps com Argo CD e a autenticação, do GitHub ao pod, é feita por identidade federada (OIDC).

![Arquitetura](docs/architecture.png)

---

## 🎯 O que a plataforma resolve

| Problema comum | Como a plataforma resolve |
|---|---|
| Client secret do pipeline vazando ou expirando | GitHub Actions entra no Azure por **OIDC**: nenhum segredo guardado |
| Senha do banco ou API dentro do cluster | Pods leem o **Key Vault** com **Workload Identity**: o token do ServiceAccount é trocado por um token do Entra ID |
| Kubeconfig de admin compartilhado | **Entra ID + Azure RBAC** no AKS e contas locais desabilitadas |
| Registry e cofre expostos na internet | **ACR Premium** e **Key Vault** com Private Endpoint e DNS privado |
| Conta do Azure crescendo sem ninguém ver | **Budget** com alerta em 80% e previsão de 100%, cota diária no Log Analytics e pool **Spot** no dev |
| Cluster desatualizado | Canal de upgrade automático `patch` + atualização da imagem dos nós (`NodeImage`) |
| Deploy manual com `kubectl apply` | **Argo CD (App of Apps)** sincroniza o cluster com o Git, com prune e self-heal |

## 🏗️ Arquitetura

```
GitHub (código + Terraform + Helm)
   │  push / PR
   ▼
GitHub Actions ──OIDC──► Entra ID ──► Azure (sem client secret)
   │  fmt · validate · TFLint · Trivy · Checkov · plan → aprovação → apply
   ▼
Resource Group (dev | prod)
 ├─ VNet ── snet-aks-nodes (NSG) ── snet-private-endpoints
 ├─ AKS  ── system pool (zonas 1-3, ephemeral OS)
 │        └─ apps pool (autoscaler; Spot no dev)
 │        Azure CNI Overlay + Cilium · Azure Policy · Workload Identity
 ├─ ACR Premium ──(Private Endpoint)── AcrPull para o kubelet
 ├─ Key Vault (RBAC, purge protection) ──(Private Endpoint)
 ├─ Log Analytics + Container Insights + logs de auditoria do AKS
 ├─ Alerta de CPU dos nós → Action Group (on-call)
 └─ Budget mensal → e-mail

Argo CD (no AKS) ◄── gitops/apps ── charts/platform-api (Helm)
   └─ platform-api: ServiceAccount federado → lê o Key Vault sem senha
```

## 📁 Estrutura

```
bootstrap/                  estado remoto (Storage sem chave compartilhada) + identidade OIDC do GitHub
modules/
  network/                  VNet, sub-redes, NSG
  aks/                      cluster, node pools, diagnósticos, alerta de CPU
  registry/                 ACR + Private Endpoint + AcrPull
  keyvault/                 Key Vault + Private Endpoint + auditoria
  observability/            Log Analytics + Action Group
  workload-identity/        identidade gerenciada + federated credential + permissão no Key Vault
  platform/                 compõe todos os módulos + budget
environments/dev|prod/      o mesmo módulo com tamanhos e custos de cada ambiente
app/ + tests/ + Dockerfile  platform-api (FastAPI) lendo o Key Vault via Workload Identity
charts/platform-api/        Helm: HPA, PDB, NetworkPolicy, topology spread, pod non-root
gitops/                     Argo CD App of Apps
.github/workflows/          terraform-ci, terraform-deploy (OIDC), app-ci
```

## ⚖️ dev × prod

| | dev | prod |
|---|---|---|
| Control plane | Free | Standard (SLA de 99,95%) |
| Pool de sistema | 1 a 2 nós | 3 a 5 nós em 3 zonas |
| Pool de apps | 0 a 3 nós **Spot** | 3 a 10 nós regulares |
| Retenção de logs | 30 dias, 2 GB/dia | 90 dias, 20 GB/dia |
| Budget mensal | 300 | 3.000 |
| ACR | zona única | zone redundant |

## 🔁 Pipelines

- **terraform-ci** (todo PR): `terraform fmt`, `validate` em dev, prod e bootstrap, **TFLint** com o ruleset do azurerm, **Trivy** (falha em CRITICAL) e **Checkov** com SARIF no GitHub Security.
- **terraform-deploy** (manual): `plan` com OIDC, guarda o plan como artefato e faz `apply` **exatamente do plan revisado**. Em prod, o GitHub Environment exige aprovação.
- **app-ci**: Ruff, Pytest (cobertura mínima de 85%), build da imagem, **Trivy** e `helm lint` + **kubeconform** nos manifests renderizados.

## ▶️ Como usar

```bash
# 1. Uma vez: estado remoto + identidade do GitHub
cd bootstrap && terraform init && terraform apply -var subscription_id=<id> -var name_suffix=ds01 \
  -var 'state_allowed_ip_ranges=["203.0.113.10"]'   # firewall do estado: só IPs liberados

# 2. No GitHub: Settings → Variables
#    AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID, TFSTATE_STORAGE_ACCOUNT, NAME_SUFFIX
#    AUTHORIZED_IP_RANGES='["203.0.113.10/32"]'  ALERT_EMAILS='["oncall@exemplo.com"]'

# 3. Actions → terraform-deploy → environment=dev → apply=true

# 4. Argo CD
kubectl apply -n argocd -f gitops/argocd/root-app.yaml
```

> Este repositório não mantém nenhum ambiente ligado: o CI valida tudo sem credenciais e o deploy só roda quando uma assinatura é configurada.

## 🗺️ Próximos passos

- [ ] Cluster privado (API sem IP público) com runner self-hosted na VNet
- [ ] Azure Managed Prometheus + Managed Grafana com SLOs
- [ ] Ingress com Application Gateway for Containers e WAF
- [ ] Policy-as-code com Azure Policy initiatives customizadas

## 👤 Autor

**Dionatan da Silva Mello**, DevOps / SRE / Cloud
[LinkedIn](https://www.linkedin.com/in/dionatan-smello-217575383/) · [GitHub](https://github.com/Ds411225)

Licença MIT.
