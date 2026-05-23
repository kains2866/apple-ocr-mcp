# Apple OCR MCP

[English](README.md)

基于 MCP 协议的图片文字识别服务，使用 macOS 原生 Apple Vision 框架。完全离线运行 — 无需 API Key、无需联网、无需第三方服务。

## 工作原理

```
MCP 客户端 (Claude Code 等) → JSON-RPC → server.py → ocr 二进制 → Apple Vision → 文字
```

1. **server.py** — Python MCP 服务器，通过 JSON-RPC 接收工具调用，验证参数后转发给 OCR 二进制。
2. **ocr** — 用 `swiftc` 编译的 Swift 命令行工具，封装 Apple 的 `VNRecognizeTextRequest` API 提取文字。

不依赖任何云服务或 API Key，仅使用 macOS 系统框架。

## 兼容性

| 组件 | 要求 |
|------|------|
| macOS | 10.15 (Catalina) 或更高 |
| 架构 | Apple Silicon (arm64) 原生。Intel (x86_64) — 需从源码重新编译，或从 Releases 下载预编译版本 |
| Python | 3.8+ (仅标准库，无需 pip) |
| Swift | 5.0+ (仅编译时需要) |

## 快速开始

### 1. 克隆并安装

```bash
git clone https://github.com/kains2866/apple-ocr-mcp.git
cd apple-ocr-mcp
./install.sh --download
```

自动下载适合你 Mac 架构的预编译 `ocr` 二进制文件，无需 Xcode 或编译器。

**想从源码编译？** 直接运行 `./install.sh`（需要 Xcode Command Line Tools 提供 `swiftc`）。

### 2. 使用

项目自带 `.mcp.json` 文件，Claude Code 会在打开项目时自动发现 MCP 服务器。无需手动配置，直接使用：

> 「读取 /path/to/image.jpg 里的文字」

### 3. (可选) 全局安装

让 `apple-ocr` 在所有项目中可用：

```bash
./install.sh --global
```

然后在 `~/.claude/settings.local.json` 中添加：

```json
{
  "enabledMcpjsonServers": ["apple-ocr"]
}
```

## 工具接口

| 工具 | `read_image_text` |
|------|-------------------|
| **path** (必需) | 图片绝对路径 (.jpg, .png, .gif, .webp, .bmp, .tiff) |
| **lang** (可选) | 语言代码: `zh-Hans` (默认), `en`, `ja`, `ko` 等 |

## 其他 MCP 客户端配置

### Claude Desktop

在 `~/Library/Application Support/Claude/claude_desktop_config.json` 中添加：

```json
{
  "mcpServers": {
    "apple-ocr": {
      "command": "python3",
      "args": ["/path/to/apple-ocr-mcp/server.py"]
    }
  }
}
```

### Continue (VS Code / JetBrains)

在 `~/.continue/config.json` 中添加：

```json
{
  "experimental": {
    "mcpServers": {
      "apple-ocr": {
        "command": "python3",
        "args": ["/path/to/apple-ocr-mcp/server.py"]
      }
    }
  }
}
```

### Cursor

在项目的 `.cursor/mcp.json` 中添加：

```json
{
  "mcpServers": {
    "apple-ocr": {
      "command": "python3",
      "args": ["/path/to/apple-ocr-mcp/server.py"]
    }
  }
}
```

## 项目结构

```
apple-ocr-mcp/
├── README.md
├── README_zh.md
├── LICENSE
├── .mcp.json           # Claude Code 自动发现配置
├── install.sh          # 一键安装脚本（--download 或编译）
├── build.sh            # 构建双架构发布二进制
├── server.py           # MCP 服务器 (Python, 仅标准库)
└── ocr.swift           # OCR 源码 (swiftc 编译)
```

运行时（`./install.sh` 后）：
```
├── ocr                 # 编译后的二进制 (gitignore)
├── server.py
└── .mcp.json
```

## 手动编译（不用 install.sh）

```bash
swiftc -o ocr ocr.swift
chmod +x ocr
```

然后使用项目自带的 `.mcp.json`，或部署到全局：

```bash
mkdir -p ~/.claude/mcp-servers/apple-ocr
cp server.py ocr .mcp.json ~/.claude/mcp-servers/apple-ocr/
```

## 发布 Release

维护者操作 — 构建双架构二进制并发布：

```bash
./build.sh
```

在 `release/` 目录生成 `ocr-arm64` 和 `ocr-x86_64`。在 GitHub 创建 Release，打上标签（如 `v1.0.0`），上传两个二进制文件。用户即可通过 `./install.sh --download` 自动获取。

## 常见问题

### 需要 API Key 吗？

不需要。这个项目使用 Apple Vision（macOS 系统框架），完全离线运行，零 API 依赖。

### Intel Mac 能用吗？

可以。使用 `./install.sh --download` 自动下载 x86_64 二进制，或用 `swiftc` 从源码编译。

### 识别不出文字怎么办？

Apple Vision 对清晰印刷体文字效果最好。手写体、艺术字体、低对比度文字可能无法识别。尝试提高图片分辨率或对比度。

### 能用在其他 MCP 客户端吗？

可以。这是一个标准 MCP 服务器，任何支持 MCP 工具的客户端都可使用（Claude Desktop、Continue、Cursor 等）。配置示例见上方。

### 为什么用 Swift 而不用 Python OCR 库？

Apple Vision 速度更快、对 CJK 文字识别更准确，且不需要安装任何 pip 依赖。Swift 二进制仅 ~70KB，直接调用系统底层 API。

## 许可证

MIT — 详见 [LICENSE](LICENSE)
