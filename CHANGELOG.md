# 更新记录

## 2026-12-29：外部复检修复

修复了复检发现的问题（不改代码结构与安全边界）：

- **SKILL.md 不再让模型手拼 JSON/URL**：新增 `node serve.mjs new "<原话>"` 与 `node serve.mjs <项目> --ask "<原话>"` 子命令，引号、反斜杠、换行和 URL 编码都由 Node 处理。
- **没有 claude 时不再留下永远转圈的项目**：`/api/new` 先检查 claude 是否存在，找不到返回 `503 no_cli` 和中文提示；首页收到 `no_cli` 时直接显示这句提示。
- **修 `node serve.mjs <项目>` 崩溃**：命令分发移到文件末尾，避免在 `REGISTRY` 初始化前调用 `projectDir()` 触发 `ReferenceError`。
- **README 整理**：修复损坏的代码围栏；把原先 1300 字的书籍预处理条目精简为短条目，细节移到 [`docs/books.md`](docs/books.md)；重写提问辅助说明、删掉空条目和自我否定的来源说明；Mac 安装命令改为本仓库地址。
- **install.sh**：仓库地址改为 `adsqzz/Vibe-Learning`（可用 `VIBE_LEARNING_REPO` 覆盖），避免在 Mac 上装成上游版本。
- **AGENTS.md**：补齐 `install.ps1`、`pdfprep.mjs`、`windows/*` 和 Windows 下的命令说明。

验证方式：对全部 `.mjs` 执行 `node --check`、`bash -n install.sh`；无 claude 时 `POST /api/new` 应返回 503、首页应显示服务器给的中文提示；抽测错误 Content-Type（415）、无 Origin（403）、vendor 路径穿越（404）；用 mock claude 调 CLI `new`（原话含引号/`&`/`#`/`+`）、`--ask`、不存在项目、缺参数、`stop`；对测试项目运行 `node check.mjs <项目目录>` 做四窗口回归。

## 2026-12-29：文档与维护补强（第二轮复检）

- `AGENTS.md` 补上 `docs/books.md`、`CHANGELOG.md` 文件表，并增加规则：每次改完在 `CHANGELOG.md` 对应日期下记一笔（改了什么、为什么、怎么验证）。
- `package.json` 版本从 `1.0.0` 升到 `1.1.0`。
- 新增 `.github/workflows/ci.yml`：语法检查 + 起临时服务验证无 claude 时 503、Host 伪造 403、vendor 路径穿越 404。
- 修正 `docs/books.md` 中「书名/文件名」的表述；`CHANGELOG.md` 的验证段改为写验证方式而非一次性结论。
- `windows/README.md` 精简为当前安装步骤、Windows 与 Mac 的差异、已知限制、上游更新后如何重新适配；原「改过的文件」历史逐项记录迁入本文件并按日期/模块拆分（原 1 万字符单行拆成小节）。
- `LICENSE` 保留上游版权并补 `Copyright (c) 2026 Endless_ZH`。

验证方式：`node --check` 全部 `.mjs`、`bash -n install.sh`、`python -c "import yaml; yaml.safe_load(open('.github/workflows/ci.yml', encoding='utf-8'))"` 校验 CI YAML；按 CI 同样步骤在本地验证服务启动与安全边界。

## 2026-12-28：书籍预处理、全局书籍库与按计划分配（详细记录）

### 预处理模块 `pdfprep.mjs`

