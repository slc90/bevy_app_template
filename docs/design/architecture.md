# 当前架构

- `app/`：可执行程序、配置、日志装配与窗口。
- `crates/assets/`：应用 Asset 的统一所有者，公开 `AppAssetPlugin`，可供其他 Crate 使用。资源目录为 `crates/assets/src/assets/`，插件不执行资源加载。
- `crates/test_utils/`：共享测试与 Benchmark 工具，仅供测试或 Benchmark 使用。
- `bevy_widgetry`：Git 默认分支依赖，提供窗口、UI Scale 和 App Logging 等能力。
- `bevy_brp_runtime`：Git 默认分支依赖。应用启用 `brp` 且配置开启服务时，在 Bevy 的窗口插件之后注册 `BrpRuntimePlugin`。Runtime 负责调试窗口的后台显示和焦点管理，详见[BRP 调试窗口](../features/README.md#brp-调试窗口)。
- `crates/dev_link/`：应用通过 `dev-link` 可选依赖此 dylib，开启其 `dev` 后聚合 Widgetry 和动态链接的 Bevy。默认成员仅为 `app`，Workspace 全量检查仍覆盖所有成员。
