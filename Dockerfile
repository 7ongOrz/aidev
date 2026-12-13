FROM golang:bookworm AS go-toolchain

FROM ubuntu:noble

ARG DEBIAN_FRONTEND=noninteractive

ENV TZ=America/Los_Angeles \
    LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8 \
    TERM=xterm-256color \
    COLORTERM=truecolor \
    PATH="/usr/local/go/bin:/root/.cargo/bin:${PATH}"

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# 基础依赖 + 常用工具（APT）
RUN set -eux; \
    apt-get update; \
    apt-get upgrade -y; \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        tzdata \
        locales \
        sudo \
        curl \
        wget \
        rsync \
        git \
        openssh-server \
        vim \
        zsh \
        tmux \
        file \
        entr \
        unzip \
        zip \
        pigz \
        less \
        gnupg \
        traceroute \
        iputils-ping \
        bind9-dnsutils \
        bubblewrap \
        mtr-tiny \
        htop \
        jq \
        yq \
        gh \
        git-lfs \
        p7zip-full \
        tree \
        net-tools \
        build-essential \
        python3 \
        python3-pip \
        python3-venv \
        procps \
        ripgrep \
        bat \
        zsh-autosuggestions \
        zsh-syntax-highlighting \
        zoxide \
        xclip; \
    ln -snf "/usr/share/zoneinfo/${TZ}" /etc/localtime; \
    echo "${TZ}" > /etc/timezone; \
    sed -i 's/# en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen; \
    locale-gen en_US.UTF-8; \
    update-locale LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8; \
    rm -f /etc/ssh/ssh_host_*; \
    apt-get clean; \
    rm -rf /var/cache/apt/archives/* /var/lib/apt/lists/*

# 安装 Oh My Zsh
RUN set -eux; \
    export ZSH="/root/.oh-my-zsh"; \
    git clone --depth=1 --single-branch https://github.com/ohmyzsh/ohmyzsh.git "$ZSH"

# 安装 lazygit（最新版，支持多架构）
ARG TARGETARCH
RUN set -eux; \
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*'); \
    case "${TARGETARCH}" in \
        amd64) ARCH="x86_64" ;; \
        arm64) ARCH="arm64" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" && exit 1 ;; \
    esac; \
    curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_Linux_${ARCH}.tar.gz"; \
    tar xf lazygit.tar.gz lazygit; \
    install lazygit /usr/local/bin; \
    rm lazygit lazygit.tar.gz; \
    lazygit --version