- Node 内置 + 系统 `pdftotext`/`pdftoppm`/`tesseract`，零 npm/Python 依赖；EPUB 用 Node `zlib` 解 zip（container → OPF spine → XHTML 文本 + nav/ncx 目录）。
- `extractBook` 落 `<notebookBase>/books/<id>/`（Windows 默认 `F:\AI study\books\<id>`；首页「书籍预处理」与项目页共用，项目页按 `sourcePath` 自动匹配，`sourceDirs()` 把匹配的书籍目录加给 AI 读）；含 `book.json`、`full_text.txt`、`chapters/`、`summaries/`、`grounding.json`、`grounding-report.json`。扫描版标 `needs_ocr`。
- `ocrBook` 支持 `ocrmypdf`（没装则提示）、`tesseract`（`pdftoppm` 逐页，语言 `chi_sim+eng` 缺则 `eng`）或改换一份 OCR 版 PDF（`engine:'' + sourcePath`，同步改 `topic.sources`）。
- `detectChapters` 移植 book-to-skill 的 `Chapter`/`Part`/`第N章`/`附录`/`Appendix`/`##` 标题识别与约 60k 字兜底；目录页整页跳过（无点线/页码的目录也跳过），同名章节合并，重新抽取时摘要按章节标题复用、grounding claims 章号重映射。
- `groundCheckBook` 移植 claims 的 term 必须落在声明章节页范围（`UNFOUND`/`WRONG_CHAPTER`）、数字 vs 列举（英文 + 中文量词）、例子小节需 claims。
- `summarizeBookChapter` 用 `runAgent` haiku（`settings.pdfSummaryModel` 可改）逐章出 `summary_md + claims`，失败带 findings 自动重试一次。
- 预处理阶段按标题规则 `chapterSkipReason` 给前置/序言/目录/版权/开头、附录/索引/参考文献/致谢/后记等章节打 `skippable`/`skipReason`「可略」标签；`applySkipFlags` 在每次 `readBook`/`listBooks` 时刷新，旧书不用重新抽取即时生效。

### 书籍库、导出与跨电脑识别

- 全局书籍库 `<notebookBase>/books/<id>/`（不占 C 盘数据目录、各项目共用）；无总索引，每次扫 `books/*/book.json`，整文件夹拷到另一台电脑也能识别。
- 首页 `home.html` 加「书籍预处理（提前处理 PDF / EPUB）」入口和 `#prepview` 书籍库列表：添加文件可多选逐本抽取、打开预处理、导出分类默认「未分类」；两页预处理视图都有「选择导出文件夹…」（`/api/pick-folder`，存 `localStorage` `vl:bookExportDir`，导出请求带 `dir`，服务端校验绝对路径；默认 `<notebookBase>/书籍导出/`，可用「用默认」还原）。
- 导出到 `<导出文件夹>/<分类>/<书名>/`，含原书 PDF/EPUB 副本、`目录索引.md`、`chapters/`、`summaries/`、检查报告；项目用到已导出的书时，若还在「未分类」，`reconcileExports` 调 `books.reclassifyExport` 自动挪到 `<导出文件夹>/<项目标题>/<书名>/`（手动分类/自定义位置不动，`preparing` 期间跳过等最终标题，`normalizeExportPath` 修正旧目录名尾部空格）。
- 跨电脑识别：`book.json` 记 `sourceSize`/`sourceHash`（大小 + 头尾各 64KB sha1，`materializeBook` 写入，list 时给旧记录补写）；`findBookForSource` 按 原路径 → 指纹 → 旧记录（无指纹时按大小+文件名，或原路径本机不存在+文件名）匹配并回写 `sourcePath`，`extractBook` 复用匹配到的 id 不建重复目录；`rebindSources` 用于项目 list、`reconcileExports`、`sourceDirs`；list 返回 `sourceMissing`，新增 `POST /api/books/relink` 及「关联本机原书…」按钮。
- `serve.mjs` 新增全局 `/api/books/*` 与项目 `/<slug>/api/books/*` 两套路由（list 含 tools/exportBase；extract/ocr/summarize/check/export/open/file）。
- 打开文件夹改为 `openFolderWin(target)`：PowerShell + Shell COM `Shell.Application.Open`（已有同路径窗口就复用），`VLActivate` P/Invoke 做 `ShowWindow(SW_RESTORE)` + `SetWindowPos(HWND_TOPMOST)` 切回 `NOTOPMOST` + `AttachThreadInput` + Alt 键解锁 + `SetForegroundWindow`，失败回退 `explorer.exe`；去掉 `windowsHide` 修 Explorer 隐藏窗口；`safeFileName` 先 `.slice(0,40)` 再 `replace(/[. ]+$/g,'')` 修导出目录名尾空格；`pickFiles` 过滤器扩 `.epub`。
- `template.html` 参照弹窗 PDF/EPUB 行加「预处理 / 查看」按钮和状态，新增 `#prepview` 全屏预处理页（OCR 三路径、章节列表、摘要/问题查看、逐章/全部生成、重跑检查、导出/打开文件夹）；`buildPrompt` 的 `bookBrief` 列摘要/章节路径并标注已分章来源。

