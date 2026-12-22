npm i -g bun@1.4.4 >/dev/null 2>&1
bun install --frozen-lockfile >/dev/null 2>&1
bash apple/helper/scripts/attachment-e2e.sh 2>&1
