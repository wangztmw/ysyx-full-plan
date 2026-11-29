# 一生一芯开发环境镜像
# 用法：
#   docker build -t ysyx-env .
#   docker run --rm -it -v "$PWD:/work" -v "$HOME/ysyx-src:/src" ysyx-env bash
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential git curl wget vim tmux less sudo \
        verilator gtkwave yosys \
        gcc-riscv64-linux-gnu g++-riscv64-linux-gnu binutils-riscv64-linux-gnu \
        device-tree-compiler \
        gdb bison flex autoconf \
        libsdl2-dev libreadline-dev \
        python3 python3-pip \
        zlib1g-dev libgoogle-perftools-dev \
        bc time tree file \
    && rm -rf /var/lib/apt/lists/*

# 非 root 用户（避免挂载目录里生成 root 文件）
ARG UID=1000
ARG GID=1000
RUN groupadd -g ${GID} dev 2>/dev/null || true \
    && useradd -m -u ${UID} -g ${GID} -s /bin/bash dev \
    && echo "dev ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

USER dev
WORKDIR /work

# 自检
RUN verilator --version && yosys -V && riscv64-linux-gnu-gcc --version | head -1

CMD ["/bin/bash"]
