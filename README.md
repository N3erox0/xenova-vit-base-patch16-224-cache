# Xenova vit-base-patch16-224 transformers cache package

这是 `@xenova/transformers` 可用的 `Xenova/vit-base-patch16-224` 模型缓存包，适合目标服务器无法访问 `hf-mirror.com` / `huggingface.co` 时离线部署。

## 包含文件

压缩包：

```txt
dist/vit-base-patch16-224-main.tar.gz
```

解压后结构：

```txt
main/config.json
main/preprocessor_config.json
main/onnx/model_quantized.onnx
```

说明：该模型仓库实际不包含 `tokenizer.json` 和 `tokenizer_config.json`，因为这是图像模型，不需要 tokenizer。

## 安装到服务器缓存目录

将压缩包上传到服务器后执行：

```bash
target="/root/.cache/huggingface/hub/models--Xenova--vit-base-patch16-224/snapshots"
mkdir -p "$target"
tar -xzf vit-base-patch16-224-main.tar.gz -C "$target"
ls -lh "$target/main" "$target/main/onnx"
```

如果在本项目目录中执行，也可以使用脚本：

```bash
./scripts/install-to-hf-cache.sh
```

指定目标目录：

```bash
./scripts/install-to-hf-cache.sh dist/vit-base-patch16-224-main.tar.gz /root/.cache/huggingface/hub/models--Xenova--vit-base-patch16-224/snapshots
```

## 校验

```bash
sha256sum -c checksums.sha256
```

当前压缩包 SHA256：

```txt
f457824794f1b6a9153aa263625f1f0a5658b238e3765fcb49461e576dcaa46a
```

## GitHub 注意事项

该压缩包约 67MB，低于 GitHub 单文件 100MB 硬限制，但超过 50MB 会有大文件提示。若后续模型文件继续变大，建议改用 GitHub Releases 或 Git LFS。
