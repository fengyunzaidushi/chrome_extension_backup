#!/bin/bash

# Chrome 扩展清单获取脚本
# 支持 Windows (WSL/Git Bash)、macOS、Linux

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
PURPLE='\033[0;35m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}       Chrome 扩展清单获取工具${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# 检测运行环境并设置Chrome路径
detect_environment() {
    if grep -q microsoft /proc/version 2>/dev/null; then
        # WSL 环境
        CHROME_PATH="/mnt/c/Users/$USER/AppData/Local/Google/Chrome/User Data/Default/Extensions"
        ENV_TYPE="WSL"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        CHROME_PATH="$HOME/Library/Application Support/Google/Chrome/Default/Extensions"
        ENV_TYPE="macOS"
    elif [[ "$MSYSTEM" =~ ^MINGW ]]; then
        # Git Bash
        CHROME_PATH="C:/Users/$USERNAME/AppData/Local/Google/Chrome/User Data/Default/Extensions"
        ENV_TYPE="Git Bash"
    elif [[ -d "/c/Users" ]]; then
        # 其他 Windows Bash
        CHROME_PATH="/c/Users/$USER/AppData/Local/Google/Chrome/User Data/Default/Extensions"
        ENV_TYPE="Windows Bash"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        CHROME_PATH="$HOME/.config/google-chrome/Default/Extensions"
        ENV_TYPE="Linux"
    else
        echo -e "${RED}[错误] 无法自动检测Chrome路径${NC}"
        echo -e "${YELLOW}请手动输入Chrome扩展路径:${NC}"
        read -p "路径: " CHROME_PATH
        ENV_TYPE="手动设置"
    fi
    
    echo -e "${BLUE}[环境] $ENV_TYPE${NC}"
    echo -e "${BLUE}[路径] $CHROME_PATH${NC}"
    echo ""
}

# 检查Chrome扩展目录
check_chrome_directory() {
    if [ ! -d "$CHROME_PATH" ]; then
        echo -e "${RED}[错误] Chrome扩展目录不存在${NC}"
        echo "可能的原因:"
        echo "1. Chrome 未安装或未运行过"
        echo "2. 用户名不正确"
        echo "3. Chrome 安装在非默认位置"
        echo ""
        echo -e "${YELLOW}是否手动指定路径? (y/N):${NC}"
        read -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            read -p "请输入Chrome扩展路径: " CHROME_PATH
            if [ ! -d "$CHROME_PATH" ]; then
                echo -e "${RED}[错误] 指定路径仍然不存在${NC}"
                exit 1
            fi
        else
            exit 1
        fi
    fi
    
    echo -e "${GREEN}[检查] Chrome扩展目录存在${NC}"
}

