import getURL from "discourse/lib/get-url";
import icon from "discourse/ui-kit/helpers/d-icon";

const API_DOCS_URL = "https://api.oliviia.com.br/docs";
const MCP_UI_URL = "https://mcp.oliviia.com.br/ui";
const NEW_TOPIC_URL = getURL("/new-topic");

<template>
  <nav
    class="oliviia-home-cards"
    aria-label="Atalhos da Central de Ajuda"
  >
    <a
      class="oliviia-home-card"
      href={{API_DOCS_URL}}
      target="_blank"
      rel="noopener noreferrer"
    >
      <span class="oliviia-home-card__icon" aria-hidden="true">
        {{icon "code"}}
      </span>
      <span class="oliviia-home-card__body">
        <span class="oliviia-home-card__title">Documentação da API</span>
        <span class="oliviia-home-card__subtitle">Consulte e teste os endpoints no Swagger</span>
      </span>
    </a>

    <a
      class="oliviia-home-card"
      href={{MCP_UI_URL}}
      target="_blank"
      rel="noopener noreferrer"
    >
      <span class="oliviia-home-card__icon" aria-hidden="true">
        {{icon "screwdriver-wrench"}}
      </span>
      <span class="oliviia-home-card__body">
        <span class="oliviia-home-card__title">Catálogo de tools</span>
        <span class="oliviia-home-card__subtitle">Navegue pelas tools e skills do MCP</span>
      </span>
    </a>

    <a class="oliviia-home-card" href={{NEW_TOPIC_URL}}>
      <span class="oliviia-home-card__icon" aria-hidden="true">
        {{icon "comments"}}
      </span>
      <span class="oliviia-home-card__body">
        <span class="oliviia-home-card__title">Deixe sua dúvida ou sugestão</span>
        <span class="oliviia-home-card__subtitle">Abra um tópico de discussão na comunidade</span>
      </span>
    </a>
  </nav>
</template>
