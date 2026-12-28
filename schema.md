# 文件格式

数据目录：`~/.vibe-learning/`（环境变量 `VIBE_LEARNING_HOME` 可以换）。

| 文件 | 谁写 | 内容 |
|---|---|---|
| `profile.json` | 学习者（可选） | `{"learner": "学习者是谁、喜欢怎么学"}`，新开的项目都带上这段；没有就用默认的 |
| `../AI study/` 下（Windows 默认 `F:\AI study\`，项目外；含笔记本、`books/` 书籍库、`书籍导出/` 默认导出文件夹；`settings.notebookDir` 或环境变量 `VIBE_LEARNING_NOTEBOOK` 可改） | 服务 | 笔记本：**一个项目只有一个文档** `<项目名>-笔记.md`（文件名记在 `topic.json` 的 `notebook` 字段，改标题也不新建；条目用 `<!-- vl-entry:... -->` 标记，按时间往下排）+ `VibeLearning笔记图片/`（回答里的图转成 PNG、附上的截图复制进来，md 里用相对路径引用） |
| `settings.json` | 学习者（可选） | `{"readAnywhere": true}`：页面上的 AI 能读这台电脑上所有的文件。不写的话，只读得到项目自己的文件夹和 `sources` 里写的路径 |
| `server.log` | 服务 | 日志 |
| `projects.json` | 服务 | 选了别的保存位置的项目：`{ "<slug>": "D:\\学习\\数学" }`。项目文件（topic.json、data/qa、files）直接存在那个文件夹里；不在表里、也不在数据目录里的项目不存在。`POST /api/new` 的 `saveDir` 字段可以指定这次项目存到哪 |
| `<slug>/topic.json` | 首页开项目时服务写，后台开题再补全 | 项目名、学习者、资料在哪、底稿、起步问题、`goal`（学习目标）、`plan`（阶段小目标 `[{id,title,check,done}]`）、`bookPlan`（多书分配：`{generatedAt, assignments:[{bookId,sourcePath,phaseId,chapters,reason}], blocked:[{sourcePath,name,reason}], skipped:[{bookId,sourcePath,chapters,reason}], userEdited?}`；phaseId 为 `p1…` 或 `extra`，同一本书可有多条不同阶段 assignment、同书同阶段会合并；chapters 为章节 id 子集，`[]`＝只用目录索引；AI 要给全书实质章节做覆盖，故事/推荐序等可进 `skipped`，没分配到也没 skipped 的章节服务端自动补一条 `extra` assignment（reason 其余章节/放补充阅读）；扫描版等未抽章的进 blocked；去掉参照或清理时同步裁剪，重新规划阶段时清空） |
| `<slug>/data/qa/<id>.json` | 页面写 | 一次问答 |
| `<slug>/files/` | 页面上的 AI 写 | 学习者让它存下的资料（Markdown） |
| `<slug>/data/attach/` | 服务 | 学习者在提问时附上的截图 / 图片（粘贴、选文件上传，或从本机路径 / 图片链接复制下来的）。问答 JSON 的 `attach` 里记着 `{ id, file, name, path }`，页面通过 `api/attach/<file>` 取图，AI 用 Read 读 `path` |
| `<notebookBase>/books/<bookId>/`（Windows 默认 `F:\AI study\books\`） | 服务（书籍参照预处理） | **全局书籍库**（和学习资料放一块，不放 C 盘数据目录；各项目共用；首页「书籍预处理」可提前处理，项目页按 `sourcePath` 自动匹配）。每个预处理的 PDF / EPUB 一本书一个目录（没有额外总索引，服务每次扫 `books/*/book.json`，所以从别的电脑把整个 `<bookId>` 文件夹拷进来也能直接认出来）：`book.json`（id、name、format 为 pdf 或 epub、sourcePath、sourceSize、sourceHash、pages、chars、kind 为 text 或 scanned、ocr `{needed,engine,ocrPath,done}`、outlineSource、exportedTo、exportedProject、chapters 列表含 id/number/title/startLine/endLine/pageStart/pageEnd/file/summaryFile/summaryStatus/findings，以及预处理动态判定的 `skippable`（布尔，前置/序言/目录/版权/开头、附录/索引/参考文献/致谢/后记等按标题规则 `chapterSkipReason` 计算，读 book.json 时 `applySkipFlags` 统一刷新）和 `skipReason`）、`full_text.txt`（`\f` 分页，ground_check 行号基准）、`chapters/chXX-*.md`、`summaries/chXX.md`、`grounding.json`、`grounding-report.json`、可选 `ocr.pdf`。导出到导出文件夹下的 `<导出分类>/<书名>/`（默认 `<notebookBase>/书籍导出/`，预处理页「选择导出文件夹…」可指定任意文件夹，选择存 localStorage `vl:bookExportDir`、每个页面共用；首页默认分类 `未分类`，项目页默认项目标题；内容含 `目录索引.md` + chapters + summaries + 报告 + 原书 PDF/EPUB 副本；之后新建项目或给项目加参照时选中这本书，若导出还在 `未分类`（或之前按本项目旧标题自动分的类），自动挪到 `<导出文件夹>/<项目标题>/<书名>/` 并记 `exportedProject`，用户手动分类/指定位置的不会动；`book.json` 的 `exportedTo` 随之更新） |
| `<slug>/media/`、`<slug>/source/` | 做课程的工具 | 只有课程项目有：笔记里的截图；老师的原话，一块一份 |
| `_course/…` | 做课程的工具 | 只有课程项目有。下划线开头，不算项目 |
| `_deleted/<日期时间>-<slug>/` | 服务 | 首页上删掉的项目，整个挪到这里，首页不再列。挪回数据目录、去掉前面的日期时间就找回来了。下划线开头，不算项目 |
| `_deleted/<slug>-备注/qa/<id>.json` | 服务 | 学习页上删掉的备注（连同挂在它下面的备注），每个问答挪到这里。挪回 `<slug>/data/qa/` 就找回来了 |

学习页不再生成 `index.html`：服务每次打开都用 `template.html` 现场生成。以前留下的 `index.html`、`meta.json` 没用了，留着不影响。

学习者的问答和资料，不改不删，除非学习者要求。改数据前先看清每个文件是谁写的，学习者可能刚在页面上问过。

## topic.json

```jsonc
{
  "schema": 2,
  "slug": "mvs1j7ovsvz",             // 小写字母、数字、连字符；和目录名一样
  "title": "VS Code 怎么用",          // 主题名，短
  "scope": "这次想弄懂什么，一句话",
  "learner": "学习者是谁、会什么、为什么学、喜欢怎么学",
  "goal": "学完想达到什么程度，一句话（可选）。学习页最上面置顶显示；改了目标自动让 AI 重新拆阶段小目标",
  "plan": [                           // 按 goal 自动拆出来的阶段小目标；学习页弹窗里可打勾
    { "id": "p1", "title": "复述贝叶斯公式并解释四个要素", "check": "能默写公式，并说清先验、似然、后验各代表什么", "done": false }
  ],
  "sources": [                        // 页面上的 AI 需要事实时去读、去查的地方；路径写绝对路径
    { "path": "/Users/me/Projects/my-site", "note": "他自己的代码，主要逻辑在哪个文件" },
    { "url": "https://code.visualstudio.com/docs", "note": "官方文档" }
  ],
  "brief": "底稿：整理好的事实、数字、学习者自己的情况。页面上的 AI 每次都会读到",
  "starters": ["可以从这里问起的问题，2 到 4 个"],
  "createdAt": "2026-10-27T00:00:00.000Z",
  "preparing": true,                  // 只在刚开的项目上：后台还在起标题、写底稿；写好了就去掉
  "course": {                         // 只有课程项目有（做课程的工具写，公开版不带这个工具）：一门视频课的一集
    "id": "python",                   // 课的 id：同一门课的几集写一样的，首页按它收成一张卡片，这门课的页在 /_course/<id>/
    "name": "某门课", "no": 1, "total": 9, "teacher": "谁讲的",
    "duration": "2:02:28",            // 视频多长
    "video": "/Users/me/Movies/…/01.mp4"  // 视频文件；页面从 <slug>/video 播放，能拖进度条
  }
}
```

`sources` 里有敏感文件（密钥、密码）时，在 `note` 里写明「只看结构，不写出来」。

## data/qa/<id>.json：一次问答

```jsonc
{
  "id": "q1a17c555744",               // 和文件名一样
  "at": "2026-10-27T00:00:00.000Z",
  "q": "学习者的问题",
  "thread": "mvqp1x2abc",              // 可选：在哪条备注那一页里；没有就是开头那一页
  "anchor": { "qa": "<问答 id>", "start": 30, "end": 38, "text": "选中的那段" },  // 只有一条备注的第一个问答有：从哪个问答的回答里、哪一段长出来
  "title": "自己改过的备注标题",            // 可选，只在备注的第一个问答上：侧边卡片标题栏、目录、地图都显示它；没有就用 anchor.text
  "retell": { "qa": "<问答 id>" },      // 只有一页复述的第一个问答有：复述的是哪个回答。复述页也用 thread 记一页，但不挂在原文下面
  "lesson": { "part": "learn", "no": 2, "from": 1260, "to": 3900, "raw": "/…/source/块2 ….md" },
                                       // 只有课程项目的笔记有（做课程的工具写）：part 是 pre（预习）、learn（学）、review（复习）；
                                       // 学的那几块还有第几块、视频里从几秒到几秒、这一块老师原话的文件。笔记不算学习者问的问题
  "near": "<笔记的问答 id>",            // 只在课程项目开头那一页上学习者问的问题上：问的时候正在看笔记的哪一块，回答就接在那一块后面
  "color": "red",                      // 可选，只在带 anchor 或 retell 的那个问答上：学习者给这一页（这条备注）标的颜色，red、pink、coral、orange、brown、sand、lime、green、mint、teal、cyan、sky、indigo、violet、purple、magenta、gray、slate 之一
  "blocks": [                          // 回答本身：text、view、saved，格式见 answer-spec.md。课程的笔记里还有 img、fold 和一步一张图的 steps，见下面
    { "t": "text", "md": "……" },
    { "t": "view", "kind": "flow", "…": "…" }
  ],
  "interrupted": true,                 // 可选：回答中途断了，存下的是收到的部分
  "marks": [                           // 可选：学习者在这个回答里标黄的地方
    { "start": 12, "end": 40, "text": "标记的原文" }  // 在回答文字（textContent）里的位置；对不上时按原文找
  ],
  "qmarks": [                          // 可选：学习者在自己的问题里标黄的地方，位置算在问题文字 q 里
    { "start": 0, "end": 4, "text": "标记的原文" }
  ]
}
```

`blocks` 里复述页上 AI 画的图（`kind: "draw"`），学习者点了「收进思维模型」，会多一个 `"kept": "<收进来的时间>"`，首页的「思维模型」一栏就列这些图；再点一下取消，字段删掉。

一步步翻的图（`kind: "steps"`，「上一步」「下一步」翻）有两种写法。每一页的话有两种放法：`say` 是已经画在图里的那句话的纯文字，页面上不另显示，只给目录、搜索和后面的回答读（边讲边画）；`md` 是旧写法，显示在图上面。

- 页面上的 AI 回答用的：只有一张完整的图，`{"t":"view","kind":"steps","title":"……","alt":"……","steps":[{"say":"第 1 页图里那句话"},{"say":"……"}],"svg":"<svg…>"}`。图里的东西标 `data-step="2"`（第 2 页起出来）或 `data-step="2-3"`（只在第 2 到 3 页），翻到哪页亮到哪；不标的一直在。图里的话包在 `data-say="3"` 里：第 3 页出来，翻过去以后变淡。
- 课程笔记用的（做课程的工具写）：一页一张图，`steps` 里每页带自己的 `svg`：`{"t":"view","kind":"steps","title":"……","alt":"……","steps":[{"svg":"<svg…>","say":"这一页图里那句话"}]}`。前面几页的话变淡，画图时就画好。

课程笔记里另外两种块（只有做课程的工具写，页面上的 AI 不用）：

- `{"t":"img","items":[{"src":"media/文件名.jpg","caption":"说明"}]}`：一排截图，点了看大图。
- `{"t":"fold","kind":"raw"|"quiz","title":"……","md":"……"}`：折起来的一段。raw 是老师原话，quiz 是自测题（标题是题目，点开是答案）。

文字里的时间（`0:41`、`0:41:12`，时:分 或 时:分:秒；`0:21–1:05` 算一个）在课程项目里会变成能点的链接，点了视频跳过去。

一页复述也是 `thread` 相同的一串问答，第一个带 `retell`。它在复述合集下面，不在原文那一页的侧栏里。

一条备注就是 `thread` 相同的一串问答；它挂在 `anchor.qa` 那个问答的回答上，那个问答在哪一页，备注就在哪一页的侧栏里。备注里还能再长备注，一层层下去。

旧版本留下的字段（`topic.json` 的 `root`、`base`；问答里的 `tier`、`focus`、`angles`、`ctx`、`pano`、`extra`；`data/meta/map.json`）页面不再用，留着不影响。问答里的 `extra` 还会接在原回答后面显示。