### 多书按计划分配（方案 A）

- 接口：`POST /<slug>/api/books/plan`（haiku 按 `topic.plan` 和书章节目录分配，校验 bookId/phaseId/chapter，没提到的补 `extra`，扫描版等进 blocked，无 plan 时一并生成 steps；要求覆盖每本书实质章节，同书可多条不同 phase，故事等可进 `skipped`；服务端兜底把没分配也没 skipped 的章节补进该书 `extra`）；`POST /<slug>/api/books/plan/save`（手动改阶段/章节，`userEdited`，以提交 assignments 为准，允许一本书 0 阶段，已完成阶段新增章节自动重新打开）；`POST /<slug>/api/books/cleanup`（`unlink` 只取消引用；`archive` 检查其他项目引用后把 `books/<id>` 与导出副本移到 `<notebookBase>/_已删除书籍/<时间>-<id>/` 可恢复，原书不动）；`updateSources`/`setGoal` 同步裁剪/清空 `topic.bookPlan`。
- 计划弹窗按书分组（`planCardsModel` 从 `TOPIC.sources` + `BOOKS` + `editing.assignments` 生成每本书一张卡）：每本书只列一次；`＋ 添加阶段` 自动选未用过的阶段，`－` 删除一个阶段，同书同阶段改选时合并；「删除这本书」先保存编辑再从参照和计划移除（原 PDF / 库文件保留）。
- 章节勾选用二级 `<dialog id="pickmodal">`：其他阶段已选章节显示灰色 disabled checked +「已在 pX」标签；提供「全选」「选择重点」（不选可略章节），保留「可略」标签及原因；确定后写回 `a.chapters`。
- 新加进参照的 PDF 自动出现书卡：已抽章显示书名，未抽章显示文件名 +「抽章」按钮；扫描版/缺文件列为未就绪可去预处理/OCR。
- 按需摘要：「处理当前阶段」只摘要当前未完成阶段分配章节；「处理全部已分配章节（含补充阅读）」覆盖所有 assignments；逐章调 summarize，失败继续并汇报；被标可略的章节不参与，重新勾选则参与并从 `bookPlan.skipped` 去掉。
- 学习目标弹窗显示阶段分配的书/章节、补充阅读/待处理、当前阶段/已学完；`buildPrompt` 注入 `【书籍分配计划】`（当前阶段、各阶段分配的书/章节、补充阅读、已略过、待处理 + 优先读当前阶段分配章节）；从参照去掉的书被 `srcKeySet`/`sourceDirs` 过滤。
- 阶段进度与重开：`render.mjs listTopics` 返回 `plan {total,done,current,title,allDone}`，首页卡片显示「阶段 x/y：当前阶段名」/「阶段全部完成」；学习页 `renderGoalBar` 显示「阶段 x/y：当前标题」；`saveBookPlan` 若已完成阶段新增章节（按 bookId|phaseId 章节差集）则把该阶段 `done=false`、删 `doneAt`，响应带 `plan`/`reopened`，前端同步并提示重新打开。
- 清理弹窗列出已学完阶段的书，可只取消引用（保留文件、可秒加回）或不再引用并移走预处理文件（移到 `_已删除书籍/` 可恢复）；其他项目仍引用同一 `sourcePath` 时 archive 返回 409。

验证方式：用 mock AI 对 3 本小书跑 `POST books/plan` 校验无效 phase/chapter 过滤、同书多阶段、skipped 与自动补 `extra`；真实 haiku 跑分配；无头 Edge 跑分配弹窗（加阶段、章节弹窗、跨阶段灰显、全选/选择重点、保存重开、删除、新 PDF 抽章）；CDP 拦截 `api/ask` 检查 `【书籍分配计划】`；用隔离数据目录调 summarize 检查只处理分配章节、重开 done 阶段、unlink/archive 与回读复用；对测试项目运行 `node check.mjs <项目目录>` 四窗口回归。

