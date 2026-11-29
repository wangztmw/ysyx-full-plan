# D 阶段：74 h · 逐节行动卡

> 官方定位：**D 阶段 = 大一/大二上水平**。核心词：**NEMU**（软件模拟器）、**NPC**（硬件实现）、**GDSII**（版图）。
> 讲义：https://ysyx.oscc.cc/docs/2607/d/1.html （D1~D9）

---

## 这一阶段的核心逻辑

```
D1-D5  用 C 写一个模拟器 NEMU ── 你"理解"了处理器
D6-D8  用 Verilog 写一个 NPC   ── 你"造"出了处理器
       ↓
     同一套测试程序，NEMU 和 NPC 跑出一样的结果 → 对拍
```

**这是整个项目最漂亮的方法论**：先写软件参考实现（golden model），再写硬件，用前者验证后者。

---

## D1 · 从 C 代码到二进制程序（10 h）

**要搞懂的链条**

```
foo.c ──gcc -c──▶ foo.o(ELF) ──ld──▶ a.out(ELF) ──objcopy──▶ a.bin
                     │                 │                      │
                  符号表/重定位      段/入口/地址          纯指令字节
```

**必须能回答**

- ELF 里有什么？（`.text` `.data` `.bss` `.rodata` + 符号表 + 段头）
- 为什么程序的地址从 `0x80000000` 开始？
- `objdump -d` 的输出每一列是什么？
- 静态链接 vs 动态链接，裸机上为什么只能静态？

**动手**

```bash
riscv64-linux-gnu-gcc -march=rv32im -mabi=ilp32 -nostdlib -static -Ttext=0x80000000 t.c -o t.elf
riscv64-linux-gnu-objdump -d t.elf
riscv64-linux-gnu-readelf -a t.elf | head -40
riscv64-linux-gnu-objcopy -O binary t.elf t.bin
```

**验收**
- [ ] 能手算出一条 `addi` 的 32 位机器码（含立即数编码）
- [ ] 能解释 `.bss` 为什么在文件里不占空间
- [ ] 能用 `objdump` 找到 `main` 的入口地址

---

## D2 · 简易调试器（20 h）← **D 阶段最重的两节之一**

**做什么**：给 NEMU 加一套 GDB 风格的命令。

```
(nemu) si 10          # 单步 10 条
(nemu) info r         # 打印所有寄存器
(nemu) x 10 0x80000000# 看内存
(nemu) p $pc + 4      # 表达式求值
(nemu) b *0x80000100  # 断点
(nemu) c              # 继续
```

**为什么这一节这么重要**

> 后面所有调试，都是"用你自己写的调试器调试你自己写的处理器"。
> 这一节偷懒，后面整整一年都在痛。

**要实现的层次**

1. 命令行解析（`strtok` + 命令表）
2. 表达式求值（先支持 `+ - * /`、十六进制、`$reg`、括号；用**递归下降**或**调度场算法**）
3. 断点（地址 → 命中则暂停）
4. 反汇编（至少能打印"这是什么指令"，不用完整）

**验收**
- [ ] `si` / `info r` / `x` / `p` / `b` / `c` 全部可用
- [ ] `p $pc + 4` 这种表达式能算对（含优先级）
- [ ] 断点能命中并在正确位置停

**踩坑**
- ⚠️ 表达式求值别一上来写完整版。先只支持 `数字`，再加 `+`，再寄存器，再加优先级。
- ⚠️ 别用 `eval` 式奇技淫巧。写清楚 tokenizer + parser，你会反复回来改它。

---

## D3 · RISC-V 指令集（5 h）

**读官方 spec，不读博客。**

| 类型 | 格式 | 用途 |
|---|---|---|
| R | `funct7 rs2 rs1 funct3 rd opcode` | 寄存器-寄存器运算 |
| I | `imm[11:0] rs1 funct3 rd opcode` | 立即数、load、jalr |
| S | `imm[11:5] rs2 rs1 funct3 imm[4:0] opcode` | store |
| B | `imm[12|10:5] rs2 rs1 funct3 imm[4:1|11] opcode` | 分支 |
| U | `imm[31:12] rd opcode` | lui / auipc |
| J | `imm[20|10:1|11|19:12] rd opcode` | jal |

**必须能默写的知识点**
- 每条指令的格式位分布（拿张纸默画）
- 立即数符号扩展规则
- `jal` 的偏移是 2 字节对齐的 21 位，**bit0 恒为 0**
- RV32E 只有 `x0-x15`（16 个寄存器）→ **为什么省面积**（流片成本按面积算）

**验收**
- [ ] 白纸默写出 6 种指令格式
- [ ] 手算 `jal x1, -4` 的机器码
- [ ] 说清 RV32I vs RV32E vs RV32IMAC 的区别

---

## D4 · 程序的机器级表示（4 h）

**核心**：函数调用约定（ABI）、栈帧、参数传递。

| 寄存器 | 用途 |
|---|---|
| `x0 / zero` | 恒 0 |
| `x1 / ra` | 返回地址 |
| `x2 / sp` | 栈指针 |
| `x8 / s0-fp` | 帧指针 |
| `x5-x7, x28-x31` | 临时寄存器（caller-saved） |
| `x8-x9, x18-x27` | 保存寄存器（callee-saved） |
| `x10-x17 / a0-a7` | 参数 / 返回值 |

