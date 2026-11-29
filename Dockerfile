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
# 注意：ubuntu:24.04 镜像自带 UID 1000 的 ubuntu 用户，
# 直接 useradd -u 1000 会失败，所以先复用/改名再建。
ARG UID=1000
RUN set -eux; \
    _u="$(getent passwd ${UID} | cut -d: -f1 || true)"; \
    if [ -n "${_u}" ]; then \
        usermod -l dev -d /home/dev -m "${_u}"; \
        groupmod -n dev "$(id -gn dev)" 2>/dev/null || true; \
    else \
        useradd -m -u ${UID} -s /bin/bash dev; \
    fi; \
    echo "dev ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

USER dev
WORKDIR /work

# 自检
RUN verilator --version && yosys -V && riscv64-linux-gnu-gcc --version | head -1

CMD ["/bin/bash"]