# 扫描扩展
scan_extensions() {
    echo -e "${YELLOW}[扫描] 正在扫描Chrome扩展...${NC}"
    
    # 创建输出文件
    OUTPUT_FILE="chrome_extensions_list_$(date +%Y%m%d_%H%M%S).txt"
    DETAILED_FILE="chrome_extensions_detailed_$(date +%Y%m%d_%H%M%S).txt"
    CSV_FILE="chrome_extensions_$(date +%Y%m%d_%H%M%S).csv"
    
    # 初始化计数器
    total_extensions=0
    enabled_extensions=0
    
    # 创建详细报告头部
    cat > "$DETAILED_FILE" << EOF
Chrome 扩展详细清单
==========================================
扫描时间: $(date '+%Y-%m-%d %H:%M:%S')
运行环境: $ENV_TYPE
Chrome路径: $CHROME_PATH
==========================================

EOF

    # 创建简要清单头部
    cat > "$OUTPUT_FILE" << EOF
Chrome 扩展简要清单
==========================================
扫描时间: $(date '+%Y-%m-%d %H:%M:%S')
==========================================

扩展列表 (ID | 名称 | 版本):
EOF

    # 创建CSV文件头部
    echo "扩展ID,扩展名称,版本,状态,描述,路径" > "$CSV_FILE"
    
    echo ""
    echo -e "${CYAN}扫描结果:${NC}"
    echo "----------------------------------------"
    
    # 遍历扩展目录
    for ext_dir in "$CHROME_PATH"/*; do
        if [ -d "$ext_dir" ]; then
            ext_id=$(basename "$ext_dir")
            
            # 跳过临时文件夹
            if [[ "$ext_id" == "Temp" ]] || [[ "$ext_id" == "temp" ]]; then
                continue
            fi
            
            echo -e "${BLUE}[处理] $ext_id${NC}"
            
            # 直接查找所有的manifest.json文件，使用while读取避免空格问题
            manifests=()
            while IFS= read -r -d '' manifest; do
                manifests+=("$manifest")
            done < <(find "$ext_dir" -name "manifest.json" -type f -print0 2>/dev/null)
            
            if [ ${#manifests[@]} -gt 0 ]; then
                # 找到最新的manifest（通常在版本号最高的目录中）
                latest_manifest=""
                latest_version_dir=""
                
                # 按路径排序，通常最后一个是最新的版本
                for manifest in "${manifests[@]}"; do
                    version_dir=$(dirname "$manifest")
                    if [[ "$version_dir" =~ _[0-9]+$ ]]; then
                        latest_manifest="$manifest"
                        latest_version_dir="$version_dir"
                    fi
                done
                
                # 如果没有找到标准格式的版本目录，使用第一个找到的
                if [ -z "$latest_manifest" ] && [ ${#manifests[@]} -gt 0 ]; then
                    latest_manifest="${manifests[0]}"
                    latest_version_dir=$(dirname "$latest_manifest")
                fi
                
                if [ -n "$latest_manifest" ]; then
                    # 提取扩展信息
                    extract_extension_info "$ext_id" "$latest_manifest" "$latest_version_dir"
                    total_extensions=$((total_extensions + 1))
                fi
            else
                echo -e "  ${RED}✗ 未找到有效的manifest.json${NC}"
                echo "$ext_id | 无效扩展 | 未知 | 无效 | 缺少manifest文件 | $ext_dir" >> "$CSV_FILE"
            fi
        fi
    done
    
    # 生成统计信息
    generate_statistics
}

# 提取扩展信息
extract_extension_info() {
    local ext_id="$1"
    local manifest_file="$2"
    local version_dir="$3"
    
    local name=""
    local version=""
    local description=""
    local permissions=""
    local homepage=""
    
    # 检查文件是否存在且可读
    if [ ! -f "$manifest_file" ] || [ ! -r "$manifest_file" ]; then
        name="File Not Found"
        version="Unknown"
        description="文件不存在或不可读"
    else
        # 使用不同方法解析JSON
        if command -v jq >/dev/null 2>&1; then
            # 使用jq解析
            name=$(jq -r '.name // "Unknown"' "$manifest_file" 2>/dev/null)
            version=$(jq -r '.version // "Unknown"' "$manifest_file" 2>/dev/null)
            description=$(jq -r '.description // ""' "$manifest_file" 2>/dev/null)
            homepage=$(jq -r '.homepage_url // ""' "$manifest_file" 2>/dev/null)
        else
            # 使用sed解析 - 更可靠的方法
            name=$(sed -n 's/[[:space:]]*"name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest_file" | head -1)
            version=$(sed -n 's/[[:space:]]*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest_file" | head -1)
            description=$(sed -n 's/[[:space:]]*"description"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest_file" | head -1)
            homepage=$(sed -n 's/[[:space:]]*"homepage_url"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest_file" | head -1)
        fi
    fi
    
    # 处理本地化名称
    if [[ "$name" =~ __MSG_ ]]; then
        name=$(resolve_localized_name "$name" "$version_dir")
    fi
    
    # 设置默认值
    [ -z "$name" ] && name="Unknown Extension"
    [ -z "$version" ] && version="Unknown"
    [ -z "$description" ] && description="无描述"
    
    # 判断扩展状态（简单检查，实际状态需要查看Preferences文件）
    local status="Unknown"
    
    # 输出到控制台
    echo -e "  ${GREEN}✓ $name${NC}"
    echo -e "    版本: $version"
    [ -n "$description" ] && echo -e "    描述: $description"
    echo -e "    ID: $ext_id"
    
    # 写入简要清单
    echo "$ext_id | $name | $version" >> "$OUTPUT_FILE"
    
    # 写入详细清单
    cat >> "$DETAILED_FILE" << EOF
扩展名称: $name
扩展ID: $ext_id
版本: $version
描述: $description
安装路径: $version_dir
主页: $homepage
Manifest路径: $manifest_file
----------------------------------------

EOF

    # 写入CSV
    echo "\"$ext_id\",\"$name\",\"$version\",\"$status\",\"$description\",\"$version_dir\"" >> "$CSV_FILE"
    
    echo ""
}

# 解析本地化名称
resolve_localized_name() {
    local msg_name="$1"
    local ext_dir="$2"
    
    # 提取消息键
    local msg_key=$(echo "$msg_name" | sed 's/__MSG_\([^_]*\)__.*/\1/')
    
    # 查找本地化文件（优先中文，然后英文）
    local locale_files=(
        "$ext_dir/_locales/zh_CN/messages.json"
        "$ext_dir/_locales/zh/messages.json"
        "$ext_dir/_locales/en/messages.json"
        "$ext_dir/_locales/en_US/messages.json"
    )
    
    for locale_file in "${locale_files[@]}"; do
        if [ -f "$locale_file" ]; then
            local localized_name=""
            if command -v jq >/dev/null 2>&1; then
                localized_name=$(jq -r ".$msg_key.message // \"\"" "$locale_file" 2>/dev/null)
            else
                localized_name=$(grep -A2 "\"$msg_key\"" "$locale_file" 2>/dev/null | grep '"message"' | sed 's/.*"\([^"]*\)".*/\1/')
            fi
            
            if [ -n "$localized_name" ] && [ "$localized_name" != "null" ]; then
                echo "$localized_name"
                return
            fi
        fi
    done
    
    # 如果找不到本地化，返回原始名称
    echo "$msg_name"
}

