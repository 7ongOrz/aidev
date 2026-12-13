# Personal Dev Container (Ubuntu Noble + Zsh)

这是我的个人开发容器配置，仅自用，不保证通用性与兼容性。内容尽量克制，方便我自己发布与拉取使用。

## 特性

- 基础镜像：Ubuntu 24.04 (noble)，默认美国英文环境 `en_US.UTF-8`，时区 `America/Los_Angeles`。
- 包管理：APT（`ripgrep`/`bat`/`zoxide`/`zsh-plugins` 等）、NodeSource（Node 24/npm）、官方脚本（bun、nexttrace、fzf、lazygit）。
- Rust：预装最新 stable 最小工具链及 `wasm32-unknown-unknown` 编译目标。
- Go：从官方镜像预装最新稳定版。
- 编辑器：内置最新版 Neovim（Tarball），配置 AstroNvim，包含 Mason 所需运行时（Python）。
- 终端复用器：tmux（配置来自个人 dotfiles）和 Rex（官方 stable 版）。
- 默认启动 OpenSSH 服务，root 的登录 Shell 为 zsh（Oh My Zsh）。
- 构建发布：支持本地构建，也可用 GitHub Actions 推送到 GHCR 以便拉取。
- 额外 CLI：全局安装 `@openai/codex`、`@anthropic-ai/claude-code`、`zcode-app-cli` 与 Pi（`@earendil-works/pi-coding-agent`），通过官方脚本安装 Antigravity CLI（`agy`）。

## 主要文件

- `Dockerfile`：镜像定义（无代理、无字体）。
- `docker-entrypoint.sh` 和 `sshd.conf` 用于启动和配置 SSH 服务。
- `.zshrc`、`.vimrc`：根目录下的个人配置，构建时复制到容器中。
- `.dockerignore`：裁剪构建上下文。
- `.github/workflows/docker.yml`：CI 构建并推送到 `ghcr.io/<owner>/<repo>`。

## 本地构建与运行

- 构建：`docker build --pull -t <repo>:latest .`
- 临时进入 zsh 可运行 `docker run -it --rm <repo>:latest zsh`。
- 挂载本地目录并进入 zsh 可运行 `docker run -it --rm -v "$(pwd):/workspace" <repo>:latest zsh`。
- 如需沿用当前终端类型，可用 `docker exec -it -e TERM <容器名> zsh` 进入容器。
- 指定 bash：`docker run -it --rm --entrypoint /bin/bash <repo>:latest`
- 一次性命令：`docker run --rm <repo>:latest -lc 'node -v'`

### SSH

```bash
docker run -itd -p 2222:22 --name ai ghcr.io/7ongorz/aidev:latest
docker exec -it ai passwd root
```

SSH 仅允许 root 密码登录。`-p 2222:22` 默认绑定宿主机所有地址，请限制入站来源。

## Pi agent

Pi 本体安装命令（镜像已预装）：

```bash
npm install -g --ignore-scripts @earendil-works/pi-coding-agent
```

如需持久化 Pi 插件、配置、技能和会话，可在启动容器时添加 `-v "$HOME/.pi:/root/.pi"`。

首次在容器内安装插件：

```bash
pi install npm:pi-open-tui
pi install npm:@juicesharp/rpiv-ask-user-question
pi install npm:pi-web-access
pi install npm:pi-background-tasks
pi install npm:pi-context-view
pi install npm:@narumitw/pi-usage
pi install npm:@upstash/context7-pi
pi install npm:pi-memory
```

安装或更新插件后重启 Pi。进入项目目录运行 `pi`，通过 `/login` 配置模型服务，使用 `/model` 选择模型。

- `pi list`：查看已配置的插件。
- `pi config`：管理加载的插件资源。
- `pi update`：更新 Pi 本体。
- `pi update --extensions`：更新插件，插件不随镜像自动更新。
- `/open-tui`：在 Pi 内调整界面、设置语言和图标；终端图标显示异常时可选择 ASCII。
- `/bg <命令>`：启动后台 shell 任务；用 `/jobs` 查看任务，`/logs <任务 ID>` 查看输出。

镜像设置 `PI_BG_FEATURES=process`，安装 `pi-background-tasks` 后仅启用后台进程管理。

Context7 插件无需 API Key 即可使用（按 IP 限速）。如需更高额度，可在 [Context7 控制台](https://context7.com/dashboard)生成 Key，在启动 Pi 的环境中设置 `CONTEXT7_API_KEY`。

技能放在 `~/.pi/agent/skills/<名称>/SKILL.md`。

安装和管理方式见 [Pi 官方快速开始](https://pi.dev/docs/latest/quickstart)及[包管理文档](https://pi.dev/docs/latest/packages)。

## 通过 GHCR 使用

- 推送到 `master` 分支得到 `:latest`，打 tag 得到对应版本。
- 登录：`echo <GITHUB_TOKEN> | docker login ghcr.io -u <USERNAME> --password-stdin`
- 拉取：`docker pull ghcr.io/<owner>/<repo>:latest`

## 常用操作（小抄）

- 覆盖入口为 bash：`docker run -it --rm --entrypoint /bin/bash ghcr.io/<owner>/<repo>:latest`
- 一次性命令（不依赖 `.zshrc`）：`docker run --rm ghcr.io/<owner>/<repo>:latest -lc 'node -v'`
- 一次性命令（需要加载 `.zshrc`）：`docker run --rm ghcr.io/<owner>/<repo>:latest -lic 'your cmd'`
  - 说明：`-l` 登录 shell，读登录文件；`-i` 交互，读 `.zshrc`；`-c` 执行字符串命令。
  - Neovim：配置位于 `~/.config/nvim`（AstroNvim），已安装 Mason 所需的 Python 运行时
  - tmux：配置位于 `~/.config/tmux`
  - 更新配置：`cd ~/dotfiles && git pull && git submodule update --remote`
  - Python：APT 安装 python3/pip/venv（支持 Mason 安装 Python 工具）
  - Node/npm：来自 NodeSource（Node 24.x）
  - yq：APT 安装，YAML 处理工具
  - zoxide：APT 安装，Oh My Zsh 插件启用
  - fzf：官方脚本安装，Oh My Zsh 插件启用
  - lazygit：官方最新版安装，终端 Git UI 工具
  - bun：官方脚本安装并放到 `/usr/local/bin/bun`
  - nexttrace：官方一键脚本安装

## 说明

- 这是私人配置，随时调整，不提供支持与稳定性承诺。
- 未内置字体与代理。如需图标与字体效果，请在宿主机终端自行配置；网络代理请在容器内按需手动设置。
