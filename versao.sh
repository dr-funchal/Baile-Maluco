#!/bin/bash
# Registra a versao atual: confere dados pessoais, faz commit, marca (tag), guarda o APK e envia.
# Uso: ./versao.sh "o que mudou"     (numero vem do export_presets.cfg; gere o APK antes com ./build.sh)
# Nao instala em TV nenhuma: isso so com ordem, pelo instalar.sh.
set -e
cd "$(dirname "$0")"
V=$(sed -n 's/^version\/name="\(.*\)"/\1/p' export_presets.cfg | head -1)
[ -n "$1" ] || { echo "diga o que mudou"; exit 1; }
if git rev-parse -q --verify "refs/tags/v$V" >/dev/null; then echo "v$V ja existe: suba o numero no export_presets.cfg"; exit 1; fi
git add -A
# trava: rosto, nome falado, lista de jogadores, chave ou APK nunca entram
if git ls-files | grep -E '(^|/)(nome_|start_|record_|over_)[^/]*\.wav|^fotos/[0-9]|^personagens/|^montaria/|data/players\.gd|\.(keystore|jks|pass|env|apk|aab)$'; then
  echo "PAREI: os arquivos acima sao pessoais ou secretos"; exit 1; fi
if [ -f data/players.gd ]; then
  for n in $(grep -oE '"[A-ZÀ-Ú][a-zà-ú]{2,}"' data/players.gd | tr -d '"' | sort -u); do
    if git grep --cached -qIw -e "$n"; then echo "PAREI: nome da familia em:"; git grep --cached -lIw -e "$n"; exit 1; fi; done; fi
A=$(ls build/*-maluc[ao].apk 2>/dev/null | head -1)
[ -z "$A" ] || cp -n "$A" "${A%.apk}-$V.apk" || true
git diff --cached --quiet || git commit -q -m "v$V: $1" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>"
git tag -a "v$V" -m "$1"
if git remote get-url origin >/dev/null 2>&1; then git push -q -u origin HEAD --follow-tags && echo "v$V enviada"; else echo "v$V guardada so neste Mac: falta o repositorio no GitHub"; fi