# 安装 Node.js（NodeSource 24.x）
RUN set -eux; \
    curl -fsSL https://deb.nodesource.com/setup_24.x | bash -; \
    apt-get install -y --no-install-recommends nodejs; \
    rm -rf /var/lib/apt/lists/*

# 安装 bun（官方脚本，系统路径）
ENV BUN_INSTALL=/usr/local/bun
RUN set -eux; \
    bash -lc 'curl -fsSL https://bun.sh/install | bash'; \
    ln -sf /usr/local/bun/bin/bun /usr/local/bin/bun; \
    bun --version

# 安装 nexttrace（官方一键脚本）
RUN set -eux; \
    curl -sL nxtrace.org/nt | bash; \
    nexttrace --version

# 安装 Neovim 最新版（Tarball，支持多架构）
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) ARCH="x86_64" ;; \
        arm64) ARCH="arm64" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" && exit 1 ;; \
    esac; \
    curl -L "https://github.com/neovim/neovim/releases/download/stable/nvim-linux-${ARCH}.tar.gz" \
        | tar -C /opt -xz; \
    ln -s "/opt/nvim-linux-${ARCH}/bin/nvim" /usr/local/bin/nvim; \
    nvim --version

# 安装 cc-switch-cli（官方预编译二进制，支持多架构）
RUN set -eux; \
    case "${TARGETARCH}" in \
        amd64) CC_SWITCH_ASSET="cc-switch-cli-linux-x64.tar.gz" ;; \
        arm64) CC_SWITCH_ASSET="cc-switch-cli-linux-arm64.tar.gz" ;; \
        *) echo "Unsupported architecture: ${TARGETARCH}" && exit 1 ;; \
    esac; \
    curl -L "https://github.com/saladday/cc-switch-cli/releases/latest/download/${CC_SWITCH_ASSET}" \
        -o /tmp/cc-switch.tar.gz; \
    tar -xzf /tmp/cc-switch.tar.gz -C /tmp cc-switch; \
    install -m 0755 /tmp/cc-switch /usr/local/bin/cc-switch; \
    rm -f /tmp/cc-switch /tmp/cc-switch.tar.gz; \
    cc-switch --version

# 安装 Rust（stable + wasm32 target）
ADD https://static.rust-lang.org/dist/channel-rust-stable.toml.sha256 /tmp/rust-stable.sha256
RUN set -eux; \
    rm -f /tmp/rust-stable.sha256; \
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --no-modify-path --default-toolchain stable --profile minimal; \
    rustup target add wasm32-unknown-unknown --toolchain stable; \
    rustc --version; \
    cargo --version

# 安装 Go（官方最新稳定版，支持多架构）
COPY --from=go-toolchain /usr/local/go /usr/local/go
RUN go version

# 安装 fzf（官方脚本，安装后清理缓存）
RUN set -eux; \
    git clone --depth 1 --single-branch https://github.com/junegunn/fzf.git ~/.fzf; \
    ~/.fzf/install --bin --no-update-rc; \
    install -m 0755 ~/.fzf/bin/fzf /usr/local/bin/fzf; \
    rm -rf ~/.fzf

# 当 dotfiles 有更新时自动破坏缓存
ADD https://api.github.com/repos/7ongOrz/dotfiles/commits?sha=main&per_page=1 /tmp/dotfiles-version.json
# 克隆 dotfiles 配置（nvim 和 tmux，包含子模块）
RUN set -eux; \
    rm -f /tmp/dotfiles-version.json; \
    git clone --depth=1 --recurse-submodules --shallow-submodules \
        https://github.com/7ongOrz/dotfiles.git /root/dotfiles; \
    mkdir -p /root/.config; \
    ln -s /root/dotfiles/nvim /root/.config/nvim; \
    ln -s /root/dotfiles/tmux /root/.config/tmux

# 预装 tmux 插件
RUN set -eux; \
    "${HOME}/.config/tmux/plugins/tpm/bin/install_plugins"

# 预装 Neovim 插件、Mason 工具和 TreeSitter parsers
RUN set -eux; \
    export DOCKER_BUILD=1; \
    nvim --headless "+Lazy! sync" +qa; \
    nvim --headless "+Lazy! load mason-tool-installer.nvim" "+MasonInstallAll" +qa; \
    nvim --headless \
        '+lua assert(require("nvim-treesitter").install(require("astrocore").config.treesitter.ensure_installed):wait(300000)); vim.cmd("qa")' \
        +cquit; \
    npm cache clean --force; \
    rm -rf "${HOME}/.cache/nvim" "${HOME}/.local/state/nvim"

# 安装 Rex（官方脚本，stable，支持多架构）
ADD https://blob.superlogical.com/api/releases/rex/stable /tmp/rex.json
RUN set -eux; \
    rm -f /tmp/rex.json; \
    curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --tarball --channel stable; \
    rex terminfo setup --system; \
    rex version

# AI CLI 分段安装，更新较频繁的包靠后，减少后续安装层缓存失效
# 安装 Pi 本体（插件在容器内手动安装）
ADD https://registry.npmjs.org/@earendil-works/pi-coding-agent/latest /tmp/pi-agent.json
RUN set -eux; \
    rm -f /tmp/pi-agent.json; \
    npm install -g --ignore-scripts @earendil-works/pi-coding-agent; \
    pi --version; \
    npm cache clean --force

# 安装 zcode
ADD https://registry.npmjs.org/zcode-app-cli/latest /tmp/zcode.json
RUN set -eux; \
    rm -f /tmp/zcode.json; \
    npm install -g zcode-app-cli; \
    npm cache clean --force

# 安装 Codex
ADD https://registry.npmjs.org/@openai/codex/latest /tmp/codex.json
RUN set -eux; \
    rm -f /tmp/codex.json; \
    npm install -g @openai/codex; \
    npm cache clean --force

# 安装 Claude Code
ADD https://registry.npmjs.org/@anthropic-ai/claude-code/latest /tmp/claude.json
RUN set -eux; \
    rm -f /tmp/claude.json; \
    npm install -g @anthropic-ai/claude-code; \
    npm cache clean --force

# 安装 Antigravity CLI（官方脚本，支持多架构）
ADD https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_${TARGETARCH}.json /tmp/agy.json
RUN set -eux; \
    rm -f /tmp/agy.json; \
    curl -fsSL https://antigravity.google/cli/install.sh | bash -s -- --dir /usr/local/bin; \
    agy --version; \
    rm -rf "${HOME}/.cache/antigravity"

# 安装 Ghostty terminfo
RUN --mount=type=bind,source=ghostty.terminfo,target=/tmp/ghostty.terminfo \
    tic -x -o /usr/share/terminfo /tmp/ghostty.terminfo

# Pi 插件默认配置
ENV PI_BG_FEATURES=process \
    PI_MEMORY_EXIT_SUMMARY=0

# 补齐 SSH 和 Rex 启动 zsh 时缺少的环境变量
RUN cat >> /etc/zsh/zshenv <<'EOF'

typeset -U path PATH
path=(/usr/local/go/bin "$HOME/.cargo/bin" $path)
export BUN_INSTALL="${BUN_INSTALL:-/usr/local/bun}"
export COLORTERM="${COLORTERM:-truecolor}"
export PI_BG_FEATURES="${PI_BG_FEATURES:-process}"
export PI_MEMORY_EXIT_SUMMARY="${PI_MEMORY_EXIT_SUMMARY:-0}"
EOF

COPY sshd.conf /etc/ssh/sshd_config.d/00-aidev.conf
COPY --chmod=0755 docker-entrypoint.sh /usr/local/bin/aidev-entrypoint
COPY .vimrc /root/.vimrc
COPY .zshrc /root/.zshrc

WORKDIR /root

# 切换默认 shell 为 zsh
RUN chsh -s /usr/bin/zsh root \
    && mkdir -p /etc/aidev \
    && ln -s /etc/aidev/zshenv /root/.zshenv

# 默认启动 SSH 服务
EXPOSE 22
ENTRYPOINT ["/usr/local/bin/aidev-entrypoint"]
CMD ["sshd"]
