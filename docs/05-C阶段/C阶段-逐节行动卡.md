# C 阶段：54 h · 逐节行动卡

> 官方定位：**C 阶段 = 大二上水平**。核心词：**链接、设备、调试、总线、SoC**。
> 讲义：https://ysyx.oscc.cc/docs/2607/c/1.html （C1~C6）

---

## 这一阶段在干什么

D 阶段你有了「一个能跑测试的核」。C 阶段要把它变成「**一台计算机**」：
能接键盘、能显示画面、能通过总线访问一堆设备、能跑真实的程序。

```
   CPU  ──总线──┬── IMEM
                ├── DMEM
                ├── UART   （串口输出）
                ├── Timer  （时钟中断）
                ├── Keyboard
                └── VGA    （显示）
```

---

## C1 · ELF 文件和链接（2 h）

D1 学过的加深版。**这一节短但关键：链接脚本决定了你的程序能不能被跑起来。**

```ld
/* 一个极简链接脚本 */
ENTRY(_start)
SECTIONS {
  . = 0x80000000;
  .text : { *(.text) }
  .rodata : { *(.rodata*) }
  .data : { *(.data) }
  .bss : { *(.bss*) }
  _end = .;
}
```

**必须理解**
- 为什么需要链接脚本（裸机没有 OS 帮你加载）
- `.bss` 的"零初始化"由谁做（启动代码，不是加载器）
- 符号（`_start`, `_end`）怎么在 C 里变成变量

**验收**
- [ ] 能写一个链接脚本把自己的程序放到指定地址
- [ ] 能解释 `.data` 和 `.bss` 在 ELF 文件里的体积差异

---

## C2 · 设备和输入输出（10 h）

**要做的四类设备**

| 设备 | 地址映射（示意） | 难度 | 要点 |
|---|---|---|---|
| **串口 UART** | 写 `TX` 寄存器即输出 | ⭐ | 先做这个，它就是你的 `printf` |
| **时钟 Timer** | 读 `RTC` / 写比较值 | ⭐⭐ | 后面接中断（B 阶段） |
| **键盘 Keyboard** | 读 keydown/keyup | ⭐⭐ | 队列缓冲 |
| **VGA** | 写 framebuffer | ⭐⭐⭐ | 双缓冲、扫描同步 |

**NVBoard**：官方提供的板卡仿真 —— 用 SDL2 把 VGA/键盘/开关"接"到你的 Verilator 仿真上，**不需要真 FPGA 板**。

```bash
# 官方工作台一般自带
make run    # 会弹出 NVBoard 窗口
```

**实现要点**
- 设备是"**内存映射**"：`inb(addr)` / `outb(addr, val)` 就是一次总线读写
- **有状态的设备**（键盘队列、VGA 帧）需要"写后读一致"考虑
- 别忘了给设备加"就绪/状态"寄存器，否则 CPU 会读到脏数据

**验收**
- [ ] 能通过 UART 打印 `Hello, SoC!`
- [ ] 能在 NVBoard 窗口里看到 VGA 画面（哪怕是纯色块或一个方块移动）
- [ ] 按键能在终端打印扫描码

---

## C3 · 调试技巧（2 h）

**四个层次的调试**

| 层次 | 工具 | 什么时候用 |
|---|---|---|
| 软件逻辑 | `printf` / NEMU 对比 | "结果不对但没崩" |
| 指令级 | 自己的调试器 `si` + `info r` | "不知道哪条指令错了" |
| 信号级 | 波形 | "指令对了但硬件行为不对" |
| 协议级 | 波形看握手 | "总线上数据丢了" |

**黄金方法：对拍（differential testing）**

```
同一个程序 → NEMU 跑一遍 → 记录每步 PC/寄存器
           → NPC  跑一遍 → 记录每步 PC/寄存器
           → diff     → 第一个不同的地方就是 bug 现场
```

**一定要写这个工具**（一次投入，用一整年）：

