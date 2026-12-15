//! 开发构建的动态链接入口，不提供业务接口。

#[cfg(not(all(target_os = "windows", target_pointer_width = "64")))]
compile_error!("This application supports Windows x64 only");

#[cfg(feature = "dev")]
use {bevy as _, bevy_widgetry as _};
