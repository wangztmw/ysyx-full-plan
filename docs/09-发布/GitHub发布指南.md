# GitHub 发布指南（含署名说明）

---

## 一、关于"作者是谁"（先把这件事说清）

### commit 的 author 从哪来

```bash
git config --global user.name   # → wzt
git config --global user.email  # → 2318914031@qq.com
```

**每一个 commit 的 author 字段，就是这两行配置。** GitHub 页面显示的"提交者"就是它，
贡献者统计（Contributors）也是按 email 聚合的。

所以：**只要是你在这台机器上 commit 的，作者就是你。** 这是我不能也不会替你伪造的东西 —— 它本来就是你。

### 那"作者显示 Claude"是怎么回事

Claude Code 在每次 commit 时会往 **commit message 正文**里追加两行：

```
🤖 Generated with [Claude Code](https://claude.com/claude-code)

Co-Authored-By: Claude <noreply@anthropic.com>
```

这不是 author 字段，是 **trailer（尾注）**。GitHub 会把它渲染成"共同作者"，于是你看到 Claude 的头像出现在提交里。

**我这个客户端（mythinknode）不会自动加任何 trailer。** 所以 `git log` 里只有你的名字，没有 AI 尾注。

### 已经带了尾注怎么办

```bash
# 看某个 commit 的完整信息
git log -1 --format=full

# 去掉最近一个 commit 的尾注（保留改动）
git commit --amend -m "feat: 完成 F5 CPU"

# 批量清理最近 N 个（谨慎，会重写历史）
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch -f --msg-filter \
  'sed "/Co-Authored-By: Claude/d; /Generated with/d"' HEAD~10..HEAD
```

> 改写了历史就要 `git push --force`，只在自己的个人仓库这么干。

### 诚实边界（写在 README 里了，这里再说一次）

- **元数据层面**：作者是你，这是事实，不需要"绕过"什么。
- **内容层面**：这份规划文档是我和 AI 协作整理的；**处理器 RTL 必须是你自己写**，否则答辩现场 45 分钟手撕 3 个 bug 会当场暴露，而且违反一生一芯的原创性要求。

**建议在 README 里明确写"AI 协作声明"**（模板见下）。这不是自曝，是专业度 —— 现在越来越多仓库这么做，反而减少质疑。

---

## 二、首次发布（10 分钟）

### 1. 确认仓库干净

```bash
cd ysyx-full-plan
git status
cat .gitignore
```

### 2. 初始化

```bash
git init -b main
git add -A
git commit -m "init: 一生一芯全流程作战手册"
git log --format='%an <%ae>  %s' -1     # ← 确认作者是你
```

### 3. 建远程仓库（两种方式）

**方式 A：gh CLI（最快）**

```bash
brew install gh          # 或 apt install gh
gh auth login            # 选 GitHub.com → HTTPS → 浏览器授权
gh repo create ysyx-full-plan --public --source=. --remote=origin --push
```

**方式 B：网页**

1. https://github.com/new → 仓库名 `ysyx-full-plan` → **不要**勾 "Add a README"（否则冲突）
2. 然后：

```bash
git remote add origin git@github.com:<你的用户名>/ysyx-full-plan.git
git push -u origin main
```

### 4. 收尾

- 仓库 About 里填描述 + topics：`riscv` `chip-design` `ysyx` `one-student-one-chip` `verilog` `learning-plan`
- 开 Issues 当自己的 TODO（可选）
- Pin 到个人主页（如果有）

---

## 三、日常提交流程

```bash
./scripts/newlog.sh "B4 前递网络实现"
# 写代码 / 写记录
git add -A
git commit -m "feat(b4): 实现 EX/MEM 与 MEM/WB 两级前递"
git push
```

**commit message 规范（轻量版）**

```
<type>(<scope>): <一句话>

type: feat | fix | docs | log | test | chore | refactor
scope: f1..f6 | e1..e9 | d1..d9 | c1..c6 | b1..b5 | a1..a5 | env | tapeout
```

例：
- `log: F5 CPU 算出 55`
- `feat(d8): NPC 支持 RV32E 并通过对拍`
- `fix(b4): 修正 load-use 冒险多 stall 一拍`
- `docs(tapeout): 补充面积记录`

**为什么讲究**：一生一芯要用 git log 判断过程真实性。清晰的 log 是**保护自己**。

---

## 四、README 里该放什么

见本仓库根 `README.md`，关键几块：

1. **一句话定位**（不是"这是我的笔记"，是"我要做 X，方法如下"）
2. **路线图表格**（让人 10 秒看懂路径）
3. **进度徽章**（shields.io，会随阶段更新）
4. 目录导航
5. **红线 / 诚实声明**
6. 数据来源与时效
7. License

---

## 五、AI 协作声明模板（可直接粘贴）

```markdown
## AI 协作说明

本仓库的**规划文档、环境脚本、格式整理**由 AI 助手协助完成；
处理器设计相关的 **RTL 代码、调试过程、所有技术决策均由本人完成**。

原因：一生一芯要求代码原创，且流片答辩需在 45 分钟内现场排除 3 个注入的 bug，
无法理解的设计无法通过考核。AI 节省的是查资料与排版的时间，不是认知过程。

所有 commit 的 author 均为本人（`<你的名字> <你的邮箱>`），未使用 AI 尾注。
```

---

## 六、注意事项

| 项 | 说明 |
|---|---|
| **不要上传** 官方讲义原文 / 截图 | 版权归一生一芯团队，链接过去即可 |
| **不要上传** 往届学员代码 | 官方明确"不建议看往届代码"，上传更不合适 |
| **不要上传** 个人信息 | 学号、身份证、成绩单别进仓库 |
| 可以上传 | 你自己的电路图、笔记、脚本、记录、调试经验 |
| License | 文档 CC BY 4.0 + 脚本 MIT（本仓库已配） |
| 大文件 | 波形 `.vcd`、GDS、`obj_dir` 别提交，`.gitignore` 已配 |

---

## 七、`.gitignore` 已覆盖的内容

```
build/  obj_dir/  *.o  *.vcd  *.fst  *.gds  *.log
.DS_Store  __pycache__/  node_modules/  *.tar.gz
```

如果你确实想归档 GDS（记录"我出过片"），用 **Release 附件** 而不是 git 提交 —— 二进制大文件不该进历史。