## 2026-12-23：可访问性审计修复与备注卡片标题栏

- **Modern Web Guidance + Chrome DevTools MCP 审计修复**：① `#modal` 从手写 `div role=dialog aria-modal` 改为原生 `<dialog>` + `openModal()/closeModal()`（`showModal()` 自动 inert 背景/锁焦点/Esc/关闭焦点回到触发按钮；CSS 改 `.modal[open]{display:flex}`、`::backdrop` 透明，删掉 role/aria-modal）；② `--ink-3` 对比度：浅色 `#7A8491→#5F6B78`，深色 `#737E8A→#8A95A3`；③ 学习页 `<section class="view">` 改 `<main>`，问题 `.q` 改 `<h2>`；④ 卡片追问 textarea 加 `id`/`name`/`aria-label`；⑤ `GET /favicon.svg` 返回 `mac/icon.svg`，两页加 `<link rel="icon">` + `<meta name="description">`；⑥ `copyText` 的 execCommand 兜底补 `previousFocus.focus()`。
- **备注卡片标题栏：改标题 + 折叠**：侧栏备注卡片顶部新增 `.card-head`（折叠按钮 ▾/▸ + 标题 + ✎）；点标题栏折叠成只剩标题栏，再点展开（折叠状态存 `localStorage` 的 `vl:<slug>:collapsed`，重画/刷新保持）；点 ✎ 或备注整页「改标题」调 `prompt()` 改标题，存到带 `anchor` 的那条问答的 `title` 字段（草稿存 `S.draft.title`，`settle` 时落到第一条问答），留空恢复默认（`anchor.text`）；`pageLabel()` 优先用 `noteTitleOf(t)` → 目录/面包屑/备注整页标题同步；`openMap()` 块头也优先显示标题（无标题仍「引文」）。

## 2026-12-20：笔记本、完整代码式子与保存位置

- **笔记本**：`serve.mjs` 的 `notebookBase()`（`VIBE_LEARNING_NOTEBOOK` / `settings.notebookDir`，默认 Windows `F:\AI study`，其它系统 `~/VibeLearning笔记本`）；一个项目一个文档：`projectNotebook(slug, topic)` 用 `topic.notebook` 记文件名（没有就按 `安全项目名-笔记.md` 生成，同名且 marker 不属于本项目则加 slug 后缀），首次保存写入 `<!-- vl-project:<slug> -->` 并回写 `topic.json`；图片统一存 `<base>/VibeLearning笔记图片/`，md 用相对路径引用；接口 `GET /api/notebook?slug=`、`POST /api/notebook/save`（整条含嵌套卡片/摘录/单卡；draw/steps SVG→PNG 用 Edge/Chrome 无头）、`POST /api/notebook/open`、`GET /api/notebook/img/<file>`；`template.html` 弹窗请求带 `?slug=`，图片重写 `/api/notebook/img/`。
- **代码类题目必须给完整代码式子**：`answer-spec.md` 新增「代码类内容（涉及代码、编程时）」：每次回答除图外必须给完整可照抄代码（完整语句/函数/命令，不用省略号省关键步骤；>40 行给 20–40 行最小可运行核心版）；短代码放 text 块 Markdown 围栏（带语言标记）、标行用 instance 块；图和代码变量名一致；代码块不算讲解文字。`template.html` 的 `looksCode(question)` 按 topic 标题/范围/底稿/起步问题/参照 + 本次问题匹配代码关键词正则，命中时追加完整代码提示。
- **保存位置**：`render.mjs` 把项目目录嵌进页面（`__DIR_JSON__`）；`serve.mjs` 的 `homeData()` 带 `root`；`template.html` 顶部加「保存在哪」按钮和弹窗、每条新回答保存后 toast 显示完整路径、「已存到资料」悬停显示完整路径；`home.html` 底部显示数据总目录。`home.html` 在输入框下加「保存到」一行（路径输入 + `选择文件夹…` + `默认`）；`serve.mjs` 新增 `POST /api/check-dir`、`POST /api/pick-folder`，`POST /api/new` 接受 `saveDir` / `allowNonEmpty`，选了位置的项目记在 `projects.json`，`projectDir()` 统一解析 slug → 文件夹，`deleteTopic` 跨盘用 `cpSync + rmSync` 兜底；`render.mjs` 的 `listTopics/listModels` 接受 `extra`（外部项目表），`renderTopic(dir, root)` 多嵌 `__ROOT_JSON__`；`checkTopic` 的「slug=目录名」从错误降为提醒。

