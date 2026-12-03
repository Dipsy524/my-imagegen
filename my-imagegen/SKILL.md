---
name: my-imagegen
description: 在 Windows 的 Codex 中复用当前 API Key 供应商生成 PNG。用于按文字描述生成图片，或根据文字反馈重新生成。
---

# my-imagegen

从技能目录定位 [scripts/genimg.ps1](scripts/genimg.ps1)，在 PowerShell 中调用。将脚本路径替换为实际绝对路径，按 PowerShell 的参数规则传入提示词。

```powershell
& '<技能目录的绝对路径>\scripts\genimg.ps1' -Prompt '<画面描述>' -OutFile '<输出路径.png>'
```

- `-Model` 默认使用 `gpt-image-2.6-sunburst`。如果服务使用不同的图像模型，通过此参数指定。
- `-Size` 默认使用 `1024x1024`。服务支持时可选 `1536x1024` 或 `1024x1536`。
- `-OutFile` 省略时在当前目录生成文件。保留多个版本时使用不同文件名。
- 成功后根据 `IMAGE_SAVED` 给出图片的绝对路径，支持时直接预览。失败时转述脚本的诊断。
- API 地址和凭据由脚本读取用户自己的 Codex 配置。提供支持时以脚本诊断为准，提醒用户在 Codex 内检查当前供应商配置。