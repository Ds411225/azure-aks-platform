"""platform-api: serviço de exemplo que roda no AKS.

Lê um segredo do Azure Key Vault usando Workload Identity (DefaultAzureCredential):
nenhuma senha ou connection string fica no cluster, na imagem ou no repositório.
"""

from __future__ import annotations

import os
from functools import lru_cache

from fastapi import FastAPI, HTTPException

APP_VERSION = os.getenv("APP_VERSION", "0.1.0")
KEY_VAULT_URL = os.getenv("KEY_VAULT_URL", "")
SECRET_NAME = os.getenv("SECRET_NAME", "greeting")

app = FastAPI(title="platform-api", version=APP_VERSION, docs_url=None, redoc_url=None)


@lru_cache(maxsize=1)
def secret_client():
    """Cliente do Key Vault autenticado pela identidade do pod (Workload Identity)."""
    from azure.identity import DefaultAzureCredential
    from azure.keyvault.secrets import SecretClient

    return SecretClient(vault_url=KEY_VAULT_URL, credential=DefaultAzureCredential())


@app.get("/healthz")
def healthz() -> dict:
    return {"status": "ok"}


@app.get("/readyz")
def readyz() -> dict:
    return {"status": "ready", "key_vault_configured": bool(KEY_VAULT_URL)}


@app.get("/")
def root() -> dict:
    return {"service": "platform-api", "version": APP_VERSION, "cloud": "azure"}


@app.get("/config")
def config() -> dict:
    """Prova de que a identidade do pod lê o Key Vault, sem expor o valor do segredo."""
    if not KEY_VAULT_URL:
        raise HTTPException(status_code=503, detail="KEY_VAULT_URL não configurada")
    try:
        secret = secret_client().get_secret(SECRET_NAME)
    except Exception as exc:  # noqa: BLE001 - erro do SDK vira 502 sem vazar detalhes
        raise HTTPException(status_code=502, detail="falha ao ler o Key Vault") from exc
    return {"secret": SECRET_NAME, "loaded": secret.value is not None, "version": secret.properties.version}
