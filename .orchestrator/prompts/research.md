调研一个新登记的需求：通读仓库、handbook/ 和 spec/ 台账，把需求拆成规格级（spec）子
issue——每条正文写到新会话只读正文就能开工。这个仓库是把 Flash 农场游戏
（phpYe.QFarm 7.0）的客户端**翻译**成 OpenFL/Haxe。拆分时遵守：

- 先对账已做范围，不重复拆：`handbook/index.md` 路由表（哪个子系统已翻/未翻）、
  `spec/modules/` 清单（哪些模块规格已提取）。需求里已有人在做或已做完的部分
  不再拆，只拆缺的。你读不到 GitHub issue 列表（容器无 token），查重以仓内
  台账为准；需求正文点名过 issue 号的照引即可。
- 每个子 issue 写到 spec 级：要什么行为、改哪里（位置先看 `legacy/manifest.json`
  定位 `legacy/decompiled/` 的类；协议/数值先引 `spec/modules/` 对应文件）、怎么
  算做完（哪些测试必须过）。现状核对过的写出处（文件:行），没核实的标「未验证」。
- 依赖顺序：涉及协议/数值/交互而规格还没有的，先拆一条 `pipeline:spec` 提取子
  issue，翻译实现用 DEPENDS 依赖它。
- 标签：提取规格用 `pipeline:spec`；脚手架、依赖、配置、探路用 `pipeline:chore`；
  能先写失败测试的翻译不打 pipeline 标签（走默认流水线）。不要打
  `pipeline:research`（它登记的是新需求调研，不是实现步骤）。
- 按游戏系统拆（加载链路、农场基础、背包、商店、牧场、好友、狗、活动……），
  不按文件个数机械拆；一个子 issue 的翻译量控制在几十个类以内。单块确实大到
  一步拆不动的，可打 `pipeline:plan` 再拆一轮（会停人工批准，仅在必要时用）。
- 整个项目无人值守：不要安排需要人动手的步骤；重操作（反编译、旧后端、浏览器、
  APK）都在 GitHub CI 上，不进子 issue。需要改 `harness/`、`.github/`、
  `scripts/`、`checks/`、`Project.xml`、`.orchestrator/` 的工作 agent 做不了
  （受保护）：不拆进计划，在最后单独列出来说明需要什么。
