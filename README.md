# Chrome Extension Backup Tool

一个用于扫描、导出和备份Chrome浏览器扩展的跨平台工具集。

## 功能特性

- 🔍 **自动扫描** - 自动检测Chrome扩展安装目录
- 📊 **多格式输出** - 支持TXT、CSV、详细报告三种格式
- 🌍 **跨平台支持** - 支持Windows (Git Bash/WSL)、macOS、Linux
- 🔤 **多语言支持** - 正确处理中文、英文等多语言扩展名称
- 📱 **本地化处理** - 自动解析扩展的本地化名称
- 🛠️ **安装脚本生成** - 可选生成扩展重新安装指南

## 系统要求

- Bash shell环境
- 推荐安装 `jq` 工具以获得更好的JSON解析效果
- Chrome浏览器已安装并运行过

## 快速开始

### 1. 克隆仓库
```bash
git clone https://github.com/yourusername/chrome_extension_backup.git
cd chrome_extension_backup
```

### 2. 运行扫描工具
```bash
# 使用修复版本（推荐）
./fixed_chrome_extension_list.sh

# 或使用原始版本
./chrome_extension_list.sh
```

### 3. 查看结果
脚本会生成三个文件：
- `chrome_extensions_list_YYYYMMDD_HHMMSS.txt` - 简要清单
- `chrome_extensions_detailed_YYYYMMDD_HHMMSS.txt` - 详细信息
- `chrome_extensions_YYYYMMDD_HHMMSS.csv` - CSV格式数据

## 工具说明

### 主要脚本

| 脚本名称 | 说明 | 状态 |
|---------|------|------|
| `fixed_chrome_extension_list.sh` | **修复版扫描工具** | ✅ 推荐使用 |
| `chrome_extension_list.sh` | 原始扫描工具 | ⚠️ 已知问题 |
| `test_json_parsing.sh` | JSON解析测试工具 | 🔧 调试用 |
| `debug_chrome_extensions.sh` | 调试工具 | 🔧 调试用 |

### Windows批处理工具

| 文件名称 | 说明 |
|---------|------|
| `windows_chrome_backup.bat` | Windows批处理版本 |
| `windows_chrome_backup.sh` | Windows Bash版本 |

## 使用方法

### 基本用法
直接运行脚本，它会自动检测你的操作系统和Chrome安装路径：

```bash
./fixed_chrome_extension_list.sh
```

### 手动指定路径
如果自动检测失败，脚本会提示你手动输入Chrome扩展路径：

**Windows路径示例：**
```
C:\Users\用户名\AppData\Local\Google\Chrome\User Data\Default\Extensions
```

**macOS路径示例：**
```
/Users/用户名/Library/Application Support/Google/Chrome/Default/Extensions
```

**Linux路径示例：**
```
/home/用户名/.config/google-chrome/Default/Extensions
```

### 测试JSON解析
如果遇到扩展名称显示为"Unknown Extension"的问题，可以使用测试工具：

```bash
./test_json_parsing.sh [manifest.json文件路径]
```

## 输出格式

### 简要清单 (.txt)
```
Chrome 扩展简要清单
==========================================
扫描时间: 2025-01-13 11:21:39
==========================================

扩展列表 (ID | 名称 | 版本):
agionbommeaifngbhincahgmoflcikhm | 批量图片下载器 - Imageye | 5.9.4
aihcmggmpmhkokbmbnimbkmaoldapjda | anime.gf | Character Importer | 0.0.4
```

### CSV格式 (.csv)
```csv
扩展ID,扩展名称,版本,状态,描述,路径
"agionbommeaifngbhincahgmoflcikhm","批量图片下载器 - Imageye","5.9.4","Unknown","批量下载网页图片","C:/Users/..."
```

### 详细报告 (.txt)
包含每个扩展的完整信息：扩展名称、ID、版本、描述、安装路径、主页、Manifest路径等。

## 环境兼容性

### Windows
- ✅ Git Bash
- ✅ WSL (Windows Subsystem for Linux)
- ✅ MSYS2

### macOS
- ✅ Terminal
- ✅ iTerm2

### Linux
- ✅ 所有标准Linux发行版

## 依赖工具

### 必需
- `bash` - Shell环境
- `find` - 文件查找
- `sed` - 文本处理

### 推荐
- `jq` - JSON解析工具，提供更好的解析效果

安装jq：
```bash
# Ubuntu/Debian
sudo apt install jq

# macOS
brew install jq

# Windows (Git Bash)
# 通常已包含，或通过包管理器安装
```

## 故障排除

### 问题1：显示"Unknown Extension"
**原因：** JSON解析失败或路径包含空格
**解决：** 使用 `fixed_chrome_extension_list.sh`，已修复路径空格问题

### 问题2：找不到Chrome扩展目录
**解决：** 
1. 确认Chrome已安装并运行过
2. 手动指定正确的扩展路径
3. 检查用户名是否正确

### 问题3：权限错误
**解决：**
```bash
chmod +x *.sh
```

### 问题4：中文乱码
**解决：** 确保终端支持UTF-8编码

## 贡献

欢迎提交Issue和Pull Request来改进这个工具！

## 许可证

MIT License - 详见 LICENSE 文件

## 更新日志

### v1.1 (2025-01-13)
- ✅ 修复路径包含空格的问题
- ✅ 改进JSON解析逻辑
- ✅ 支持中文扩展名称
- ✅ 添加详细调试信息

### v1.0 (初始版本)
- ✅ 基本扫描功能
- ✅ 多格式输出
- ✅ 跨平台支持