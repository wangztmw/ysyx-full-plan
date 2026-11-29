# 工具链与开源 EDA 全表

> 全流程 0 元工具链。按阶段标注「什么时候要用」，避免一开始全装。

---

## 一、按阶段需要的工具

| 工具 | 作用 | 开始需要的阶段 | 安装 |
|---|---|---|---|
| **Logisim Evolution** | 图形化数字电路搭建（F 阶段主力） | F2 | [下载 jar](https://github.com/logisim-evolution/logisim-evolution/releases)（需 Java） |
| **Verilator** | 把 Verilog 编译成 C++ 高速仿真 | E4 | `apt install verilator`（需 ≥5.0） |
| **GTKWave / Surfer** | 看波形 | E4 | `apt install gtkwave` / Mac 侧 Surfer |
| **RISC-V GNU Toolchain** | 交叉编译 C/汇编到 RV32/RV64 | E5 | `apt install gcc-riscv64-linux-gnu` |
| **GCC / GDB** | 写 NEMU/调试器，调试宿主程序 | D1/D2 | `apt install build-essential gdb` |
| **Yosys** | 逻辑综合（RTL → 门级网表） | D6 | `apt install yosys` |
| **OpenSTA / iSTA** | 静态时序分析 | D6/B2 | 随 OpenROAD 一起 |
| **OpenROAD / OpenLane** | 布局布线、时序收敛、GDSII | D6/E8 | 源码编译 / 官方云平台 |
| **Magic / KLayout** | 版图查看、DRC/LVS | D6 | `apt install magic klayout` |
| **sky130 / gf180 PDK** | 开源工艺库 | D6 | [open_pdks](https://github.com/efabless/open_pdks) |
| **NVBoard** | 用 SDL 把 VGA/键盘"接"到仿真上 | C2 | 随 ysyx-workbench |
| **device-tree-compiler** | 设备树（A 阶段 Linux） | A3 | `apt install device-tree-compiler` |
| **QEMU（可选）** | 对照参考实现 | A3 | `apt install qemu-system-misc` |

---

## 二、一条心法：**不要一次全装**

装一堆工具，然后不知道哪个版本冲突，是最常见的浪费。按这个顺序渐进：

```
F 阶段：只需要浏览器 + Logisim
E 阶段：+ gcc + verilator + gtkwave + riscv 工具链
D 阶段：+ yosys + openroad（或云平台）+ gdb
C 阶段：+ NVBoard（SDL2）
B 阶段：+ opensta + 更大内存
A 阶段：+ dtc + qemu（对照）
```

---

## 三、后端流程（D6 / E8 会走一遍）

```
RTL (.v/.sv)
   │  yosys          逻辑综合
   ▼
门级网表 (.v)  +  标准单元库 (.lib)
   │  OpenROAD       floorplan → place → CTS → route
   ▼
GDSII (.gds)
   │  KLayout       查看 / DRC
   ▼
签核（signoff）
```

**关键指标（写完必须记录到笔记）**

| 指标 | 含义 | 怎么看 |
|---|---|---|
| **Die Area** | 芯片面积 | OpenROAD DASHBOARD / 报告 |
| **Frequency** | 后端后的实际频率 | 比综合报告低很多，因为含走线延迟 + 极端环境余量 |
| **Origin Core Utilization** | 面积利用率 | 太低 = 浪费面积（拼片按面积算钱） |
| **WNS / TNS** | 时序违例 | 必须 ≥ 0 才能流片 |
| **Gate Count** | 门数 | `yosys stat` |

> 综合报告的频率**不能**直接当流片频率用 —— 它只算标准单元延迟，不算走线；也不含 PVT 极端条件余量。

---

## 四、开源工具的真实局限（提前知道，别踩）

| 局限 | 影响 | 应对 |
|---|---|---|
| OpenROAD 慢且吃内存 | 大设计跑几小时 | 减小规模做实验；用官方云平台 |
| 商用 PDK / 工具不对个人开放 | 后端只能走开源 PDK 或官方统一做 | FAQ 明确：**后端物理设计线下开展**，不对每人开放 license |
| sky130 工艺老（130nm） | 频率低（几十 MHz 量级） | 这不是问题：教学目标是跑通全流程，不是冲性能 |
| 波形文件巨大 | 磁盘爆 | 只 dump 关键信号，`--trace-depth` 限制层数 |
| Verilator 不支持部分 SystemVerilog | 编译报错 | 避开 `#delay`、部分 `class`、`fork-join` 等不可综合/不可仿真特性 |

---

## 五、编辑器 / 效率

| 用途 | 推荐 |
|---|---|
| 编辑器 | VS Code / Cursor + 插件：Verilog-HDL/SystemVerilog、WaveTrace、C/C++ |
| 终端 | tmux（VM 里必备，断线不丢） |
| 版本控制 | git + 本仓库的 commit 规范 |
| 笔记 | 本仓库 `logs/`（就是你的学习记录） |
| 画图 | draw.io / Excalidraw（画数据通路、状态机） |

---

## 六、一键检查脚本

放进 `~/.local/bin/ysyx-doctor`：

```bash
#!/usr/bin/env bash
echo "=== 一生一芯环境自检 ==="
for c in gcc g++ gdb make git verilator yosys gtkwave riscv64-linux-gnu-gcc; do
  if command -v "$c" >/dev/null 2>&1; then
    printf "%-26s ✅ %s\n" "$c" "$($c --version 2>&1 | head -1)"
  else
    printf "%-26s ❌ 未安装\n" "$c"
  fi
done
echo "--- 内存 ---"; free -h 2>/dev/null | head -2
echo "--- 磁盘 ---"; df -h . 2>/dev/null | tail -1
```

```bash
chmod +x ~/.local/bin/ysyx-doctor && ysyx-doctor
```
