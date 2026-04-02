FROM node:20-bookworm-slim

RUN npm i -g @openai/codex@latest

WORKDIR /repo