**验收**
- [ ] 能画出一次函数调用的栈帧变化图
- [ ] 能解释为什么 `sp` 必须 16 字节对齐
- [ ] 能看懂 `-O2` 反汇编里的一段循环

---

## D5 · AM 运行时环境（5 h）

官方提供 Abstract Machine：

```
am-kernels/     测试程序（cpu-tests, microbench, ...）
abstract-machine/am/src/riscv/npc/   平台相关：putch, halt, 计时器, IOE
abstract-machine/am/include/         架构无关：klib, stdio, ...
```

**你要做的**：把 `am/src/riscv/<你的平台>/` 里的设备地址对齐你 NPC 的实际地址映射。

```c
// am/src/riscv/npc/ioe.c 之类
void __am_uart_tx(AM_UART_TX_T *tx) { outb(UART_TX, tx->data); }
```

**验收**
- [ ] AM 程序（`cpu-tests`）能在 NPC 上跑通
- [ ] 能解释"为什么换了平台只需要改 `am/src/riscv/<plat>/`"
- [ ] `putch` 打印的字符串正确出现在终端

---

## D6 · 从 RTL 代码到可流片版图（20 h）← **另一个重头**

四件事，逐个打通：

### ① RTL 仿真
`verilator` 编译 + testbench + 波形。已在 E4 练过，这里做的是**大规模**仿真。

### ② 逻辑综合（Yosys）
```bash
yosys -p "read_verilog -sv rtl/*.sv; hierarchy -top top; synth -top top; stat" > synth.log
```
**重点检查**：
- `stat` 里的 cell 数（门数）
- 有无 `latch` 警告
- 有无 `Warning: ... is not driven`

### ③ 标准单元库
理解 `.lib` 文件里有什么：每个单元的面积、延迟、功耗。以及 `SS/TT/FF` 三种工艺角（**流片按最慢的 SS 角签核**）。

### ④ 物理设计（OpenROAD / 云平台）
```
floorplan → power plan → placement → CTS → routing → signoff
```
**记录**：Die Area、Frequency、Utilization、WNS。

**验收**
- [ ] 全流程跑完，产出 GDSII
- [ ] 能解释"综合频率为什么比后端频率高"
- [ ] 知道 SS/TT/FF corner 是什么

---

## D7 · 工具和基础设施（5 h）

| 工具 | 用途 | 必须会 |
|---|---|---|
| git | 版本控制 | `log`/`diff`/`branch`/`stash`/`rebase -i`（压缩杂乱 commit） |
| make | 构建 | 变量/目标/依赖/`.PHONY` |
| gdb | 调试 NEMU | `watch`（抓内存被谁改）/`bt` |
| `objdump` / `readelf` | 看二进制 | 反汇编、找段地址 |
| `perf` / `valgrind` | 性能/内存 | 可选 |
| tmux | 断线不丢 | `Ctrl-b c/n/d` |

**验收**
- [ ] 能用 `git log --oneline --graph` 讲清自己的开发脉络
- [ ] 能用 `git stash` 暂时收起改动去做对照实验

---

## D8 · 支持 RV32E 的 NPC（5 h）

**RV32E 的意义**：16 个寄存器 → 寄存器堆面积减半。**一生一芯 B 阶段流片用 RV32E，就是为了省面积省钱。**

**要做的**：把 D5 的 RV32I 核改成 RV32E
- 寄存器堆从 32 项减到 16 项
- 加 CSR：`mcycle`（周期计数）+ 一个学号 CSR（官方用来识别你的芯片）

**验收**
- [ ] 同一套 `cpu-tests` 在 RV32E 模式下全过
- [ ] 面积（综合后 cell 数）比 RV32I 明显下降

---

## D9 · D 阶段流片准备

**流程（官方这一节可能仍在完善，以当期讲义为准）**

1. 加 CSR（`mcycle` + 学号 CSR）
2. 实现 SimpleBus 总线（带 valid 信号）
3. 接入官方 `ysyxSoC`
4. 通过官方 SoC 级测试
5. 跑 `scripts/check_tapeout.sh` 自检

**见 `docs/08-流片/提交前自检.md`。**

---

## D 阶段总结验收（G4）

- [ ] NEMU 能跑通官方测试集
- [ ] 调试器六条命令全可用
- [ ] NPC 支持 RV32E，通过同一套测试
- [ ] 有 GDSII + 面积/频率记录
- [ ] **对拍**：同一程序在 NEMU 与 NPC 上结果一致

**自问**：给你一个陌生程序跑出的错，你能不能用 NEMU + NPC 对拍定位到"哪条指令、哪个信号"？
能 → D 阶段过了。

---

## 产出物清单

```
04-D阶段/
├── d1-elf/
│   ├── insn-encode.md          手算机器码笔记
│   └── elf-notes.md
├── d2-nemu/
│   ├── monitor/                命令表 + 表达式求值
│   ├── device/                 时钟/串口/键盘/VGA
│   └── tests/                  自己的单元测试
├── d3-isa/
│   └── isa-formats.md          默写版指令格式表
├── d4-callconv.md
├── d5-am/
├── d6-backend/
│   ├── synth.log
│   ├── metrics.md
│   └── layout.png
├── d7-tools.md
├── d8-npc/
│   └── npc.sv
└── d9-tapeout-prep.md
```
