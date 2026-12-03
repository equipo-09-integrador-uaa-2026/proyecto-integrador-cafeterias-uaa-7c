
FROM cafeterias-seg23-base:local

USER root

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

USER 10001:10001
