#!/usr/bin/env python3
"""
ChatGPT 图像生成 API 使用脚本
使用方法: python3 generate_image.py "你的提示词" [输出文件名]
"""

import sys
import json
import base64
import os
import requests
from pathlib import Path

# API 配置从环境读取，避免把凭据写入源码或文档。
API_KEY = os.environ.get("MX_API_KEY") or os.environ.get("OPENAI_API_KEY")
API_BASE = os.environ.get("MX_API_BASE", "https://mxzzz.xyz/v1").rstrip("/")

def generate_image(prompt: str, output_file: str = None, size: str = "1024x1024"):
    """
    生成图片

    参数:
        prompt: 图片描述提示词（中英文均可）
        output_file: 输出文件路径，默认为 generated_image.png
        size: 图片尺寸，可选: 256x256, 512x512, 1024x1024

    返回:
        成功返回文件路径，失败返回 None
    """
    if output_file is None:
        output_file = "generated_image.png"

    if not API_KEY:
        print("❌ 未配置 API key，请先设置 MX_API_KEY（或 OPENAI_API_KEY）")
        return None

    url = f"{API_BASE}/images/generations"
    headers = {
        "Content-Type": "application/json",
        "Authorization": f"Bearer {API_KEY}"
    }
    payload = {
        "model": "gpt-image-2",
        "prompt": prompt,
        "n": 1,
        "size": size
    }

    print(f"🎨 正在生成图片...")
    print(f"📝 提示词: {prompt}")
    print(f"📐 尺寸: {size}")

    try:
        response = requests.post(url, headers=headers, json=payload, timeout=120)
        response.raise_for_status()

        data = response.json()

        if 'data' not in data or len(data['data']) == 0:
            print(f"❌ 错误: 响应中没有图片数据")
            print(f"   响应: {data}")
            return None

        # 获取 base64 编码的图片
        img_b64 = data['data'][0].get('b64_json')
        if not img_b64:
            print(f"❌ 错误: 未找到 b64_json 字段")
            return None

        # 解码并保存
        img_bytes = base64.b64decode(img_b64)
        output_path = Path(output_file)
        output_path.write_bytes(img_bytes)

        print(f"✅ 图片已生成!")
        print(f"💾 保存到: {output_path.absolute()}")
        print(f"📊 大小: {len(img_bytes):,} 字节")

        return str(output_path.absolute())

    except requests.exceptions.RequestException as e:
        print(f"❌ 网络错误: {e}")
        return None
    except json.JSONDecodeError as e:
        print(f"❌ JSON解析错误: {e}")
        return None
    except Exception as e:
        print(f"❌ 未知错误: {e}")
        return None

def main():
    if len(sys.argv) < 2:
        print("使用方法:")
        print("  python3 generate_image.py '提示词' [输出文件] [尺寸]")
        print()
        print("示例:")
        print("  python3 generate_image.py '一只可爱的猫'")
        print("  python3 generate_image.py '像素风格渔村' village.png")
        print("  python3 generate_image.py '16位像素艺术渔村' village.png 512x512")
        print()
        print("可用尺寸: 256x256, 512x512, 1024x1024 (默认)")
        sys.exit(1)

    prompt = sys.argv[1]
    output_file = sys.argv[2] if len(sys.argv) > 2 else "generated_image.png"
    size = sys.argv[3] if len(sys.argv) > 3 else "1024x1024"

    # 验证尺寸
    valid_sizes = ["256x256", "512x512", "1024x1024"]
    if size not in valid_sizes:
        print(f"❌ 无效的尺寸: {size}")
        print(f"   可用尺寸: {', '.join(valid_sizes)}")
        sys.exit(1)

    result = generate_image(prompt, output_file, size)

    if result:
        sys.exit(0)
    else:
        sys.exit(1)

if __name__ == "__main__":
    main()
