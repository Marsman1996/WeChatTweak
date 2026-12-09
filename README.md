# WeChatTweak

[![README](https://img.shields.io/badge/GitHub-black?logo=github&logoColor=white)](https://github.com/sunnyyoung/WeChatTweak)
[![README](https://img.shields.io/badge/Telegram-black?logo=telegram&logoColor=white)](https://t.me/wechattweak)
[![README](https://img.shields.io/badge/FAQ-black?logo=googledocs&logoColor=white)](https://github.com/sunnyyoung/WeChatTweak/wiki/FAQ)

A command-line tool for tweaking WeChat.

## 功能

- 阻止消息撤回
- 阻止自动更新
- 客户端多开

## 安装&使用

```bash
# 安装
brew install sunnyyoung/tap/wechattweak

# 更新
brew upgrade wechattweak

# 执行 Patch
wechattweak patch

# 查看所有支持的 WeChat 版本
wechattweak versions
```

### 从源码适配微信构建 270416

本仓库的 `config.json` 包含构建 `270416` 的防撤回和屏蔽更新补丁，支持 arm64 和 x86_64。
在仓库目录中执行以下命令，使用本地配置检查版本并应用补丁。执行补丁前请退出微信。

```bash
swift build -c release
.build/release/wechattweak versions --config ./config.json
.build/release/wechattweak patch --config ./config.json --app /Applications/WeChat.app
```

如果当前用户对应用包没有写权限，可用 `sudo` 运行最后一条命令。

在 Apple Silicon 上，构建 `270416` 默认保留原消息并显示微信自带的撤回提示。运行 `patch --no-revoke-tip` 可切回静默防撤回。

在 `patch` 命令中加 `--revoke-highlight` 可同时高亮被撤回的原文消息行。高亮仅支持这一构建的 arm64 文本消息，最多记录本次运行中最近 128 次撤回。退出微信会清除高亮状态。再次运行普通 `patch` 可恢复默认的撤回提示模式。

## 参考

- [微信 macOS 客户端无限多开功能实践](https://blog.sunnyyoung.net/wei-xin-macos-ke-hu-duan-wu-xian-duo-kai-gong-neng-shi-jian/)
- [微信 macOS 客户端拦截撤回功能实践](https://blog.sunnyyoung.net/wei-xin-macos-ke-hu-duan-lan-jie-che-hui-gong-neng-shi-jian/)
- [让微信 macOS 客户端支持 Alfred](https://blog.sunnyyoung.net/rang-wei-xin-macos-ke-hu-duan-zhi-chi-alfred/)

## 贡献者

This project exists thanks to all the people who contribute.

[![Contributors](https://contrib.rocks/image?repo=sunnyyoung/WeChatTweak)](https://github.com/sunnyyoung/WeChatTweak/graphs/contributors)

## License

The [AGPL-3.0](LICENSE).
