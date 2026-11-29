# E 阶段：预学习（80 h）· 逐节行动卡

> 官方定位：**E 阶段 = 大一下水平**。从"拖元件"切换到"写代码"，第一次用 HDL 描述硬件，第一次跑后端到 GDSII。
> 讲义：https://ysyx.oscc.cc/docs/2607/e/1.html （E1~E9）

---

## 这一阶段的分水岭

F 阶段你是「连线的人」，E 阶段你变成「写代码描述电路的人」。心理落差最大的一段，因为：

- Verilog **看起来像** C，但**思维方式完全相反**（并行 vs 顺序）
- 报错信息极其不友好（`%Error: ...` 一堆内部名字）
- 第一次跑综合/布局布线会等很久，然后发现有一堆违例

**过完 E 阶段，你就真正入门了。**

---

## E1 · 硬件描述语言（20 h）

**选语言**

| 语言 | 适合谁 | 备注 |
|---|---|---|
| **Verilog / SystemVerilog** | 有 C 基础、想看到"电路长什么样" | 官方主推答疑，推荐大多数人 |
| Chisel | 有 Scala/函数式基础、想快速搭复杂结构 | 官方也答疑；Rocket Chip 生态用 |
| VHDL | ❌ 暂不支持 | 多语言会让 SoC 集成变复杂 |

**本计划选 Verilog**（理由：可调试性好、网上资料多、后面读 AXI/SoC 代码直接可读）。

**必须掌握的清单**

| 概念 | 关键点 |
|---|---|
| `module` / `endmodule` | 端口方向 `input`/`output`/`inout` |
| `wire` vs `reg` | 组合 vs 时序（仿真语义），`logic` 是 SV 统一写法 |
| `always @(*)` / `always @(posedge clk)` | **组合用 `*`，时序用 `posedge`** |
| 阻塞 `=` vs 非阻塞 `<=` | **时序块一律用 `<=`**，混用是经典 bug 来源 |
| `case` / `if` | 组合逻辑里**必须有 `default`/`else`**，否则推出锁存器 |
| 参数化 `parameter` | 位宽、深度可配 |
| 复位 `rst` | 同步 vs 异步，全设计保持一致 |
| 三段式状态机 | 状态寄存 / 次态组合 / 输出 |
| `generate` | 批量例化 |

**红线（会导致 bug 或无法综合）**

- ❌ `always @(posedge clk)` 里用阻塞赋值 `=`（除极少数场景）
- ❌ 组合 `always` 里漏 `else` / `default` → **推断出锁存器**（D9 流片自检会查）
- ❌ 在多个 `always` 块里给同一个 `reg` 赋值
- ❌ 用 `#delay` 写"可综合"逻辑（仿真能过，综合不认）
- ❌ 位宽不匹配（隐式扩/截断是最阴的 bug）

**验收**
- [ ] 手写一个参数化 N 位加法器 + testbench，能自动打印 PASS/FAIL
- [ ] 手写三段式状态机（序列检测器）
- [ ] 能解释：为什么 `<=` 能让"交换两个寄存器"一行写成
- [ ] 能说出锁存器是怎么被"不小心"推断出来的

---

## E2 · C 语言程序设计（20 h）

**为什么在硬件阶段学 C**：因为你要写**模拟器**（D 阶段 NEMU）、写**运行时环境**、读**操作系统**。C 是这条链的通用语言。

**只练这些（别去刷算法题）**

| 主题 | 为什么需要 |
|---|---|
| 指针与指针运算 | 模拟器里 `vaddr → host 指针` 全靠它 |
| 数组 / 结构体 / 位域 | 描述指令格式、CPU 状态 |
| `union` | 指令的"同一份 32 位，按不同字段解释" |
| 位运算 `& | ^ ~ << >>` | **最重要**，立即数扩展、字段提取 |
| 有符号/无符号、溢出、截断 | 模拟器里最阴的 bug 源 |
| `malloc/free`、函数指针 | 设备、回调、分发 |
| 宏 `#define`、`##` 拼接 | 官方框架大量使用 |
| Makefile 基础 | 官方工作台靠它驱动 |
| 内联汇编 / `asm` | 后面 AM 和上下文切换要用 |

**动手练习**
- 写一个"把 32 位指令按 R/I/S/B/U/J 六种格式解码并打印"的程序
- 写一个"位图 + 函数指针表"的小型解释器
- 用 `union` + 位域实现指令解码

