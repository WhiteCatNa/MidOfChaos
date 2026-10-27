# ChatGPT 图像生成 API 使用指南

## API 信息

- **API 端点**: `https://mxzzz.xyz/v1`
- **API Key**: 通过环境变量 `MX_API_KEY` 提供（不要把真实 key 写进文件）
- **模型**: `gpt-image-2`
- **支持尺寸**: 256x256, 512x512, 1024x1024

## 快速开始

### 使用 Python 脚本（推荐）

```bash
# 配置凭据（仅在当前 shell 有效）
export MX_API_KEY="<your-api-key>"

# 基本用法
python3 tools/generate_image.py "你的提示词"

# 指定输出文件
python3 tools/generate_image.py "一只可爱的猫" output.png

# 指定尺寸
python3 tools/generate_image.py "像素艺术渔村" village.png 512x512
```

### 使用 curl 命令

```bash
curl -X POST https://mxzzz.xyz/v1/images/generations \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${MX_API_KEY}" \
  -d '{
    "model": "gpt-image-2",
    "prompt": "你的提示词",
    "n": 1,
    "size": "1024x1024"
  }' > response.json
```

## 示例提示词

### 游戏资源生成

```bash
# 像素艺术风格
python3 tools/generate_image.py "16-bit pixel art character sprite sheet, fisherman with fishing rod, 4 directions, retro game style"

# 场景背景
python3 tools/generate_image.py "Top-down pixel art fishing village by the sea, small wooden shop, docks, boats, 16-bit retro style"

# UI 元素
python3 tools/generate_image.py "Game UI elements: health bar, stamina bar, inventory slots, pixel art style, transparent background"
```

### 概念艺术

```bash
# 角色设计
python3 tools/generate_image.py "Concept art of a kind old fisherman, Chinese village style, friendly face, wearing traditional clothing"

# 环境设计
python3 tools/generate_image.py "Coastal fishing village during low tide, mudflats, wooden pier, traditional Chinese architecture, concept art"
```

### 潮间带游戏相关

```bash
# 游戏 Logo
python3 tools/generate_image.py "Game logo for '潮间带' (Intertidal), fishing village theme, Chinese characters, clean design" logo.png

# NPC 头像
python3 tools/generate_image.py "Portrait of Chen, old fisherman character, friendly smile, pixel art style, 64x64" chen.png 256x256

# 道具图标
python3 tools/generate_image.py "Game icons: clam, oyster, seaweed, fish, pixel art style, 16x16 grid" items.png 512x512
```

## API 响应格式

成功响应示例：
```json
{
  "created": 1788081454,
  "data": [
    {
      "b64_json": "iVBORw0KGgoAAAANSUhEUgAA..."
    }
  ]
}
```

错误响应示例：
```json
{
  "error": {
    "message": "当前模型不可用，请更换模型或联系管理员。",
    "type": "MODEL_NOT_AVAILABLE",
    "code": "MODEL_NOT_AVAILABLE",
    "request_id": "..."
  }
}
```

## 提示词技巧

### 风格关键词
- **像素艺术**: `pixel art`, `16-bit`, `8-bit`, `retro game style`
- **概念艺术**: `concept art`, `detailed illustration`, `professional artwork`
- **游戏 UI**: `game UI`, `interface elements`, `clean design`

### 质量提升
- 添加 `high quality`, `detailed`, `professional`
- 指定艺术风格：`in the style of Stardew Valley`, `像素工房风格`
- 指定视角：`top-down view`, `side view`, `isometric`

### 避免的词汇
- 避免过于复杂的描述
- 避免负面词汇（API 可能不支持 negative prompts）
- 保持提示词在 1-2 句话之间

## Python 代码示例

```python
import requests
import base64
from pathlib import Path

def generate_image(prompt, output_file="output.png"):
    url = "https://mxzzz.xyz/v1/images/generations"
    headers = {
        "Content-Type": "application/json",
        "Authorization": f"Bearer {os.environ['MX_API_KEY']}"
    }
    payload = {
        "model": "gpt-image-2",
        "prompt": prompt,
        "n": 1,
        "size": "1024x1024"
    }
    
    response = requests.post(url, headers=headers, json=payload)
    data = response.json()
    
    if 'data' in data:
        img_b64 = data['data'][0]['b64_json']
        img_bytes = base64.b64decode(img_b64)
        Path(output_file).write_bytes(img_bytes)
        print(f"✅ 图片已保存到: {output_file}")
        return True
    else:
        print(f"❌ 生成失败: {data}")
        return False

# 使用示例
generate_image("A beautiful sunset over the ocean")
```

## 注意事项

1. **速度**: 图片生成通常需要 20-60 秒，大尺寸图片时间更长
2. **尺寸选择**: 
   - `256x256`: 快速原型，图标
   - `512x512`: 平衡质量和速度
   - `1024x1024`: 最高质量，详细场景
3. **成本**: 请合理使用 API，避免频繁请求
4. **中英文**: 提示词支持中英文混合

## 故障排除

### 问题: "当前模型不可用"
- 确认使用的模型名称是 `gpt-image-2`
- 检查 API key 是否正确

### 问题: 超时
- 增加 timeout 参数（默认 120 秒）
- 尝试使用更小的图片尺寸

### 问题: 图片质量不佳
- 优化提示词，添加风格关键词
- 使用更大的图片尺寸
- 多次生成，选择最佳结果

## 相关资源

- **项目目录**: `/Volumes/SU700/MidOfChaos`
- **生成脚本**: `tools/generate_image.py`
- **测试图片**: `/tmp/generated_*.png`

---

最后更新: 2026-08-30
