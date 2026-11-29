# 环境搭建 · macOS（Apple Silicon）

> 目标：在 M 系列 Mac 上跑通一生的官方工作流（`ysyx-workbench` + Verilator + RISC-V 交叉编译 + 综合/布局布线）。
> **官方只对 Ubuntu 提供支持**，所以主线方案是「在 Mac 上开一个 Ubuntu 环境」，别硬刚原生 macOS。

---

## 方案对比（先选一个，别纠结）

| 方案 | 是什么 | 优点 | 缺点 | 推荐度 |
|---|---|---|---|---|
| **A. Lima（Ubuntu 24.04 VM，命令行）** | 轻量 Linux 虚拟机，无 GUI | 官方同款 Ubuntu；原生 arm64 性能；`limactl shell` 一条命令进；免费 | 无 GUI（但我们本来就不需要） | ⭐⭐⭐⭐⭐ |
| B. UTM / Parallels（Ubuntu 桌面 VM） | 完整桌面虚拟机 | 有图形界面，可跑 GTKWave 图形版 | 占内存/磁盘，慢一点 | ⭐⭐⭐⭐ |
| C. Docker（linux/arm64） | 容器 | 启动快、干净、可复现 | 容器内 GTKWave 要 X11 转发；持久化要挂卷 | ⭐⭐⭐ |
| D. 原生 macOS + Homebrew | 直接装 verilator/yosys | 无虚拟化损耗，编辑器体验好 | RISC-V 交叉工具链要自己折腾；官方脚本（Makefile / shell）有 Linux 假设，会踩坑 | ⭐⭐ |

