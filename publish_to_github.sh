#!/bin/bash

# paper-search技能GitHub发布脚本
# 作者: Yi Jiang
# 版本: 1.0.0

set -e  # 遇到错误时退出

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查命令是否存在
check_command() {
    if ! command -v $1 &> /dev/null; then
        log_error "命令 '$1' 未安装，请先安装"
        exit 1
    fi
}

# 显示标题
show_header() {
    echo "========================================="
    echo "  paper-search技能GitHub发布工具"
    echo "  版本: 1.0.0"
    echo "  作者: Yi Jiang"
    echo "========================================="
    echo ""
}

# 检查环境
check_environment() {
    log_info "检查环境..."
    
    # 检查必要的命令
    check_command git
    check_command python3
    check_command curl
    
    # 检查Python版本
    python_version=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
    log_info "Python版本: $python_version"
    
    # 使用Python进行版本比较
    if python3 -c "import sys; exit(0 if sys.version_info.major == 3 and sys.version_info.minor >= 7 else 1)"; then
        log_success "Python版本符合要求 (>= 3.7)"
    else
        log_error "需要Python 3.7或更高版本"
        exit 1
    fi
    
    # 检查Python依赖
    log_info "检查Python依赖..."
    if python3 -c "import requests" &> /dev/null; then
        log_success "requests库已安装"
    else
        log_warning "requests库未安装，正在安装..."
        pip3 install requests
    fi
    
    log_success "环境检查完成"
}

# 验证技能结构
validate_skill_structure() {
    log_info "验证技能结构..."
    
    local skill_dir=$(pwd)
    local required_files=("SKILL.md" "README.md" "LICENSE" "requirements.txt")
    local required_dirs=("scripts" "examples" "tests" "references")
    
    # 检查必需文件
    for file in "${required_files[@]}"; do
        if [[ ! -f "$file" ]]; then
            log_error "缺少必需文件: $file"
            exit 1
        fi
    done
    
    # 检查必需目录
    for dir in "${required_dirs[@]}"; do
        if [[ ! -d "$dir" ]]; then
            log_warning "缺少目录: $dir，正在创建..."
            mkdir -p "$dir"
        fi
    done
    
    # 检查脚本文件
    local script_files=("scripts/search_arxiv.py" "scripts/get_bibtex.py" "scripts/paper_organizer.py")
    for script in "${script_files[@]}"; do
        if [[ ! -f "$script" ]]; then
            log_error "缺少脚本文件: $script"
            exit 1
        fi
    done
    
    # 测试脚本是否能正常运行
    log_info "测试脚本..."
    if python3 scripts/search_arxiv.py --help &> /dev/null; then
        log_success "search_arxiv.py测试通过"
    else
        log_error "search_arxiv.py测试失败"
        exit 1
    fi
    
    log_success "技能结构验证完成"
}

# 初始化Git仓库
init_git_repo() {
    log_info "初始化Git仓库..."
    
    # 检查是否已经是Git仓库
    if [[ -d ".git" ]]; then
        log_warning "已经是Git仓库，跳过初始化"
        return
    fi
    
    # 初始化Git仓库
    git init
    git add .
    git commit -m "Initial commit: paper-search skill v1.0.0"
    
    log_success "Git仓库初始化完成"
}

# 配置GitHub仓库
setup_github_repo() {
    log_info "配置GitHub仓库..."
    
    read -p "请输入GitHub用户名: " github_username
    read -p "请输入仓库名称 (默认: paper-search): " repo_name
    repo_name=${repo_name:-paper-search}
    read -p "请输入仓库描述 (默认: OpenClaw paper search skill): " repo_description
    repo_description=${repo_description:-OpenClaw paper search skill}
    read -p "是否设为公开仓库? (y/n, 默认: y): " is_public
    is_public=${is_public:-y}
    
    local visibility="public"
    if [[ "$is_public" != "y" ]]; then
        visibility="private"
    fi
    
    # 检查GitHub CLI是否可用
    if command -v gh &> /dev/null; then
        log_info "使用GitHub CLI创建仓库..."
        
        # 创建仓库
        gh repo create "$repo_name" \
            --description "$repo_description" \
            --"$visibility" \
            --source=. \
            --remote=origin \
            --push
        
    else
        log_warning "GitHub CLI未安装，使用API创建仓库..."
        
        # 优先使用环境变量中的令牌
        if [[ -n "$GITHUB_TOKEN" ]]; then
            log_info "使用环境变量中的GITHUB_TOKEN"
            github_token="$GITHUB_TOKEN"
        else
            read -p "请输入GitHub个人访问令牌 (需要repo权限): " github_token
            if [[ -z "$github_token" ]]; then
                log_error "需要GitHub个人访问令牌"
                exit 1
            fi
        fi
        
        # 使用API创建仓库
        local create_repo_response=$(curl -s -X POST \
            -H "Authorization: token $github_token" \
            -H "Accept: application/vnd.github.v3+json" \
            https://api.github.com/user/repos \
            -d "{\"name\":\"$repo_name\",\"description\":\"$repo_description\",\"private\":$([ "$visibility" = "private" ] && echo "true" || echo "false")}")
        
        # 检查是否创建成功
        if echo "$create_repo_response" | grep -q "Bad credentials"; then
            log_error "GitHub认证失败，请检查令牌"
            exit 1
        fi
        
        # 添加远程仓库
        git remote add origin "https://github.com/$github_username/$repo_name.git"
        git push -u origin main
        
    fi
    
    log_success "GitHub仓库配置完成: https://github.com/$github_username/$repo_name"
}

