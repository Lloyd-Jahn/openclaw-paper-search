#!/bin/bash

# 最终发布脚本
set -e

echo "🚀 开始最终发布流程..."

# 检查环境变量
if [ -z "$GITHUB_TOKEN" ]; then
    echo "❌ 错误: GITHUB_TOKEN环境变量未设置"
    echo "请确保在~/.zshrc中设置了: export GITHUB_TOKEN=\"你的令牌\""
    exit 1
fi

echo "✅ GITHUB_TOKEN可用"

# 配置信息
GITHUB_USERNAME="Lloyd-Jahn"
REPO_NAME="openclaw-paper-search"
REPO_DESCRIPTION="OpenClaw paper search skill - arXiv论文搜索与BibTeX引用生成工具"
VISIBILITY="public"

echo "📦 仓库信息:"
echo "   用户名: $GITHUB_USERNAME"
echo "   仓库名: $REPO_NAME"
echo "   描述: $REPO_DESCRIPTION"
echo "   可见性: $VISIBILITY"

# 1. 创建GitHub仓库
echo "📝 创建GitHub仓库..."
CREATE_RESPONSE=$(curl -s -X POST \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  https://api.github.com/user/repos \
  -d "{\"name\":\"$REPO_NAME\",\"description\":\"$REPO_DESCRIPTION\",\"private\":false}")

# 检查创建结果
if echo "$CREATE_RESPONSE" | grep -q "Bad credentials"; then
    echo "❌ GitHub认证失败，请检查令牌"
    exit 1
fi

if echo "$CREATE_RESPONSE" | grep -q "name already exists"; then
    echo "⚠️  仓库已存在，跳过创建"
else
    echo "✅ 仓库创建成功"
fi

# 2. 添加远程仓库
echo "🔗 配置Git远程仓库..."
git remote remove origin 2>/dev/null || true
git remote add origin "https://github.com/$GITHUB_USERNAME/$REPO_NAME.git"

# 3. 推送代码
echo "📤 推送代码到GitHub..."
git push -u origin main

# 4. 创建发布包
echo "📦 创建发布包..."
VERSION="v1.0.0"
RELEASE_DIR="../paper-search-release"
TAR_FILE="paper-search-$VERSION.tar.gz"

mkdir -p "$RELEASE_DIR"
tar -czf "$RELEASE_DIR/$TAR_FILE" --exclude=".git" --exclude=".DS_Store" .

echo "✅ 发布包创建完成: $RELEASE_DIR/$TAR_FILE"

# 5. 创建GitHub Release
echo "🎉 创建GitHub Release..."
RELEASE_NOTES=$(cat <<EOF
## paper-search $VERSION

OpenClaw论文搜索技能 - 专为科研工作者设计的arXiv论文搜索与BibTeX引用生成工具

### 🚀 功能特性
- **arXiv论文搜索** - 支持高级搜索语法
- **BibTeX引用生成** - 自动生成标准引用格式
- **论文整理工具** - 批量处理与导出
- **多种输出格式** - Text/JSON/Markdown

### 📖 使用示例
\`\`\`bash
# 搜索论文
python3 scripts/search_arxiv.py --query "machine learning chemistry"

# 获取BibTeX引用
python3 scripts/get_bibtex.py --arxiv "2402.04557v1"

# 批量处理
python3 scripts/paper_organizer.py --input queries.txt --output results.json
\`\`\`

### 🔧 系统要求
- Python 3.7+
- requests库

### 📄 许可证
MIT License
EOF
)

# 创建Release
RELEASE_RESPONSE=$(curl -s -X POST \
  -H "Authorization: token $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  https://api.github.com/repos/$GITHUB_USERNAME/$REPO_NAME/releases \
  -d "{\"tag_name\":\"$VERSION\",\"name\":\"paper-search $VERSION\",\"body\":\"$RELEASE_NOTES\",\"draft\":false,\"prerelease\":false}")

if echo "$RELEASE_RESPONSE" | grep -q "upload_url"; then
    echo "✅ GitHub Release创建成功"
    
    # 上传发布包
    UPLOAD_URL=$(echo "$RELEASE_RESPONSE" | grep -o '"upload_url":"[^"]*' | cut -d'"' -f4 | sed 's/{.*}//')
    ASSET_URL="${UPLOAD_URL}?name=$TAR_FILE"
    
    curl -s -X POST \
      -H "Authorization: token $GITHUB_TOKEN" \
      -H "Content-Type: application/gzip" \
      --data-binary @"$RELEASE_DIR/$TAR_FILE" \
      "$ASSET_URL" > /dev/null
    
    echo "✅ 发布包上传成功"
else
    echo "⚠️  Release创建失败，请手动创建"
fi

echo ""
echo "🎊 发布完成！"
echo "🌐 仓库地址: https://github.com/$GITHUB_USERNAME/$REPO_NAME"
echo "📦 Release地址: https://github.com/$GITHUB_USERNAME/$REPO_NAME/releases/tag/$VERSION"
echo ""
echo "📚 下一步:"
echo "   1. 访问仓库查看代码"
echo "   2. 分享到OpenClaw社区 (ClawHub)"
echo "   3. 考虑添加GitHub Actions自动化"