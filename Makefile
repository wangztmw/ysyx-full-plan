# 便捷命令
#
#   make log T="F3 译码器"     生成今日学习记录
#   make check                 流片前自检
#   make push                  提交并推送
#   make status                看进度
#   make env                   环境自检

T ?= "学习"

.PHONY: help log check push status env clean

help:
	@echo "make log T=\"主题\"   生成学习记录"
	@echo "make check           流片自检 (需要 synth_stat.txt 与合并后的 .v)"
	@echo "make push            提交并推送"
	@echo "make status          阶段进度摘要"
	@echo "make env             环境自检"

log:
	@./scripts/newlog.sh "$(T)"

check:
	@./scripts/check_tapeout.sh synth_stat.txt $(shell ls ysyx_*.v 2>/dev/null | head -1)

push:
	@git add -A
	@git commit -m "chore: 更新 $(shell date +%Y-%m-%d)" || echo "无改动"
	@git push

status:
	@echo "── 门禁 ──"
	@grep -E '^\- \[[ x]\] \*\*G[0-7]' PROGRESS.md || true
	@echo ""
	@echo "── 已勾选 / 总数 ──"
	@printf "已完成: %s\n" "$$(grep -c '^\- \[x\]' PROGRESS.md || echo 0)"
	@printf "未完成: %s\n" "$$(grep -c '^\- \[ \]' PROGRESS.md || echo 0)"

env:
	@echo "── 环境自检 ──"
	@for c in gcc g++ gdb make git verilator yosys gtkwave riscv64-linux-gnu-gcc; do \
	  if command -v $$c >/dev/null 2>&1; then \
	    printf "%-24s ✅ %s\n" "$$c" "$$($$c --version 2>&1 | head -1)"; \
	  else printf "%-24s ❌ 未安装\n" "$$c"; fi; \
	done

clean:
	@rm -rf obj_dir build out *.vcd *.fst
	@echo "已清理构建产物"