**结论：主线用 A（Lima），需要看波形时用 `gtkwave` 导出的 `.vcd` 拉到 Mac 上用 [Surfer](https://surfer-project.org/) / GTKWave Mac 版看，或临时开 B。**

---

## 方案 A：Lima + Ubuntu 24.04（推荐）

### 1. 安装 Lima

```bash
brew install lima
```

### 2. 起一个 Ubuntu 24.04 虚拟机

```bash
limactl start --name=ysyx template://ubuntu-24.04 --tty=false
```

如果要调资源（编译 + 综合比较吃内存），先写配置再起：

```yaml
# ~/.lima/ysyx/lima.yaml  ← 先 `limactl start --name=ysyx --set ...` 或手建目录再放
cpus: 6
memory: 16GiB
disk: 60GiB
mounts:
  - location: "/Users/Zhuanz1/Desktop"
    writable: true
```

> macOS 的 Desktop / Documents 默认可能要授权，第一次 `limactl shell ysyx` 会提示，点允许。

### 3. 进虚拟机

```bash
limactl shell ysyx
# 以后就用这个命令进，工作目录 /Users/Zhuanz1/Desktop 已挂载
```

### 4. 在虚拟机里装依赖

```bash
sudo apt-get update
sudo apt-get install -y \
  build-essential git curl wget vim tmux \
  verilator gtkwave \
  yosys \
  gcc-riscv64-linux-gnu g++-riscv64-linux-gnu binutils-riscv64-linux-gnu \
  device-tree-compiler \
  gdb bison flex \
  libsdl2-dev libreadline-dev \
  python3 python3-pip \
  zlib1g-dev libgoogle-perftools-dev

# 检查版本（verilator 需 >= 5.0，24.04 自带 5.0.2 刚好够）
verilator --version
riscv64-linux-gnu-gcc --version | head -1
yosys -V
```

### 5. 拉官方工作台

```bash
mkdir -p ~/ysyx && cd ~/ysyx
git clone https://github.com/OSCPU/ysyx-workbench.git
cd ysyx-workbench
git log --oneline | head -5
```

### 6. 跑通第一个仿真

```bash
# 官方工作台的初始状态需要先 init（按讲义当期说明操作，各期脚本略有差异）
ls
cat README.md      # ← 一定先读，不同期次的初始化命令不同
```

> ⚠️ `ysyx-workbench` 的目录结构和初始化脚本**每期会变**。以你报名那一期的讲义（`/docs/2607/e/4.html` 等）为准，别照抄老博客。

### 7. 停下 / 重开

```bash
limactl stop ysyx     # 停（保留磁盘内容）
limactl start ysyx    # 再开
limactl list          # 看状态
```

---

## 方案 C：Docker（备用 / CI 用）

仓库自带 `Dockerfile` 和 `.devcontainer/`，可直接用：

```bash
cd ysyx-full-plan
docker build -t ysyx-env -f Dockerfile .
docker run --rm -it -v "$PWD:/work" -v "$HOME/ysyx-src:/src" ysyx-env bash
```

VS Code / Cursor 打开本仓库会提示「Reopen in Container」，直接进容器，编辑器体验最好。

---

## 方案 D：原生 macOS（懂的再用）

```bash
brew install verilator yosys gtkwave dtc sdl2
# RISC-V 工具链（Homebrew 有 riscv64-elf-gcc；需要 linux-gnu ABI 的要自己编或用 xpack）
brew install riscv64-elf-gcc

# 系统 Verilog 仿真能用，但官方 Makefile 里的 riscv64-linux-gnu-* 前缀要改成 riscv64-elf-*
```

**会踩的坑**：

- 官方脚本大量假设 Linux（`/proc`、`apt`、`sed -i` 语义差异）
- NVBoard 依赖 SDL2，macOS 上要 `brew install sdl2`，链接路径不同
- yosys / OpenROAD 生态在 macOS arm64 上缺失或不完整，**后端物理设计基本只能回 VM**
- 结论：**只适合改 RTL + 跑 Verilator 仿真这一段**

---

## 显示 / 波形怎么看（重点）

Verilator 生成 `.vcd` / `.fst`，有几个选择：

| 工具 | 平台 | 说明 |
|---|---|---|
| **Surfer** | macOS 原生 | 现代波形查看器，官网下载（[surfer-project.org](https://surfer-project.org/)），比 GTKWave 好用得多 |
| GTKWave | VM 内 / Mac 版 | 老牌，能用 |
| VS Code + WaveTrace 插件 | 跨平台 | 轻量，适合快速看几条信号 |

```bash
# 仿真里打开 trace（官方工作台一般已有开关）
make sim TRACE=1
open -a Surfer build/*.vcd     # 在 Mac 侧直接打开
```

---

## 磁盘与性能参考

| 项 | 大小 / 数值 |
|---|---|
| Ubuntu 24.04 VM 基础镜像 | ~3 GB |
| apt 依赖装完 | ~6 GB |
| ysyx-workbench + 构建产物 | 2~5 GB |
| OpenROAD 物理设计中间文件 | 每个设计 1~5 GB |
| 建议磁盘 | **60 GB 起** |
| 建议内存 | **16 GB**（布局布线 32 GB 更舒服） |
| 建议 CPU | 4 核以上（M1 起可用，M2 Pro/M3 Pro 快很多） |

---

## 常见问题

**Q: Verilator 版本太老怎么办？**
Ubuntu 22.04 自带 4.2，缺 5.x 特性。要么用 24.04（5.0.2），要么源码编：
```bash
sudo apt-get install -y git help2man perl python3 make autoconf g++ flex bison ccache libgoogle-perftools-dev numactl perl-doc libfl2 libfl-dev zlib1g zlib1g-dev
git clone https://github.com/verilator/verilator && cd verilator && git checkout v5.0xx
autoconf && ./configure && make -j$(nproc) && sudo make install
```

**Q: `riscv64-linux-gnu-gcc` 找不到？**
确认装了 `gcc-riscv64-linux-gnu`。有些讲义要求 `riscv64-unknown-elf-` 前缀，改 `AM_HOME` 下的 Makefile 变量即可。

**Q: VM 里看不到 Mac 的文件？**
Lima 默认挂载 `$HOME`，Desktop/Documents 需要授权。工作代码建议放 `~/ysyx`（VM 内），用 git 同步，别放挂载盘 —— 挂载盘的 IO 慢，编译会明显变慢。

**Q: 要不要买 FPGA 板？**
不要。前 4 个阶段全是仿真，NVBoard 就能看到 VGA。等到真出片再看官方板卡。