## 2026-12-19：苏格拉底提问模式

- 学习页输入框上方工具行加「苏格拉底提问：开/关」开关（默认开，状态存 `localStorage['vl:socratic']`；复述页/离线自动隐藏）。
- 开启时 `buildPrompt` 在回答格式后追加 `socraticBrief()`：① 问题含糊/似是而非时先别硬答——点出含糊、列 2–3 种理解及各自答案、只反问 1 个问题确认理解和想要的答案；② 问题清楚时先答核心 + 模型图但不过度灌完；③ 末尾用 1 个指向推理/假设/预测的问题检验理解；④ 回答/推理时具体点评对错、卡住只给最小提示、连续两三次才直接讲透；⑤ 说「直接说/给答案/跳过」立即退出反问。引用 `qaGist` 的历史（含上轮反问）让下一轮能接上。

## 2026-12-18：Windows 适配（详细记录）

- **`serve.mjs`**：`resolveClaude()` 在 Windows 上按 `VIBE_LEARNING_CLAUDE` → PATH 里的 `claude.exe`（原生安装 / winget）→ PATH 里 `claude.cmd` 旁边的 `node_modules\@anthropic-ai\claude-code\cli.js` 找 claude；`openBrowser()` Windows 用 `cmd /c start "" <url>`（Mac `open`、Linux `xdg-open`）；后台服务与 claude 子进程加 `windowsHide: true` 避免黑窗；`toolStatus` 取文件名同时认 `/` 和 `\`。
- **`setup.mjs`**：去掉 darwin-only 限制；Windows 分支调用 `windows/make-app.mjs`，用 `node serve.mjs` 拉起服务并轮询 `/__vl`；`findClaudeWin()` 查 `~/.local/bin`、WinGet Links、PATH 里的 `claude.exe` / `claude.cmd`。
- **`SKILL.md`**：安装、更新、卸载按平台分（Windows 用 `install.ps1`、快捷方式和 `%LOCALAPPDATA%\Vibe Learning`）；打开/学习命令为跨平台写法。
- **`install.sh`**：检测到 MINGW/MSYS/CYGWIN 时 `exec powershell.exe -File install.ps1`；仓库地址默认 `adsqzz/Vibe-Learning`。
- **`install.ps1` / `windows/make-app.mjs` / `windows/icon.ico`**：检查 claude、克隆或更新到 `%USERPROFILE%\.claude\skills\vibe-learning`、找或下载 Node（放到 `~/.vibe-learning/_node/bin/node.exe`）、生成 UTF-16 `launcher.vbs`（每次启动合并注册表当前系统/用户 PATH）、桌面和开始菜单快捷方式、图标。
- **`check.mjs` / `e2e.mjs`**：Chrome 候选路径加上 Windows 的 Chrome 和 Edge，`e2e.mjs` 支持 `CHROME` 环境变量。

## 2026-12-18 ~ 2026-12-27：学习目标、提问辅助、学习参照等（按功能）

- **学习目标 + 阶段小目标**：`topic.json` 新增 `goal` 和 `plan [{id,title,check,done,doneAt}]`；首页新增「学习目标」输入（可选）→ `POST /api/new` 带 `goal`；新项目后台 `spawnGoalPlan()` 用 haiku 自动拆 4–6 个阶段小目标写回；学习页 `<header>` 下方新增每条页面置顶的 `.goalbar`（`.app` 改为三行 grid：header / goalbar / view；不随内容滚动）：显示目标 + 进度 + 下一步；没有目标时提示点击设定。点它弹窗（`openGoal`/`paintGoalModal`）可写/改目标（`POST /<slug>/api/goal`，返回 `{goal, plan, warning?}`，清空则清 goal+plan）并对阶段小目标打勾（`POST /<slug>/api/plan` `{toggle:{id,done}}`）；`planGoal()` 要求 title≤30 字动词开头、check≤45 字「怎么算做到」。
- **提问建议**：学习页输入框上方加「不知道问什么？给几个提问建议」按钮；点击调 `POST /<slug>/api/suggest`，服务读 `topic.json` + `data/qa` 拼 prompt 调 haiku（`tools: 'none'`）生成 4 个口语化追问（确认理解/追问机制/举一反三/联系参照），解析 `{"questions":[...]}`；页面 chips 点一条填进输入框并聚焦，再点「换一批」；提问、换页、复述页自动清掉/隐藏。
- **图片提问**：学习页工具行加「＋ 加截图 / 图片」；支持选择图片文件、粘贴网页图片链接（服务下载）、本机图片完整路径（复制进项目）；Ctrl+V 直接粘贴截图上传。`serve.mjs` 新增 `POST /<slug>/api/upload`（≤10MB、校验图片文件头）、`POST /<slug>/api/attach`（URL 下载 / 本地路径复制）、`GET /<slug>/api/attach/<file>`；文件存 `<项目>/data/attach/`；`buildPrompt` 写入附件绝对路径并提示先用 Read 看图再顺着问题讲。
- **备注栏窄窗口布局**：新增 `@media (max-width: 1099px)` 两栏（主干 + 右栏 `clamp(220px, 34vw, 300px)`），单栏阈值降到 599px（≥600px 都保持右栏），避免选中后输入框掉到正文下方。
- **学习参照**：首页「学习参照（可选）」区加「添加 PDF / EPUB 书籍…」（`POST /api/pick-files` 原生多选）和网页/视频链接输入（自动补 `https://`、识别视频站）；`POST /api/new` 接受 `sources`，`cleanSources()` 校验并写进 `topic.json`，`prepareTopic()` 把用户参照合并保留在 AI 找的 sources 前面；回答沿用 sources → prompt 资料清单 + `--add-dir` 授权。
  - 踩坑：服务由 wscript 后台启动没有前台窗口，`OpenFileDialog.ShowDialog()` 会把对话框放到浏览器 / VS Code 后面；修法是先 `Show()` 一个 `TopMost = $true`、1×1、坐标 `(-32000,-32000)` 的屏外 Form 当宿主再 `ShowDialog($owner)`。
  - 两个对话框强制置顶 + 默认目录：`serve.mjs` 的 `PICK_PRELUDE` 共用（宿主窗口 + WinForms Timer 每 120ms 调 C# `VLWin.Tick()`：找本进程 class `#32770` 可见对话框 → `SetWindowPos(HWND_TOPMOST)` + `AttachThreadInput` + `BringWindowToTop` + `SetForegroundWindow` + `SetFocus`，连续两次既是 topmost 又是前台才停表）；`PICK_START_DIR` 默认 `F:\AI study`（可用 `VIBE_LEARNING_PICK_DIR` 改，不存在自动退到最近上级）；文件夹选择用 `IFileOpenDialog`（FOS_PICKFOLDERS）支持跳到起始目录，PDF 用 `OpenFileDialog.InitialDirectory`。
- **已有项目加 / 去参照**：学习页顶部加「参照」按钮（`openRefs()` 弹窗）：列出现有 sources，可加 PDF/链接或去掉。后端新增 `POST /<slug>/api/sources`（`updateSources()`，body `{ add, remove }`），校验复用 `cleanSources()`，按 path/url 归一化去重，写回 `topic.json` 返回新列表，上限 40；页面更新 `TOPIC.sources`，下一次提问的 `buildPrompt` 和 `sourceDirs()` 立刻生效。