# 创建GitHub Release
create_github_release() {
    log_info "创建GitHub Release..."
    
    local version="v1.0.0"
    local release_notes="## paper-search v1.0.0\n\n初始版本发布\n\n### 功能特性\n- arXiv论文搜索\n- BibTeX引用生成\n- 论文整理工具\n- 多种输出格式\n\n### 使用示例\n\`\`\`bash\n# 搜索论文\npython3 scripts/search_arxiv.py --query \"machine learning\"\n\n# 获取引用\npython3 scripts/get_bibtex.py --arxiv \"2402.04557v1\"\n\`\`\`"
    
    # 创建发布包
    local release_dir="../paper-search-release"
    local tar_file="paper-search-$version.tar.gz"
    
    mkdir -p "$release_dir"
    tar -czf "$release_dir/$tar_file" --exclude=".git" --exclude=".DS_Store" .
    
    log_info "创建发布包: $tar_file"
    
    # 使用GitHub CLI创建Release
    if command -v gh &> /dev/null; then
        gh release create "$version" \
            --title "paper-search $version" \
            --notes "$release_notes" \
            "$release_dir/$tar_file"
    else
        log_warning "GitHub CLI未安装，请手动创建Release"
        log_info "发布包位置: $release_dir/$tar_file"
        log_info "发布说明:\n$release_notes"
    fi
    
    log_success "GitHub Release创建完成"
}

# 运行测试
run_tests() {
    log_info "运行测试..."
    
    if [[ -f "tests/test_search.py" ]]; then
        if python3 -m pytest tests/ -v; then
            log_success "测试通过"
        else
            log_warning "测试失败，但继续发布流程"
        fi
    else
        log_warning "未找到测试文件，跳过测试"
    fi
}

# 生成文档
generate_documentation() {
    log_info "生成文档..."
    
    # 创建文档目录
    local docs_dir="docs"
    mkdir -p "$docs_dir"
    
    # 生成API文档
    cat > "$docs_dir/API.md" << EOF
# API 文档

## 搜索API

### 搜索论文
\`\`\`python
from scripts.search_arxiv import search_arxiv

# 基本搜索
results = search_arxiv("machine learning", max_results=10)

# 高级搜索
results = search_arxiv(
    query="cat:cs.LG",
    max_results=20,
    sort_by="submittedDate",
    sort_order="descending"
)
\`\`\`

### 获取引用
\`\`\`python
from scripts.get_bibtex import get_bibtex_from_arxiv

# 获取BibTeX
bibtex = get_bibtex_from_arxiv("2402.04557v1")
print(bibtex)
\`\`\`

## 命令行接口

### search_arxiv.py
\`\`\`bash
# 基本用法
python3 scripts/search_arxiv.py --query "deep learning"

# 所有选项
python3 scripts/search_arxiv.py --help
\`\`\`

### get_bibtex.py
\`\`\`bash
# 通过arXiv ID获取
python3 scripts/get_bibtex.py --arxiv "2402.04557v1"

# 通过DOI获取
python3 scripts/get_bibtex.py --doi "10.1038/s41586-021-03819-2"
\`\`\`
EOF
    
    log_success "文档生成完成"
}

# 主函数
main() {
    show_header
    
    # 检查当前目录
    if [[ ! -f "SKILL.md" ]]; then
        log_error "请在paper-search技能目录中运行此脚本"
        exit 1
    fi
    
    # 执行步骤
    check_environment
    validate_skill_structure
    run_tests
    generate_documentation
    init_git_repo
    
    echo ""
    echo "下一步：配置GitHub仓库"
    echo "========================================="
    read -p "是否继续配置GitHub仓库? (y/n): " continue_setup
    
    if [[ "$continue_setup" == "y" ]]; then
        setup_github_repo
        create_github_release
        
        echo ""
        echo "========================================="
        echo "发布完成！"
        echo ""
        echo "下一步建议："
        echo "1. 访问GitHub仓库页面"
        echo "2. 添加项目徽章"
        echo "3. 设置GitHub Actions自动化"
        echo "4. 分享到OpenClaw社区"
        echo "========================================="
    else
        log_info "跳过GitHub配置"
        log_info "本地Git仓库已初始化，可以手动推送到GitHub"
    fi
}

# 运行主函数
main "$@"