FROM cm2network/steamcmd:latest

USER root
RUN apt-get update \
 && apt-get install -y --no-install-recommends tini \
 && rm -rf /var/lib/apt/lists/*

USER steam
ENV TU_HOME=/home/steam/towerunite \
    STEAMCMD_DIR=/home/steam/steamcmd
WORKDIR ${TU_HOME}

COPY --chown=steam:steam entrypoint.sh /usr/local/bin/tu-entrypoint
RUN chmod +x /usr/local/bin/tu-entrypoint

EXPOSE 7777/udp 27015/udp 27016/udp

VOLUME ["/home/steam/towerunite"]

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/tu-entrypoint"]
