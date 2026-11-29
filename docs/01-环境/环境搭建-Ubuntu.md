# 环境搭建 · Ubuntu（WSL2 / 原生 / 虚拟机）

> 官方支持的标准环境。有 Windows 机器就用 WSL2，最省事；有 Linux 机器就直接装。

---

## 一、Windows + WSL2（最主流）

```powershell
# PowerShell（管理员）
wsl --install -d Ubuntu-24.04
wsl --set-default-version 2
```

进 Ubuntu 后按下面「通用依赖」装。**代码一定要放 WSL 的文件系统里**（`~/ysyx`），不要放 `/mnt/c/...` —— 那里的 IO 慢 5~10 倍，编译和仿真会痛苦。

WSL 的额外配置（`C:\Users\<你>\.wslconfig`）：

```ini
[wsl2]
memory=16GB
processors=6
swap=8GB
```

---

## 二、通用依赖（Ubuntu 22.04 / 24.04）

```bash
sudo apt-get update && sudo apt-get install -y \
  build-essential git curl wget vim tmux \
  verilator gtkwave yosys \
  gcc-riscv64-linux-gnu g++-riscv64-linux-gnu binutils-riscv64-linux-gnu \
  device-tree-compiler \
  gdb bison flex \
  libsdl2-dev libreadline-dev \
  python3 python3-pip \
  zlib1g-dev libgoogle-perftools-dev \
  bc time
```

**版本检查（必须全绿）**

```bash
verilator --version          # 需 >= 5.0（22.04 是 4.2，见下方补丁）
riscv64-linux-gnu-gcc --version | head -1
yosys -V
gdb --version | head -1
```

Ubuntu 22.04 的 verilator 4.2 太旧，二选一：

```bash
# 选项 1：升级系统到 24.04（推荐）
sudo do-release-upgrade

# 选项 2：源码编译 verilator 5.x
sudo apt-get install -y autoconf flex bison ccache libfl2 libfl-dev numactl perl-doc help2man
git clone https://github.com/verilator/verilator.git ~/verilator-src
cd ~/verilator-src && git checkout v5.028
autoconf && ./configure && make -j"$(nproc)" && sudo make install
```

---

## 三、拉官方工作台

```bash
mkdir -p ~/ysyx && cd ~/ysyx
git clone https://github.com/OSCPU/ysyx-workbench.git
cd ysyx-workbench
cat README.md
```

⚠️ **初始化命令每期不同**，以当期讲义为准（例如 `/docs/2607/e/4.html`、`/docs/2607/d/1.html`）。不要照抄两年前的博客。

---

## 四、第一次跑通（分阶段验证，别一次全装）

按这个顺序逐个验证，出问题好定位：

```bash
# ① C 工具链
echo 'int main(){return 0;}' > t.c && gcc t.c -o t && ./t && echo "gcc OK"

# ② RISC-V 交叉编译
riscv64-linux-gnu-gcc -march=rv32e -mabi=ilp32e -c /dev/null -o /dev/null 2>/dev/null \
  && echo "rv32e OK" || echo "rv32e 不支持（正常，用 rv32im 测）"
echo 'int main(){return 0;}' > t.c && riscv64-linux-gnu-gcc t.c -o t.rv && file t.rv

# ③ Verilator
echo 'module t; initial $display("verilator OK"); endmodule' > t.v
verilator --binary -j 0 t.v && ./obj_dir/Vt

# ④ Yosys
yosys -p "read_verilog t.v; synth; stat"

# ⑤ GTKWave / Surfer
gtkwave --version
```

---

## 五、目录建议

```
~/ysyx/
├── ysyx-workbench/      # 官方框架（用官方脚本初始化）
├── my-notes/            # 自己的笔记（可与本仓库同步）
└── backup/              # 定期打包，防 VM 崩
```

**每天收工一条命令**：

```bash
cd ~/ysyx && tar czf ~/ysyx-backup-$(date +%m%d).tgz --exclude='obj_dir' --exclude='build' ysyx-workbench
```

---

## 六、常见报错速查

| 现象 | 原因 | 解决 |
|---|---|---|
| `verilator: command not found` | 没装 / PATH 问题 | `sudo apt install verilator`，或源码装后 `sudo make install` |
| `verilator: Unsupported: --binary` | 版本 4.2 | 升级到 5.x |
| `cannot find -lSDL2` | NVBoard 缺 SDL2 | `sudo apt install libsdl2-dev` |
| `riscv64-linux-gnu-gcc: No such file` | 缺交叉工具链 | `sudo apt install gcc-riscv64-linux-gnu` |
| 仿真巨慢 / 磁盘满 | 中间文件堆积 | `make clean`；把 `obj_dir`、`build` 加进 `.gitignore` |
| WSL 里编译卡死 | 代码在 `/mnt/c` | 移到 `~/ysyx` |
| `Permission denied` 跑脚本 | 没执行权限 | `chmod +x script.sh`（别 `chmod 777`） |
| OpenROAD 段错误 | 内存不足 | 提内存到 16~32 GB，或减小设计规模 |

---

## 七、不想装本地环境

用本仓库的 Docker / DevContainer：

```bash
docker build -t ysyx-env -f Dockerfile .
docker run --rm -it -v "$PWD:/work" ysyx-env bash
```

或用官方提供的云端 EDA 平台（E8 / D6 后端章节会提到，适合不想本地装 OpenROAD 的）。
