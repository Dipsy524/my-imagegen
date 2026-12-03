# my-imagegen

在 Windows 的 Codex 中，用自己已配置的 API Key 供应商按文字生成 PNG。

## 安装与使用

1. 从 GitHub 下载 ZIP 并解压。把仓库内的 `my-imagegen` 文件夹复制到 `%USERPROFILE%\.agents\skills\` 下，保留目录结构。
2. 在 Codex 中选中你自己的自定义供应商，在供应商界面配置你的 API 请求地址和 API Key。
3. 在 Codex 中输入 `$my-imagegen` 并描述要生成的图片。若技能未出现，重启 Codex。

## 服务要求

API 请求地址需要使用 HTTPS，服务需要提供 `/images/generations` 接口，并在 `data[0].b64_json` 中返回 PNG。默认图像模型为 `gpt-image-2.6-sunburst`，可在请求时指定其他兼容模型。

脚本从 `$CODEX_HOME/config.toml` 读取当前自定义供应商的 `base_url`。未设置 `CODEX_HOME` 时读取 `%USERPROFILE%\.codex`。凭据沿用供应商配置的 API Key。采用 Codex API Key 登录且使用文件存储时，脚本可读取 `auth.json` 中的 `OPENAI_API_KEY`。请在自己的电脑上配置地址和凭据，上传或分享时只使用此仓库的源码和说明。

如果 Windows 因文件来自互联网而拦截脚本，先确认下载来源，再在 ZIP 的文件属性中选择「解除锁定」，然后重新解压。