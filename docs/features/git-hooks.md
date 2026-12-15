# 新项目的 Git 提交检查

在 PowerShell 7 中直接用 `cargo generate` 创建项目：

```powershell
cargo generate --git https://github.com/slc90/bevy_app_template.git --name my-app --allow-commands --no-workspace
```

使用本地模板时，可将 `--git <URL>` 换成 `--path <模板目录>`。项目默认生成到当前目录下；需要指定其他输出父目录时，传 `--destination <目录>`。`--no-workspace` 避免把新项目加入父目录的 Cargo Workspace。

模板的生成 hook 会在新项目目录初始化 Git，并为新仓库设置 `core.hooksPath=.githooks`。`--allow-commands` 是本次命令明确授权执行模板脚本，不会弹出确认；只对你信任的模板使用。生成到现有目录的 `--init` 模式不自动配置 Git。此模板的普通新项目生成始终会初始化 Git，不适用 `--vcs none`。需要 Git for Windows、PowerShell 7、`cargo-generate`（已验证 0.26.0），以及当前 Rust 工具链中的 `rustfmt` 和 `clippy` 组件。

如果不想每次输入 `--allow-commands`，可以在个人 Cargo 配置（通常是 `~/.cargo/config.toml`）的 `[alias]` 表添加一个只针对此模板的别名：

```toml
[alias]
bevy-new = [
  "generate",
  "--git",
  "https://github.com/slc90/bevy_app_template.git",
  "--allow-commands",
  "--no-workspace",
]
```

之后运行 `cargo bevy-new --name my-app` 即可。

每次 `git commit` 先检查已跟踪文件是否有未暂存的改动；如果有，先暂存或暂时收起这些改动再提交。这样可以避免工作区中的修复掩盖暂存区里的问题。之后 `pre-commit` 用 Taplo CLI（`cargo install taplo-cli --locked`）检查所有已跟踪的 TOML 格式，再按暂存路径选择检查。纯文档提交跳过以下两项；Rust 源码、Cargo.toml 或根目录 rust-toolchain 配置变动触发两项。rustfmt 配置单独触发第一项，根目录 Cargo.lock、.cargo/config、.cargo/config.toml 或 Clippy 配置单独触发第二项。

1. `cargo fmt --all -- --check`：检查 Rust 格式，不修改文件；失败时不再运行 Clippy。
2. `cargo clippy --workspace --all-targets -- -D warnings`：检查整个 Workspace 的所有目标，把警告视为错误。首次运行可能需要获取并编译依赖。

任一步失败都会中止提交。Cargo 检查仍读取工作区，因此还可能受到未跟踪文件的影响。Hook 是本地保护，不代替远端 CI。

重新克隆一个已生成的项目，或使用 `--init` 生成到一个已有仓库时，脚本会随项目文件存在，但不会自动设置 Git 本地配置。需要启用时在项目根目录执行：

```powershell
git config --local core.hooksPath .githooks
```