```bash
./nemu --diff --max-steps 100000 > nemu.trace
./npc  --diff --max-steps 100000 > npc.trace
diff nemu.trace npc.trace | head -20
```

**验收**
- [ ] 有自己的 `--diff` 对拍脚本，能自动定位"第 N 步开始 diverged"
- [ ] 能用波形确认"总线握手成功"

---

## C4 · 总线（10 h）

**学两个协议，一个用**

| 协议 | 特征 | 何时用 |
|---|---|---|
| **SimpleBus** | 简单 valid/ready，单拍 | 教学、自用 SoC |
| **AXI4** | 5 通道（AW/W/B/AR/R）、突发传输、ID | 接 ysyxSoC、真实 IP |

**SimpleBus 最小语义**

```
master: addr, len, size, wdata,  wstrb, valid  ──▶
slave :                                    ready ──▶
slave : rdata                            valid ──▶
master:                                  ready ──▶
```

**必须搞懂的坑**
- `valid` 和 `ready` 同时为高的那一拍才叫"传输完成"
- 一旦 `valid` 拉高，**在握手完成前不能撤销**，地址/数据也不能变
- slave 慢 → master 必须等（不能假设一拍完成）
- 多个 slave → 地址译码 + 仲裁

**验收**
- [ ] 波形上能指出一次完整读传输的握手点
- [ ] 能解释"master 在 waiting 状态为什么不能改 addr"
- [ ] 地址译码正确（越界访问要能报错，而不是静默读到垃圾）

---

## C5 · SoC 计算机系统（30 h）← **C 阶段最重**

**目标**：搭出一个"能跑真实程序"的 SoC。

**两部分**

1. **你自己的部分**：CPU + 总线 + 设备接口
2. **官方 `ysyxSoC`**：提供 Flash、UART、GPIO、VGA、PS/2 等一整套外设 + AXI 互联，你只需把自己的核挂上去

**集成检查清单**

- [ ] CPU 顶层端口与 ysyxSoC 期望的接口一致（时钟、复位、AXI 或 SimpleBus）
- [ ] 中断信号接好
- [ ] 地址映射与 AM 里的设备地址一致
- [ ] 复位后第一条指令地址正确（通常是 `0x30000000` 走 Flash 或 `0x80000000` 走内存）
- [ ] 跑通 SoC 级测试（官方提供）

**验收**
- [ ] ysyxSoC + 你的 CPU 能跑 AM 程序
- [ ] NVBoard 上能看到画面、能按键
- [ ] 综合后时序收敛

**踩坑**
- ⚠️ **地址映射错一位** → 表现是"程序跑飞"或"读到 0xdeadbeef"
- ⚠️ **复位极性搞反** → 上电后 PC 一直 0
- ⚠️ **AXI 的 ID 处理**：多个 outstanding 请求时，响应必须带正确 ID 回给对应 master

---

## C6 · C 阶段流片准备

1. 确认面积在预算内
2. 跑 `scripts/check_tapeout.sh`
3. 提交 SoC 级测试报告

见 `docs/08-流片/`。

---

## C 阶段总结验收（G5）

- [ ] AM 程序能跑带设备的完整系统
- [ ] 总线协议在波形上正确
- [ ] ysyxSoC 集成完成
- [ ] 有对拍工具并实际用它定位过 bug
- [ ] 时序收敛

---

## 产出物清单

```
05-C阶段/
├── c1-linker/
│   └── link.ld
├── c2-io/
│   ├── uart.sv
│   ├── vga.sv
│   └── keyboard.sv
├── c3-debug/
│   ├── diff.sh              ← 对拍脚本（核心资产）
│   └── debug-playbook.md
├── c4-bus/
│   ├── simplebus.sv
│   └── 握手时序图.png
├── c5-soc/
│   ├── soc_top.sv
│   └── 地址映射表.md
└── c6-tapeout-prep.md
```
