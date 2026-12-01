# Manifests rascunho — namespace `ajuda`

Ainda **não aplicados**. Revisar, criar o Secret `ajuda-secrets` e ter a imagem no GHCR antes do apply.

Pontos críticos:

- Copiar ou refletir o TLS `oliviia-wildcard-tls` (hoje em `prod`) para o Ingress em `ajuda`, ou hospedar o Ingress em `prod`.
- Priority 100 no Ingress, senão o catch-all do front responde em `ajuda.oliviia.com.br`.
- Redis só neste namespace.
