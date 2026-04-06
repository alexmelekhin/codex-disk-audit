FROM node:20-bookworm-slim

ARG UID=1000
ARG GID=1000

RUN apt-get update \
 && apt-get install -y --no-install-recommends bubblewrap ca-certificates curl \
 && rm -rf /var/lib/apt/lists/* \
 && if [ "$GID" != "1000" ]; then groupmod -g "$GID" node; fi \
 && if [ "$UID" != "1000" ]; then usermod -u "$UID" -g "$GID" node; fi \
 && npm i -g @openai/codex@latest

ENV HOME=/home/node
USER node
WORKDIR /repo
