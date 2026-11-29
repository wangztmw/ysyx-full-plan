#!/usr/bin/env bash
# 生成/追加今日学习记录
# 用法：./scripts/newlog.sh "F3 组合逻辑：译码器"
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TITLE="${1:-}"
DATE="$(date +%Y-%m-%d)"
MONTH="$(date +%Y-%m)"
TIME="$(date +%H:%M)"
DIR="$REPO_ROOT/logs/$MONTH"
FILE="$DIR/$DATE.md"

if [[ -z "$TITLE" ]]; then
  read -r -p "今日主题（例如：F3 组合逻辑译码器）: " TITLE
fi

mkdir -p "$DIR"

if [[ ! -f "$FILE" ]]; then
  cat > "$FILE" <<EOF
# $DATE 学习记录

> 阶段：／ 累计投入：__ h

EOF
fi

cat >> "$FILE" <<EOF

## $TIME · $TITLE

**今天做了什么**
-

**卡在哪 / 解决了什么**
-

**明天做什么**
-

**学到的一个知识点（一句话）**
-

EOF

echo "✅ 已写入 $FILE"
echo "   下一步：编辑内容 → git add -A && git commit -m \"log: $TITLE\""