**验收**
- [ ] 能用位运算从 `0x00a00093` 里取出 `imm=1, rs1=1, rd=1, opcode=0x13`
- [ ] 能解释 `(int8_t)0xff` 和 `(uint8_t)0xff` 的区别
- [ ] 能看懂一个 Makefile 的变量、目标、依赖

---

## E3 · Linux 系统安装和基本使用（10 h）

**必须会**

```bash
# 文件与权限
ls -la / chmod / chown / ln -s
# 文本处理（调试时天天用）
grep -rn "pattern" .        # 递归搜
find . -name "*.v"          # 找文件
sed -n '10,20p' file        # 看指定行（调试用，编辑请用编辑器）
# 进程与作业
ps / top / kill <pid> / jobs / fg / bg
# 网络与包
apt install / curl / ssh
# 环境变量
export PATH=$PATH:~/bin ; echo $PATH
# 构建
make -j$(nproc) / make clean
```

**验收**
- [ ] 能用 `grep -rn` 在一堆 `.v` 里找出某个信号的赋值处
- [ ] 会在 `tmux` 里同时跑仿真 + 看日志
- [ ] 知道 `2>&1 | tee build.log` 是干嘛的

---

## E4 · 处理器的仿真和验证（5 h）

**学到什么**

```
Verilog 源码 ──Verilator──> C++ 模型 ──编译──> 可执行文件 ──> 跑测试 + dump 波形
```

**核心操作**

```bash
# 编译成可执行 model
verilator --binary -j 0 -Wall --trace top.sv tb.sv -o sim

# 跑
./obj_dir/sim

# 看波形
gtkwave dump.vcd      # 或 Mac 上用 Surfer 打开
```

**要理解的几件事**
- **testbench 是软件，不是硬件**：`initial`、`$display`、`#10` 只在 TB 里写
- **时钟怎么产生**：TB 里用 `always #5 clk = ~clk;`
- **验证思想**：先写"期望值"，再写"比较器"，最后才跑（而不是跑完肉眼看）

**验收**
- [ ] 有一个能打印 `PASS`/`FAIL` 的自动 testbench 模板（后面一直复用它）
- [ ] 会用 GTKWave 加信号、找时钟边沿、量周期数
- [ ] 能解释 `-Wall` 报的 warning 里哪些必须修

---

## E5 · 功能完备的迷你 RISC-V 处理器（5 h）

**这一步的产出**：一个能跑真 RISC-V 程序的核（很可能是单周期或多周期，先跑起来再说）。

**最小指令集（先做 RV32I 子集）**

```
算术: add sub and or xor sll srl sra slt sltu
立即数: addi andi ori xori slli srli srai slti sltiu
访存: lb lh lw lbu lhu sb sh sw
跳转: beq bne blt bge bltu bgeu jal jalr
上位: lui auipc
```

**结构草图**

```
        ┌──────┐   ┌──────┐   ┌──────┐
   PC ─▶│ IMEM │──▶│DECODE│──▶│ ALU  │
        └──────┘   └──┬───┘   └──┬───┘
                      │          │
                 ┌────▼───┐  ┌───▼────┐
                 │ RegFile│◀─┤ WB mux │
                 └────────┘  └────────┘
                      │
                 ┌────▼────┐
                 │  DMEM   │
                 └─────────┘
```

**验收**
- [ ] 能跑通官方提供的 `cpu-tests`（或等价的一组小程序）
- [ ] 至少支持 `lui/addi/add/sub/beq/bne/jal/lw/sw`
- [ ] 波形上能指出一条 `lw` 各阶段用了几个周期

**踩坑**
- ⚠️ **x0 恒为 0**，写 x0 要忽略
- ⚠️ **立即数符号扩展**（I/S/B 型）错一位就全错，务必单独写 TB 验证
- ⚠️ **PC 对齐**（4 字节），`jalr` 要清最低位
- ⚠️ 先单周期，别一上来就流水线

---

## E6 · 简易运行时环境（5 h）

**问题**：裸机程序怎么知道"往哪个地址写就是输出一个字符"？

**答案**：抽象机器（AM）—— 一层极薄的 C 库，把 `putch()` 变成 `*(volatile char*)0xa00003f8 = ch`。

```c
// 极简 AM 雏形
void putch(char ch) { *(volatile uint8_t *)UART_ADDR = ch; }
void halt(int code) { *(volatile uint32_t *)HALT_ADDR = code; for(;;); }
```

