# 功能文档

这里记录后续实际实现的业务和技术能力、可观察行为、公开契约以及已知限制。

- [新项目的 Git 提交检查](git-hooks.md)：生成项目时自动启用 Rust 格式和严格 Clippy 检查。

## 构建模式

生成项目后在根目录使用 `cargo dev`，同时启用 `dev-link` 和 `brp`。只需要其中一项时使用 `cargo run --features dev-link` 或 `cargo run --features brp`。仅编译了 BRP 的应用才会根据 `brp_enabled`（默认开启）和 `brp_port` 注册插件；所有模式共用原配置与校验规则。

普通 `cargo run` 和 `cargo build --release` 默认不带开发动态库与 BRP。Release 使用 Thin LTO 和单个代码生成单元。Profile 不会关闭显式选择的 Feature，不要用 `--all-features` 或 `--workspace` 打包。应用仍依赖 Windows 系统库。

在可用 `dumpbin` 的 VS 开发者 PowerShell 7 中运行 `./tests/verify-release.ps1`，构建默认发布程序并检查依赖图和 EXE 的直接 DLL 导入。
