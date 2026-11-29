#!/usr/bin/env bash
# 流片提交前自检
# 用法：
#   ./scripts/check_tapeout.sh synth_stat.txt ysyx_22040228.v
#   ./scripts/check_tapeout.sh            # 自动在本目录找
set -uo pipefail

STAT="${1:-synth_stat.txt}"
RTL="${2:-}"

PASS=0
FAIL=0
WARN=0

ok()   { printf "  \033[32m✅\033[0m %s\n" "$1"; PASS=$((PASS+1)); }
bad()  { printf "  \033[31m❌\033[0m %s\n    → %s\n" "$1" "${2:-}"; FAIL=$((FAIL+1)); }
warn() { printf "  \033[33m⚠️ \033[0m %s\n    → %s\n" "$1" "${2:-}"; WARN=$((WARN+1)); }
hdr()  { printf "\n\033[1m%s\033[0m\n" "$1"; }

echo "════════════════════════════════════════"
echo " 一生一芯 · 流片提交前自检"
echo "════════════════════════════════════════"
echo "综合报告: $STAT"
echo "RTL 文件: ${RTL:-<未指定>}"

# ─────────────────────────────────────
hdr "① 锁存器检查（组合逻辑赋值完整性）"
if [[ -f "$STAT" ]]; then
  LATCH=$(grep -oE "DLL_X[12]|DLH_X[12]" "$STAT" 2>/dev/null | sort -u || true)
  if [[ -z "$LATCH" ]]; then
    ok "未发现锁存器单元 (DLL_X1/DLL_X2/DLH_X1/DLH_X2)"
  else
    bad "发现锁存器单元: $(echo "$LATCH" | tr '\n' ' ')" \
        "给组合 always 块的 case/if 补 default/else，或开头先赋默认值"
  fi
else
  warn "找不到 $STAT" "先跑: yosys -p \"read_verilog -sv $RTL; synth; stat\" > $STAT"
fi

# ─────────────────────────────────────
hdr "② 顶层命名规范"
if [[ -n "$RTL" ]]; then
  if [[ ! -f "$RTL" ]]; then
    bad "RTL 文件不存在: $RTL" "确认路径"
  else
    BASE=$(basename "$RTL")
    if [[ "$BASE" =~ ^ysyx_[0-9]{8}\.v$ ]]; then
      ok "文件名符合 ysyx_<8位学号>.v"
      if grep -qE "^\s*module\s+ysyx_[0-9]{8}\b" "$RTL"; then
        ok "顶层模块名符合 ysyx_<8位学号>"
      else
        bad "顶层模块名不是 ysyx_<8位学号>" "module ysyx_$(basename "$RTL" .v | sed 's/^ysyx_//')  ← 改到这一行"
      fi
    else
      bad "文件名不符合 ysyx_<8位学号>.v（当前: $BASE）" "cat CPU.v ALU.v ... > ysyx_<8位学号>.v"
    fi

    # define 前缀
    DEFS=$(grep -oE '^\s*`define\s+[A-Za-z_][A-Za-z0-9_]*' "$RTL" 2>/dev/null \
           | awk '{print $2}' | grep -vE '^ysyx_[0-9]{8}_' || true)
    if [[ -z "$DEFS" ]]; then
      ok "所有 \`define 均带 ysyx_<学号>_ 前缀（或无 \`define）"
    else
      bad "以下宏缺少前缀: $(echo "$DEFS" | tr '\n' ' ')" \
          "改成 \`define ysyx_<学号>_NAME ...，避免与其他同学冲突"
    fi

    # 文件数
    NV=$(find "$(dirname "$RTL")" -maxdepth 1 -name '*.v' -o -maxdepth 1 -name '*.sv' 2>/dev/null | wc -l | tr -d ' ')
    if [[ "$NV" -le 1 ]]; then
      ok "目录内只有 1 个 RTL 文件（已合并）"
    else
      warn "目录内有 $NV 个 .v/.sv 文件" "提交要求是合并后的单文件，确认没有漏合并"
    fi
  fi
else
  warn "未指定 RTL 文件，跳过命名检查" "./scripts/check_tapeout.sh synth_stat.txt ysyx_xxxxxxxx.v"
fi

# ─────────────────────────────────────
hdr "③ 常见 RTL 反模式"
if [[ -n "$RTL" && -f "$RTL" ]]; then
  # x0 write
  if grep -qE "regfile\s*\[" "$RTL" 2>/dev/null; then
    if grep -qE "if\s*\(\s*rd\s*!=\s*0|rd\s*!==\s*0|!= *0 *\)" "$RTL" 2>/dev/null; then
      ok "寄存器堆写使能对 x0 做了保护"
    else
      warn "没找到 x0 写保护" "RISC-V 规定 x0 恒为 0，写入必须忽略"
    fi
  fi

  # blocking in clocked block
  if awk '/always[[:space:]]*@[[:space:]]*\([[:space:]]*posedge/{f=1} f&&/=[^=]/{print NR": "$0; f=0} /endmodule/{f=0}' "$RTL" 2>/dev/null | grep -v '<=' | grep -q .; then
    warn "时序块里可能有阻塞赋值" "posedge 块内统一用 <=（问号处建议人工确认）"
  else
    ok "未发现时序块内明显的阻塞赋值"
  fi

  # delay in synthesizable
  if grep -qE "^\s*#" "$RTL" 2>/dev/null; then
    warn "发现以 # 开头的行（可能是 #delay）" "可综合代码里不要用 #delay，仿真能过综合不认"
  else
    ok "未发现 #delay 语句"
  fi
else
  warn "跳过反模式检查" "未提供有效的 RTL 文件"
fi

# ─────────────────────────────────────
hdr "④ 综合报告关键数据（人工核对）"
if [[ -f "$STAT" ]]; then
  GATES=$(grep -iE "Number of cells" "$STAT" 2>/dev/null | head -1 || true)
  [[ -n "$GATES" ]] && echo "    门数: $GATES" || echo "    门数: <报告中未找到，手动看 stat 段>"
  echo "    ⚠️ 还需人工确认：Die Area ≤ 预算 / WNS ≥ 0 / 后端频率已记录"
else
  echo "    <无综合报告>"
fi

# ─────────────────────────────────────
hdr "⑤ 必需 CSR 检查"
if [[ -n "$RTL" && -f "$RTL" ]]; then
  for csr in mcycle minstret mtvec mepc mcause; do
    if grep -q "\b$csr\b" "$RTL" 2>/dev/null; then
      ok "包含 CSR: $csr"
    else
      warn "未找到 CSR: $csr" "流片/A 阶段需要；至少 mcycle + 学号 CSR 必备"
    fi
  done
else
  warn "跳过 CSR 检查" "未提供 RTL"
fi

# ─────────────────────────────────────
echo ""
echo "════════════════════════════════════════"
printf " 结果: \033[32m%d 通过\033[0m   \033[33m%d 警告\033[0m   \033[31m%d 失败\033[0m\n" "$PASS" "$WARN" "$FAIL"
echo "════════════════════════════════════════"
echo ""
echo "⚠️ 本脚本只做静态检查。以下必须人工确认："
echo "   [ ] 面积 ≤ 官方预算        [ ] WNS ≥ 0（SS corner）"
echo "   [ ] 后端频率已记录         [ ] ysyxSoC 集成通过测试"
echo "   [ ] 官方测试集 100% 通过   [ ] git log 连续、代码原创"
echo ""

[[ $FAIL -eq 0 ]] || exit 1
