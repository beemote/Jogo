# Mundo do Ferrovento em qualquer hospedagem de contêiner.
# 1) exporte: godot --headless --export-release Servidor servidor/ferrovento-servidor
# 2) nesta pasta: docker build -t ferrovento . && docker run -d -p 7575:7575 -v ferrovento:/dados ferrovento
FROM debian:12-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates libfontconfig1 && rm -rf /var/lib/apt/lists/*
COPY ferrovento-servidor /opt/ferrovento-servidor
RUN chmod +x /opt/ferrovento-servidor
ENV PORT=7575 FERROVENTO_DADOS=/dados
VOLUME /dados
EXPOSE 7575
CMD ["/opt/ferrovento-servidor", "--headless", "--", "--servidor", "--nome=Mundo de Ferrovento"]
