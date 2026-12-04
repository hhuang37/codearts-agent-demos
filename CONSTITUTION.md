# 文档宪法 · Documentation Constitution

适用于本仓库的所有文档，以及由本仓库维护的任何多语言版本。改动文档前先读这一页。

Applies to every document in this repository and to every language variant maintained here. Read this page before changing any document.

---

## 第一条 · 截图不可删

1.1 源文档里的每一张截图都是正文的一部分，**不得删除、替换、改名或合并**。

1.2 翻译、改写或重排结构时，截图必须原样保留：**数量不得减少，先后顺序不得改变，所在章节不得挪走**。

1.3 只允许修改图片的 alt 文字与图注，使其与译文一致。

1.4 认为某张截图已过时，先提出并等确认；确认之前照原样保留。

1.5 同一张图在源文档出现几次，译文就出现几次（例如在触发设置和 SWR 两处复用的 `07-swr-tag.png`）。

## 第二条 · 中文是唯一源

2.1 中文文档是事实来源，英文及其他语言版本由它派生。

2.2 中文更新后必须同步译文，不得只改一侧。

2.3 图片以源文档引用的资源目录为准，和文档一起提交。

## 第三条 · 图片必须落库

3.1 禁止引用本机绝对路径（如 `C:\Users\...\typora-user-images\...`）或只在本地存在的临时文件。

3.2 新增截图放进文档同级的资源目录，用稳定且可读的文件名：序号 + 语义，如 `13a-elb-service-link.png`。

3.3 提交前确认图片已被 git 跟踪，而不是只在工作区。

## 第四条 · 提交前自检

推送文档改动前运行这两条：

```powershell
# 1. 中文源文档 -> 英文版：源文档的截图必须全部出现在译文里，顺序一致
powershell -File .\scripts\check-doc-images.ps1 `
  -Source "..\成品文档\SDLC_start_from_scratch_整理版.md" `
  -Translation ".\fastcrm-sdlc\README.md" `
  -AllowExtraInTranslation

# 2. 仓库内中英两版：数量与顺序必须完全一致
powershell -File .\scripts\check-doc-images.ps1 `
  -Source ".\fastcrm-sdlc\README.zh-CN.md" `
  -Translation ".\fastcrm-sdlc\README.md"
```

检查四项：无绝对路径、图片文件存在、两侧图片数量一致、两侧图片顺序一致。任一项不通过就不提交。

## 第五条 · 唯一的例外

只有用户明确要求删除某张截图时才可删除。删除时在提交信息里写明删了哪一张、为什么删。

---

## Article 1 · Screenshots are never removed

1.1 Every screenshot in a source document is part of the content. It **must not be deleted, replaced, renamed, or merged**.

1.2 When translating, rewriting, or restructuring, screenshots stay exactly as they are: **the count never goes down, the order never changes, and the section never moves**.

1.3 Only the alt text and figure captions may be edited, to match the translated prose.

1.4 If a screenshot looks outdated, raise it and wait for confirmation. Keep it unchanged until then.

1.5 A screenshot that appears N times in the source appears N times in the translation (for example `07-swr-tag.png`, reused in both the trigger and SWR sections).

## Article 2 · Chinese is the single source

2.1 The Chinese document is the source of truth. English and other language versions derive from it.

2.2 When the Chinese document changes, the translation follows. Never update only one side.

2.3 Images come from the resource directory the source document references and are committed together with the document.

## Article 3 · Images must be committed

3.1 Never reference a local absolute path (such as `C:\Users\...\typora-user-images\...`) or a temporary file that exists only on one machine.

3.2 Put new screenshots in the resource directory next to the document, with a stable readable name: sequence number plus meaning, such as `13a-elb-service-link.png`.

3.3 Before committing, confirm the image is tracked by git, not only present in the working tree.

## Article 4 · Check before pushing

Run both checks before pushing any documentation change:

```powershell
# 1. Chinese source -> English version: every source screenshot must appear, in order
powershell -File .\scripts\check-doc-images.ps1 `
  -Source "..\成品文档\SDLC_start_from_scratch_整理版.md" `
  -Translation ".\fastcrm-sdlc\README.md" `
  -AllowExtraInTranslation

# 2. Chinese and English READMEs in the repo: identical count and order
powershell -File .\scripts\check-doc-images.ps1 `
  -Source ".\fastcrm-sdlc\README.zh-CN.md" `
  -Translation ".\fastcrm-sdlc\README.md"
```

Four checks: no absolute paths, every image file exists, both sides have the same image count, and both sides list images in the same order. If any check fails, do not push.

## Article 5 · The only exception

A screenshot may be deleted only when the user explicitly asks for that screenshot to be deleted. Record which one and why in the commit message.