**要理解**

- 链接脚本决定 `.text` 从 `0x80000000` 开始
- 启动代码（`start.S`）设栈指针 → 调 `main` → 退出时 `halt`
- 这就是后面 AM 的种子；D5 会正式学

**验收**
- [ ] 自己的核能跑「自己写的 AM 程序」并打印字符串
- [ ] 能画出「C 程序 → ELF → 二进制 → 你的核执行」的路径

---

## E7 · 简易总线和 SoC（10 h）

**为什么需要总线**：CPU 要跟 IMEM、DMEM、UART、计时器、键盘、VGA 说话。点对点连线会爆炸 → 用总线。

**学什么**

- 主设备（master）/ 从设备（slave）
- 地址译码（哪个地址段归哪个设备）
- 握手协议（valid/ready）
- 简单仲裁

**动手**：实现一个 SimpleBus，把 CPU + 存储器 + 一个 UART 接起来。

**验收**
- [ ] CPU 通过总线读 UART 状态寄存器
- [ ] 波形上能看到 valid 拉高 → ready 拉高的完整握手
- [ ] 能解释"如果 slave 永远不 ready 会怎样"

---

## E8 · 后端物理设计和流片准备（5 h）

**这一步你会第一次看到自己的设计变成版图。**

```
RTL ──yosys──▶ 门级网表 ──OpenROAD──▶ 布局 → 布线 ──▶ GDSII
```

**要记录的数据（写进 `e8/metrics.md`）**

| 指标 | 值 |
|---|---|
| Die Area | ____ µm² / mm² |
| Frequency | ____ MHz |
| Utilization | ____ % |
| Gate Count | ____ |
| WNS | ____ ns（必须 ≥ 0） |

**关键认知**

- 综合报的频率 ≠ 后端频率。后端还要算**走线延迟** + **PVT 极端条件余量**，通常低 30~50%
- 利用率越小 Die Area 越大 = 拼片越贵（面积直接等于钱）
- **有 latch 就不许流片** → 综合后查 `synth_stat.txt` 有没有 `DLL_X1/DLL_X2/DLH_X1/DLH_X2`

**验收**
- [ ] `*.gds` 产出，能在 KLayout 里打开看到版图
- [ ] metrics.md 五项都有值
- [ ] 综合日志无 latch、无严重 warning

---

## E9 · 提交入学答辩申请

**准备三样东西**

1. **代码仓库**（git log 连续、commit message 清楚）
2. **学习记录**（每 1~3 天一条，20 条以上）
3. **能演示的东西**：F5/F6 的 Logisim 电路 + E5 的核 + E8 的版图截图

**答辩形态**：简单聊，主要看**预学习完成度**和**对项目的热情度**，不是技术考试。

**会被问的典型问题（提前准备）**

- "F5 那个 CPU，一条 ADD 从取指到写回经过哪些部件？"
- "你 E5 的核为什么这么设计？如果加流水线，哪里会出问题？"
- "E8 布局布线时遇到了什么问题，怎么解决的？"
- "你打算做到哪个阶段？"
- "每周能投入多少小时？"（**别吹，说真实数**）

**通过后** → 进 D 阶段。

---

## E 阶段总结验收（G2 + G3）

- [ ] 有能跑 `cpu-tests` 的 RV32I 核
- [ ] 有 GDSII + 五项指标记录
- [ ] 有自动 PASS/FAIL 的 TB 模板
- [ ] 答辩通过（G3）

**自问**：现在给你一个开源核，你能看懂它的数据通路吗？
能 → 说明 E 阶段真的过了。不能 → 回去把 E5 重画一遍数据通路图。

---

## 产出物清单

```
03-E阶段/
├── e1-hdl/
│   ├── adder_param.sv
│   ├── fsm_seq101.sv
│   └── tb_template.sv          ← 复用整年的模板
├── e2-c/
│   ├── decode_insn.c
│   └── bitops.md
├── e3-env.md
├── e4-sim/
│   ├── Makefile
│   └── wave-notes.md
├── e5-core/
│   ├── rv32i_core.sv
│   └── 数据通路图.png
├── e6-am/
├── e7-soc/
│   └── simplebus.sv
├── e8-backend/
│   ├── metrics.md
│   └── layout.png
└── E9-答辩准备.md
```
