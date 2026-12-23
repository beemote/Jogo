# Servidor do Elyndra: o próprio projeto Godot rodando sem tela (ver docs/PUBLICAR.md).
#   docker build -t elyndra-servidor .
#   docker run -p 8080:8080 -v elyndra-dados:/dados elyndra-servidor
# Variáveis: PORT (porta; o Railway preenche sozinho), ELY_DB (arquivo do banco), ELY_ADMINS (contas administradoras, separadas por vírgula).
ARG BASE=debian:bookworm-slim
FROM ${BASE}

ARG GODOT_VERSAO=4.3-stable
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip libfontconfig1 \
 && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL -o /tmp/godot.zip https://github.com/godotengine/godot/releases/download/${GODOT_VERSAO}/Godot_v${GODOT_VERSAO}_linux.x86_64.zip \
 && unzip /tmp/godot.zip -d /tmp \
 && mv /tmp/Godot_v${GODOT_VERSAO}_linux.x86_64 /usr/local/bin/godot \
 && rm /tmp/godot.zip

WORKDIR /jogo
# os desenhos e sons ficam de fora (.dockerignore): o servidor só usa dados/, mapa/ e os scripts
COPY . .
# monta a lista de classes do Godot uma vez (sem isso o servidor não acha os class_name)
RUN godot --headless --path /jogo --import >/dev/null 2>&1 || true \
 && test -f .godot/global_script_class_cache.cfg

ENV ELY_DB=/dados/elyndra.db \
    PORT=8080
VOLUME /dados
EXPOSE 8080
CMD ["godot", "--headless", "--path", "/jogo", "--", "--servidor"]