# 生成统计信息
generate_statistics() {
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}           扫描完成${NC}"
    echo -e "${GREEN}========================================${NC}"
    
    # 添加统计到文件
    cat >> "$OUTPUT_FILE" << EOF

统计信息:
----------------------------------------
总扩展数: $total_extensions
扫描时间: $(date '+%Y-%m-%d %H:%M:%S')
EOF

    cat >> "$DETAILED_FILE" << EOF
统计信息:
==========================================
总扩展数: $total_extensions
扫描完成时间: $(date '+%Y-%m-%d %H:%M:%S')
EOF

    echo -e "${BLUE}总扩展数:${NC} $total_extensions"
    echo ""
    echo -e "${YELLOW}生成的文件:${NC}"
    echo "📄 $OUTPUT_FILE (简要清单)"
    echo "📄 $DETAILED_FILE (详细清单)"
    echo "📊 $CSV_FILE (CSV格式)"
    echo ""
    
    # 显示文件大小
    if command -v du >/dev/null 2>&1; then
        echo -e "${BLUE}文件大小:${NC}"
        du -h "$OUTPUT_FILE" "$DETAILED_FILE" "$CSV_FILE" 2>/dev/null
    fi
}

# 可选功能：生成安装脚本
generate_install_script() {
    echo ""
    read -p "是否生成扩展安装脚本？(y/N): " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        local install_script="install_extensions_$(date +%Y%m%d_%H%M%S).sh"
        
        cat > "$install_script" << 'EOF'
#!/bin/bash

# Chrome 扩展批量安装脚本
# 使用开发者模式安装扩展

echo "Chrome扩展批量安装指南"
echo "======================"
echo ""
echo "1. 打开目标浏览器"
echo "2. 访问 chrome://extensions/"
echo "3. 开启开发者模式"
echo "4. 对于以下每个扩展："
echo "   - 点击'加载已解压的扩展程序'"
echo "   - 选择对应的文件夹"
echo ""
echo "扩展安装路径："
echo "=============="

EOF

        # 添加扩展路径到安装脚本
        for ext_dir in "$CHROME_PATH"/*; do
            if [ -d "$ext_dir" ]; then
                ext_id=$(basename "$ext_dir")
                manifests=($(find "$ext_dir" -name "manifest.json" -type f 2>/dev/null))
                
                if [ ${#manifests[@]} -gt 0 ]; then
                    latest_version_dir=$(dirname "${manifests[0]}")
                    if [ -f "$latest_version_dir/manifest.json" ]; then
                        name=$(grep -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$latest_version_dir/manifest.json" 2>/dev/null | sed 's/.*"\([^"]*\)"/\1/' | head -1)
                        [ -z "$name" ] && name="Unknown"
                        echo "$latest_version_dir  # $name" >> "$install_script"
                    fi
                fi
            fi
        done
        
        chmod +x "$install_script"
        echo -e "${GREEN}✓ 安装脚本已生成: $install_script${NC}"
    fi
}

# 主函数
main() {
    detect_environment
    check_chrome_directory
    scan_extensions
    generate_install_script
    
    echo ""
    echo -e "${GREEN}扫描完成！请查看生成的清单文件。${NC}"
}

# 检查依赖
check_dependencies() {
    if ! command -v jq >/dev/null 2>&1; then
        echo -e "${YELLOW}[提示] 未安装jq工具，将使用基础解析方法${NC}"
        echo -e "${YELLOW}[建议] 安装jq以获得更好的解析效果${NC}"
        echo ""
    fi
}

# 执行脚本
check_dependencies
main "$@"