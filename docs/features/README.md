# 功能文档

这里记录后续实际实现的业务和技术能力、可观察行为、公开契约以及已知限制。

- [新项目的 Git 提交检查](git-hooks.md)：生成项目时自动启用 Rust 格式和严格 Clippy 检查。

## 默认字体

生成的应用使用 Widgetry 内置的微光黑（Lumi Stellune）和 Noto Color Emoji 回退字体，无需在系统安装或在应用中另存字体。显式指定字体的文本不受影响。分发应用时，请附带所用 Widgetry 版本中 [两款字体的许可文件](https://github.com/slc90/bevy_widgetry/tree/main/crates/asset/LICENSES)。

## 构建模式

生成项目后在根目录使用 `cargo dev`，同时启用 `dev-link` 和 `brp`。只需要其中一项时使用 `cargo run --features dev-link` 或 `cargo run --features brp`。仅编译了 BRP 的应用才会根据 `brp_enabled`（默认开启）和 `brp_port` 注册插件；所有模式共用原配置与校验规则。

普通 `cargo run` 和 `cargo build --release` 默认不带开发动态库与 BRP。Release 使用 Thin LTO 和单个代码生成单元。Profile 不会关闭显式选择的 Feature，不要用 `--all-features` 或 `--workspace` 打包。应用仍依赖 Windows 系统库。

在可用 `dumpbin` 的 VS 开发者 PowerShell 7 中运行 `./tests/verify-release.ps1`，构建默认发布程序并检查依赖图和 EXE 的直接 DLL 导入。

## BRP 调试窗口

用 `cargo dev` 或 `cargo run --features brp` 启动且 `brp_enabled` 为 `true` 时，主窗口和新开的辅助窗口默认显示在当前前台窗口之后，不抢焦点，也不置顶。通过 Bevy 重新显示、最大化、最小化或还原后台窗口时，前台应用保留焦点。需要手动操作时，点击应用窗口即可聚焦。

需要关闭后台策略并请求前台启动时，按启动方式选择设置。

- **PowerShell** 中先执行 `$env:BRP_EXTRAS_WINDOW_FOCUSED = 'true'`，再运行 `cargo dev`。执行 `Remove-Item Env:BRP_EXTRAS_WINDOW_FOCUSED` 可恢复当前会话的默认行为。
- **MCP** 的 `brp_launch` 接受 `"activate_window": true`。该参数默认是 `false`，优先于环境变量。

普通 `cargo run`、单独启用 `dev-link` 或关闭 `brp_enabled` 时，窗口按应用自身设置显示。全屏窗口和宿主直接调用原生窗口 API 的行为不受 BRP 后台策略控制。

新项目首次解析依赖时会获取 `bevy_brp` 默认分支。已有项目若仍锁定在引入后台显示的 `cf982102` 之前，可在项目根目录执行 `cargo update -p bevy_brp_runtime`，再用 `cargo dev` 启动。
