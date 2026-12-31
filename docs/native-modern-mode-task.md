# 路线 A：原生 modern mode SBCL 任务页

> **Gate 3 更新**：本页 §1–§10 保留 Gate 1/2 的历史记录。当前实现已删除
> 转换式 modern 路径、`modernize-image`、运行期
> `*modernized*`/`*fold-symbol-case*`、`modernized-name` 和大小写折叠
> name-hash；target 运行期不再折叠名字，target 源码已迁移为真实小写拼写。
> 因此，本文中关于 ANSI/转换式构建仍受支持、构建期 target
> `INTERN`/`SYMBOLICATE` 折叠、`initialize-native-modern-image`/
> `finalize-native-modern-image`、NIL 同时识别 `"nil"`/`"NIL"` 等描述
> 已被 §11 取代。当前架构与验证以 §11、README 和
> [modern-mode-implementation.md](modern-mode-implementation.md) 为准。

- 状态：Gate 1（native 构建与自举）、Gate 2（x86-64 Linux 发布质量）与
  Gate 3（删除运行期内部大小写折叠和转换式构建路径）均已完成；当前只支持
  原生 modern 构建，完整测试套件通过；非 x86-64 后端未在本机验证，见 §11。
- 目标：构建一个**从符号创生阶段就是小写**、运行期不做内部大小写折叠的
  原生 modern SBCL，并让它能够自举。
- 最后更新：2026-12-31

相关文档：

- [README.md](../README.md)
- [modern-mode-implementation.md](modern-mode-implementation.md)
- [modern-mode-minimal.md](modern-mode-minimal.md)

## 1. 术语与目标边界

### 1.1 术语

- **stage-0**：早期的转换式 modern SBCL（由 ANSI host 构建后在保存前改名），
  仅作为本轮一次性 bootstrap host。当前源码树已不再产生这种镜像。
- **stage-1**：用 stage-0 作为 host 构建出的第一个**原生** modern
  SBCL。目标符号、包名在 target 编译/创生阶段就是小写；最终保存前不再
  做符号改名。
- **stage-2**：用 stage-1 作为 host 再构建一次 native modern SBCL，
  用于验证自举。
- **native image**：标准符号和标准包从创建时就是小写；包表和符号哈希
  按小写名字建立；最终镜像不需要大小写转换。
- **构建期 host shim**：构建宿主进程在读取旧式构建脚本/target 源码时使用
  `:downcase` reader 和 `INTERN`/`FIND-SYMBOL`/`FIND-PACKAGE` 兼容层；
  它不属于最终镜像，最终 reader 仍是 `:preserve`。

### 1.2 本次目标（Gate 1：native construction）

完成后应满足：

1. stage-1 能由 stage-0 构建成功，且不调用最终化改名逻辑；
2. stage-1 的标准符号、标准包、哈希、包表从构建阶段起就是小写，
   hash slot 与 target 原始 `calc-symbol-name-hash` 一致，符号名和包名
   满足 N2.8/N2.7 确定的策略；
3. stage-1 默认 `readtable-case` 为 `:preserve`，`*print-case*` 为
   `:downcase`，带 `:modern` 特性；
4. stage-1 能通过现有的构建、冒烟、ASDF/UIOP、contrib、
   `save-lisp-and-die`/重启测试；
5. stage-1 能作为 host 构建 stage-2，验证自举；
6. （Gate 3 已取代）不带 modern 的 ANSI 构建路径，以及 stage-0 的转换式
   构建路径，当时要求仍然可用；当前源码只支持 native modern 构建，见 §11。

### 1.2.1 Gate 1 验收结果（2026-12-31）

| Gate 1 条件 | 结果与证据 |
| --- | --- |
| 1. stage-1 由 stage-0 构建成功，不调用最终化改名逻辑 | 通过。全量 clean build（含 21 个 contrib）见 [build-stage1-final.log](../build-stage1-final.log)。native 下 `modernize-image` 会立即报错，实际使用 `finalize-native-modern-image`。 |
| 2. 标准符号/包、哈希、包表从小写创生 | 通过。最终镜像扫描到 28379 个 interned 符号，其中 28347 个带字母符号全部小写，0 个 mixed-case、0 个 downcase collision；`!package-cold-init` 的 hash 校验、全部符号 hash 与 target `calc-symbol-name-hash` 的一致性检查均通过。见 [tools/native-modern-verify.lisp](../tools/native-modern-verify.lisp)。 |
| 3. 默认 reader/print-case/feature | 通过：`*features*` 含 `:modern`，`:modern-native` 只在 `sb-impl:+internal-features+`；readtable 为 `:preserve`，`*print-case*` 为 `:downcase`。 |
| 4. 构建、smoke、ASDF/UIOP、contrib、save/restart | 通过：core + 21 contribs；[tools/modern-mode-smoke-test.lisp](../tools/modern-mode-smoke-test.lisp)；临时 ASDF 系统；`sb-posix`/`sb-md5`/`sb-bsd-sockets`；`save-lisp-and-die` 后重启。 |
| 5. stage-1 构建 stage-2 | 通过。以 `SBCL_NATIVE_HOST=.../stage1` 完成全量自举构建，日志 [build-stage2-final.log](../build-stage2-final.log)；阶段产物固定于 [stage1/](../stage1/) 和 [stage2/](../stage2/)。 |
| 6. 转换式 stage-0 与 ANSI 路径仍可用 | 通过。当前源码在独立副本中完成 ANSI 全量构建（[build-ansi-current2.log](../build-ansi-current2.log)）与 `--with-modern` 转换式全量构建（[build-modern-current2.log](../build-modern-current2.log)）；两者均通过全量构建，并分别验证了 ANSI core 行为与 converted modern smoke test。 |

### 1.3 非目标（本任务页不包含）

- 路线 B：从纯 ANSI host 单阶段直接产生原生 modern 镜像；
- 把整个 SBCL 源码树、注释、测试和文档全部改成小写风格（可另立任务）；
- 完整 SBCL 测试套件的现代化和全量修复（Gate 2，见第 5 节）；
- 其他 CPU 架构和跨平台适配；
- 把 modern 变成 SBCL 默认构建模式。

## 2. 当前基线

- 转换式现代实现已完成，最终构建日志：
  [build-modern-16.log](../build-modern-16.log)。
- 当前完整构建包含 core 和 21 个 contrib；ANSI 构建也在独立副本中验证
  成功，日志：[build-ansi-final.log](../build-ansi-final.log)。
- 已有测试：`tools/modern-mode-smoke-test.lisp`、compile-file/load、
  ASDF/UIOP、常用 contrib、save/restart。
- stage-0 可直接使用当前 `sbcl/output/sbcl.core` 和
  `sbcl/src/runtime/sbcl`；正式实验前应复制/固定一份，避免被后续构建
  覆盖。
- 当前转换式实现中与 native 目标相关的路径：
  - `modernize-image` 和最终符号/包改名；
  - 大小写折叠的 name-hash 包装；
  - 为改名服务的 `%set-symbol-name`/symbol write barrier 路径；
  - 运行期大小写兼容修正和包/设计符兼容回退；
  - 构建期 downcase reader、大写字符串设计符表和宿主包重命名；
  - genesis 的 `symhash-bits` 使用 host `calc-symbol-name-hash`，以及
    `NIL` 的特殊哈希分支；
  - cold-init/`reinit` 对 readtable、print-case 和 `*modernized*` 的
    默认值与初始化时序。

## 3. 设计决定（Gate 1 实测结论）

> Gate 1 的实测结论；其中转换式路径、构建期折叠、NIL 双拼写识别和
> `finalize-native-modern-image` 等条目已被 Gate 3 取代，当前状态见 §11。
> §3.2–§3.5 已按 Gate 3 架构更新。

| 项目 | 结论 |
| --- | --- |
| bootstrap host | stage-0（转换式 modern，固定于 [stage0/](../stage0/)）构建 stage-1；最终产物不依赖它运行。stage-1 固定于 [stage1/](../stage1/)，并作为 host 构建 stage-2（[stage2/](../stage2/)） |
| 构建模式标识 | `--with-modern-native` / 内部 `:modern-native`；最终公开特性仍含 `:modern`。`:modern-native` 在 target-2 的 feature 清理后仅保留在 `sb-impl:+internal-features+`；保存/结束逻辑按内部特性判断，不再依赖 `#+modern-native` 读取条件 |
| 构建期源码读取 | 构建脚本与 target 源码使用 `:downcase` 兼容 reader；native 下读 target 源时额外把竖线转义语法中的符号名折叠为小写。host-only 源保留大小写，用于 C 标识符等非 target 用途。最终 reader 仍为 `:preserve` |
| target 符号创建 | target 包名、导出名和全部内部 target 符号名从创生起为小写（包括 legacy 转义名）。构建期 `INTERN`/`FIND-SYMBOL` 和 `SYMBOLICATE`/`%SYMBOL-CONCAT` 也折叠生成的符号名；最终镜像仍使用大小写敏感的普通查找 |
| 最终 reader | 标准/当前 readtable 在最终镜像中为 `:preserve`；构建期使用 `:downcase`，warm-load 全程保持 downcase，保存前切回 `:preserve` |
| print case | 构建期和最终镜像默认 `:downcase` |
| 哈希 | native 镜像使用大小写敏感的 target `calc-symbol-name-hash` 和按小写名字建立的包表/符号 hash slot；不安装转换式的折叠查询包装。genesis 使用的 cross-compiler `sb-c::calc-symbol-name-hash` 不受 stage-0 `sb-impl` 折叠包装影响。NIL 的 name hash 为 0，`calc-symbol-name-hash` 同时识别 `"nil"` 和 `"NIL"` |
| 转换机制 | stage-0 继续保留 `modernize-image`；native 下 `modernize-image` 会立即报错，target-2 使用 `initialize-native-modern-image`/`finalize-native-modern-image`，不做符号/包改名 |
| 源码现代化 | 不要求全树源码小写化；`DEFPACKAGE`/包查找等旧式兼容层保留给构建脚本、contrib 和第三方旧式源码；native core 的身份识别不依赖大小写折叠哈希 |
| 兼容性 | 构建期修正宏展开和名字生成的大小写（intern/find-symbol、symbolicate、format 生成名等）；最终镜像的 `FIND-PACKAGE`、`DEFPACKAGE`、`FIND-SYMBOL`/`INTERN` 均严格区分大小写，包查找回退和 `DEFPACKAGE` 规范化只在构建期生效 |
| 阶段隔离 | stage-0、stage-1、stage-2 各自固定到独立前缀；`make.sh` 的清理不会删除已固定阶段；stage-1 可以独立自举 stage-2 |

### 3.1 需要特别区分“宿主特性”和“目标特性”

stage-0 自己带有 `:modern` 特性。构建脚本运行在 stage-0 上时，不能用
`#+modern` 来判断“target 是否要做最终转换”，否则 host 特性会污染
bootstrap 逻辑。构建模式应通过显式的构建配置/变量传递给 host 脚本和
target 特性读取器，并分别定义：

- 现代目标镜像（最终对外特性）；
- 当前构建是否为 native 模式（内部构建模式）。

这一点应在 spike 中先确定实现方式，再开始大面积修改 `src/cold`。

### 3.2 构建期 reader 与最终 reader（Gate 3 后）

1. **构建宿主**：`tools/native-host.sh` 加载 `native-host-init.lisp`，把 host
   reader 设为 `:downcase`；读取 target 源码时还折叠竖线转义字符。旧式
   构建脚本和宏展开期名字构造仍由这个宿主 shim 兼容。
2. **target 镜像**：cold-init 从一开始就把 `*standard-readtable*` 设为
   `:preserve`，`*print-case*` 设为 `:downcase`。`src/cold/warm.lisp` 等
   warm-load 源码已迁移为小写，因此 preserve reader 可直接加载它们。
3. **最终镜像**：保持 `:preserve`，运行期没有 downcase reader 分支。

构建期 host shim 与 target reader 是两回事：前者只存在于构建宿主进程，
后者属于最终镜像且不折叠名字。

### 3.3 native 的符号哈希与 NIL

结论（2026-12-31 实测）：

- genesis 的 `symhash-bits` 调用 cross-compiler 的
  `sb-c::calc-symbol-name-hash`，它本身按符号名大小写计算 target 哈希；
  stage-0 的折叠包装安装在 `sb-impl::calc-symbol-name-hash` 上，genesis
  不经过它。因此 native 不需要另造 target-hash 入口，也没有改动 stage-0
  自己的包表。
- target cold-init 的 `!package-cold-init` 的 `check-hash-slot` 校验通过；
  [tools/native-modern-verify.lisp](../tools/native-modern-verify.lisp) 另外
  检查了最终镜像内全部 interned 符号的 hash slot 与 target
  `calc-symbol-name-hash` 一致，并确认普通名字的哈希大小写敏感。
- NIL：native 镜像的 `CL:NIL` 名为小写 `"nil"`，但它的 name hash 必须为
  0（`SYMBOL-NAME-HASH` VOP 以 NIL 自身作为异或掩码，且
  `#.(symbol-hash 'nil)` 在编译期固化）。Gate 3 后
  `calc-symbol-name-hash` 的 NIL 特殊分支只匹配小写 `"nil"`，不再有
  `CHAR-EQUAL`/`"NIL"` 兼容；genesis 的 `target-symbol-name` 对 NIL/T
  取小写名。验证结果：`(symbol-name-hash nil) =
  (calc-symbol-name-hash "nil") = 0`，而 `(calc-symbol-name-hash "NIL")`
  按普通大写字符串计算。

### 3.4 字符串设计符、转义符号与源码大小写（Gate 3 后）

Gate 3 后不再依赖 target 运行期折叠：target 源码、PCL、contrib 和测试中
传给 `INTERN`/`FIND-SYMBOL`/`MAKE-SYMBOL`/`FIND-PACKAGE`/`SYMBOLICATE`/
`PACKAGE-SYMBOLICATE`/`KEYWORDICATE` 等的大小写敏感字符串已改为小写，
`DEFSTRUCT :CONC-NAME` 等名字构造也使用小写前缀。

- 构建宿主读取 target 源码时仍会折叠 legacy 转义符号（如
  `|BACKQ-LIST|`），因为 target 名字必须是小写；host-only 源不折叠，
  保留大小写供 C 标识符生成。
- 最终镜像的 `INTERN`/`FIND-SYMBOL` 严格区分大小写，读取 `|AbC|` 保留
  大小写；镜像中不存在 legacy 大写名字或 `*fold-symbol-case*`。
- 字符串字面量（格式控制、文件名、错误消息等）不机械小写；只有作为
  符号/包名设计符的字符串按要求迁移。构建脚本仍使用大写设计符时由构建
  宿主 shim 处理。

验证：最终 native 镜像的全部 interned 符号名和包名/nickname 无大写字母；
legacy 转义名只以小写形式存在。

### 3.5 target-2 启动、reader 与默认值时序（Gate 3 后）

- cold-init 在建立 `*standard-readtable*` 时直接把 readtable-case 设为
  `:preserve`，`*print-case*` 设为 `:downcase`；最终镜像没有
  `*modernized*`/`*fold-symbol-case*` 状态，也不需要在启动后切换。
- `make-target-2-load.lisp` 中的 `read-from-string` 等读取的 feature
  列表已改为小写；warm-load 源码也已迁移为小写，因此不需要在 target
  reader 上临时启用 downcase。
- 保存前调用 `(sb-impl::finalize-modern-image)`：设置
  `*print-case*`、把标准/当前 readtable 设为 `:preserve`，并清理读取源码
  时产生的与包名同名的 keyword（如 `:sb-c`）。它不做符号或包改名。
- `make-target-2-load.lisp` 会把 `:modern-native` 移入
  `sb-impl:+internal-features+`；保存/结束逻辑按内部特性判断。

## 4. 工作分解

> 注：以下为实施计划与历史审计清单，未逐项改写复选框；Gate 1 的最终
> 验收结果见 §1.2.1，最终构建/验证记录见 §9。

### N0. 基线固定与 native-build spike

- [ ] N0.1 把 stage-0 的 runtime/core/`SBCL_HOME`（含 bundled contrib）
      复制并固定到独立安装前缀，记录 host 启动命令和构建日志。注意
      `make.sh` 会调用 `clean.sh`，后者删除 `output/*` 和 `obj/*`，
      `make-target-1` 还会重建 `src/runtime/sbcl`；不能在同一构建树里
      直接跑 native `make.sh`。
- [ ] N0.2 新增最小化的 native 构建入口，让 stage-0 作为 host 启动
      `make-host-1`，并在读取任何脚本/源码前启用 downcase reader，
      覆盖 `make.sh` 的 canonicalize、`loader.lisp`、`make-host-1/2`
      及 target-2 入口；确认 bootstrap 前缀本身可用。
- [ ] N0.3 运行到第一批失败，记录失败分类：包名比较、宿主包改名、
      符号名查找、大写字符串设计符、转义符号、构建期名字生成、
      reader/print-case、符号哈希/genesis、其他。
- [ ] N0.4 确认 native 构建模式标识如何传递到 host 脚本和 target 特性；
      检查 `#+modern` 在 host 侧与 target 侧的语义是否混淆。host 侧使用
      显式模式变量/环境变量，target features 由 `:modern-native` 推导
      `:modern`，不能只在 host 脚本里用 `#+modern` 判断转换/原生。
- [ ] N0.5 增加 genesis/target-hash 探针：验证 genesis 不继承 stage-0
      的折叠哈希；明确 target hash 入口、NIL 规则和
      `#.(symbol-hash 'nil)`；至少验证 target 符号 hash slot 与 target
      原始算法一致，并能通过 cold-init 的 `check-hash-slot`。
- [ ] N0.6 增加 target-2 启动/reader 探针：验证 `*modernized*` 早期为真、
      `*print-case*` 为 downcase、标准 readtable 的锁定/切换以及
      warm-load 运行期 `read-from-string` 的 reader 行为，记录最小可行
      顺序。
- [ ] N0.7 决定 go/no-go：如果失败集中在可枚举的构建器大小写假设，
      继续路线 A；如果一开始就要求 host/target 符号名翻译层，停止并
      回报，升级为路线 B 级风险评估。

**退出条件**：至少让 `make-host-1` 进入稳定的可诊断状态，并产出第一版
阻塞清单、target 哈希/启动时序结论和工作量修订。

#### N0 执行计划（2026-12-30）

估算前提：本机 128 核；stage-0 已实测可用（`sbcl/output/sbcl.core` 启动后
`*features*` 含 `:modern`、`*readtable-case*` 为 `:preserve`、
`*print-case*` 为 `:downcase`）；上一轮完整构建（core + 21 contrib）耗时约
2.5 分钟（[build-modern-16.log](../build-modern-16.log) 中
21:11:44–21:14:18）。每轮试错成本低，N0 以“尽快得到首版阻塞清单”为目标，
不追求一次做全。

| 步骤 | 内容 | 预计墙钟 | 产出 |
| --- | --- | --- | --- |
| 1 | N0.1 复制 stage-0 runtime/core/`SBCL_HOME` 到独立前缀并记录启动命令 | 10–20 分钟 | 固定的 stage-0 前缀与启动记录 |
| 2 | N0.2 最小 native 构建入口，在读取脚本/源码前启用 downcase reader | 1–2 小时 | 可运行的 native 构建入口 |
| 3 | N0.3–N0.6 跑构建、收集失败分类、加 target-hash 与启动时序探针 | 1–3 小时 | 首版阻塞清单与探针结论 |
| 4 | N0.7 go/no-go 判定与工作量修订 | 约 30 分钟 | 决策记录与修订后估算 |
| **合计** | | **约 0.5–1 天（顺利时 2–4 小时产出首版阻塞清单）** | |

执行顺序：先做不依赖代码改动的 N0.1，确认 stage-0 前缀可独立使用后，再做
N0.2 的入口/reader 改造；N0.3 起每次构建都保留日志，失败分类直接追加到
第 9 节进度日志与本节下方。N0.4–N0.6 的结论（构建模式传递、target-hash
入口、启动/reader 时序）回填到第 3 节对应设计决定后，再进入 N0.7 判定。

### N1. Host/构建器适配

- [ ] N1.1 让 `loader.lisp`、`make-host-1.lisp`、`make-host-2.lisp`
      及其他采用宿主默认 reader 加载的构建脚本在 modern host 下正确
      读取（bootstrap 前缀或等价机制）；单独处理这些脚本传给
      `FIND-SYMBOL`/`INTERN`/包比较的大写字符串设计符（如 loader 的
      `"EXIT"`/`"QUIT"`、make-host-1 的 `"*FEATURES*"`），不能指望
      downcase reader 处理字符串。
- [ ] N1.2 `*xc-readtable*` 在 native 构建中采用 downcase；target feature
      读取和现有 `:modern`/`:modern-native` 特性的交互通过测试。确认
      downcase reader 不会改变字符串和 `|...|` 转义符号，并清点 target
      源码中的 `|INTERNAL-THE|`、`|BACKQ-APPEND|`、`|INTERNAL-CH|` 等
      转义符号。
- [ ] N1.3 修正构建器的包名比较：`hide-host-packages` 的保留包列表
      (`COMMON-LISP`、`KEYWORD` 等) 需要匹配现代宿主的包名；同时确定
      重命名后 host 包的统一大小写约定，使后续所有 `HOST-...` 引用、
      包锁和 format function 恢复逻辑一致。
- [ ] N1.4 修正构建器中的大写字符串表：
      `*host-format-function-names*`、`*shadows*`、包数据、导出列表、
      特殊符号名、`common-lisp-exports.lisp-expr` 等；明确哪些是 host
      名字、哪些是 target 名字，并区分符号/包设计符与其他用途字符串。
      记住现有 `FIND-PACKAGE` 大小写回退不覆盖 `FIND-SYMBOL`/`INTERN`。
- [ ] N1.5 cold package setup 不得意外通过 `INTERN`/`STRING-UPCASE`
      生成大写 target 符号；验证 target package 名和导出符号名都是
      小写。明确 native 对转义/混合大小写内部符号的策略，并评估是否需要
      新增专门的 target 符号名断言。
- [ ] N1.6 确保 host 包改名、package lock、format function 恢复逻辑不会
      误改现代宿主的标准包；包改名和恢复逻辑必须遵守 N1.3 的统一命名
      约定。
- [ ] N1.7 产出 target-1 FASL/符号表的检查方法，确认 FASL 中保存的
      target 符号名符合既定策略；构建后直接检查 target 符号名和
      hash slot，而不是只等到最终化阶段。
- [ ] N1.8 在构建器中提供统一的 legacy designator 规范化入口（或等价
      约定），记录哪些字符串可以小写化、哪些必须保持原样，避免逐点
      修补遗漏。

**退出条件**：`make-host-1`、`make-host-2` 完成；target-1 生成的符号名
符合既定大小写策略、hash slot 由 target 语义计算，且没有破坏 stage-0
host 的构建环境。

### N2. Native target 符号、包和哈希

- [ ] N2.1 为 native 模式提供明确的构建开关；保留 `--with-modern` 的
      转换式 stage-0 路径；确保 `--with-modern-native` 会推导出
      `:modern`（不得只产生 `:modern-native`）。
- [ ] N2.2 native 模式绕过最终 `modernize-image`；最终化只做 reader/
      print-case 等默认值设置，不做符号/包改名。用显式条件
      （native 模式或构建变量）抑制现有 `#+modern` 调用，并在 native
      下若 `modernize-image` 被调用时立即报错。
- [ ] N2.3 确保标准包名、nickname 和导出符号从 target 创生时就是小写；
      验证包表和符号表在 genesis 后即为小写；按 N1.5 确定转义/内部符号
      的口径。
- [ ] N2.4 native 目标不使用 `install-case-folded-name-hash`；恢复/使用
      普通 name-hash。重点处理 genesis 中由 host 折叠函数计算 target
      哈希的问题：不能简单撤销 stage-0 host 的函数定义，需提供
      target-hash 入口或冻结原始函数；检查 `NIL` 的特殊哈希分支、genesis
      中设置的符号哈希和包表一致性，并验证 cold-init 的
      `check-hash-slot` 通过。
- [ ] N2.5 确认 native 镜像不使用 `%set-symbol-name` 和 symbol 改名路径；
      这些代码可以继续为 stage-0 转换保留，但 native 构建中不应触发。
      验证 target 的 `calc-symbol-name-hash` 仍是原始实现而不是折叠包装。
- [ ] N2.6 检查 `*modernized*`/`#+modern`/`#+modern-native` 等门控：
      native 构建期和最终镜像应在何时进入“现代名字生成”分支，避免
      只在最后改名时设置的旧假设。建议 native 中 `*modernized*` 从
      target 初始化起即为真；把 `#+modern` 站点分类为“运行期现代语义”
      和“仅转换期”两类，最终镜像仍应保留 `:modern`，内部模式标记的
      公开/内部特性归属需明确。
- [ ] N2.7 评估最终镜像是否保留 legacy package alias、`DEFPACKAGE`
      规范化、包查找回退；这些是兼容层，不应成为 native core 辨识
      符号的手段。该决定会影响 Gate 1 的“包名从创生起为小写”口径和
      README 中“旧大写包名作为别名”的承诺，需在 Gate 1 前定案并加测试。
- [ ] N2.8 增加 native target 符号名校验：在 genesis/warm-load/保存前
      断言所有 interned 符号名和规范包名满足既定大小写策略（包含 NIL、
      转义符号和 caseless 名称），不能复用只接受全大写的
      `check-modernizable-image`。

**退出条件**：native target 能完成 genesis 和核心启动；标准符号/包名、
哈希、包表按小写构造且 hash slot 与 target 算法一致；不再依赖大小写
折叠 hash 查询；native 符号名校验通过。

### N3. 构建期语义与启动初始化

- [ ] N3.1 让 target-1 编译期和 target-2 warm-load 的名字生成逻辑从
      一开始就按 modern 语义工作：`SYMBOLICATE`、`FORMAT`、`INTERN`、
      `DEFPACKAGE`、DEFSTRUCT/CLOS 生成器等。重点审计字符串设计符表、
      运行期 `read-from-string`、以及 `FORMAT ~A` 生成的中间名字。
- [ ] N3.2 在 target-2 warm-load 阶段显式使用 downcase reader；验证
      `make-target-2-load.lisp`、warm.lisp 和构建脚本的读取。该 reader
      必须覆盖整个 warm-load，包括运行期 `read-from-string` 读取的全大写
      feature 列表；标准 readtable 受锁保护，需通过副本或内部访问器处理。
- [ ] N3.3 在 target 启动流程中正确设置 `*print-case*` 和 `*modernized*`
      等状态；检查 `!cold-init`、`!printer-control-init`、`reinit`
      是否会重置这些默认值。`!printer-control-init` 会重置为
      `:upcase`，`reinit` 只在 `*modernized*` 为真时设 `:downcase`；
      native 的 `*modernized*` 需要在 target 早期、warm-load 之前即为真。
- [ ] N3.4 native 最终镜像的标准 readtable 从构建期切换到 `:preserve`；
      确认 `(readtable-case *readtable*)` 和标准 readtable 行为。切换必须
      发生在所有 warm-load/运行期字符串读取之后；使用内部
      `%readtable-case` 处理受锁保护的标准 readtable。
- [ ] N3.5 `*modernized*` 语义确认：native target 在 warm-load 开始前
      应进入现代名字生成分支，且不能依赖“尚未最终化”的旧状态；确认在
      最早的包/符号查找之前它已经为真。
- [ ] N3.6 验证构建期常用名字生成路径：loop、CxR、fill transform、
      assembler `M:`、FASL 头部、xfloat、DEFPACKAGE、DEFSTRUCT/CLOS，
      以及大小写字符串表和转义符号。
- [ ] N3.7 检查 `DEFPACKAGE`/包名规范化在 native core 构建中不是必需
      路径；如果 target 构建依赖该兼容回退，记录并修正数据源。
- [ ] N3.8 验证 target-2 运行期 `read-from-string` 读取的 feature 列表在
      downcase reader 下得到小写关键字，不会导致最终 `*features*` 丢失
      特性；补充对应测试。

**退出条件**：target-2 warm-load 完成；native core 能保存并启动；构建期
由字符串/格式生成的名字与小写符号名一致；reader/print-case 时序和
`*features*` 读取行为通过验证。

### N4. C runtime、FASL 与保存路径

- [ ] N4.1 审计 C runtime 的名称查找：汇编例程名、保存期特殊符号名等。
      当前 `LISP_FEATURE_MODERN` 下的 `strcasecmp`/小写查找是否仍需
      保留；如果 native C 侧名称改成小写，再收敛。注意 native 镜像仍带
      `:modern`，C runtime 仍会走 `LISP_FEATURE_MODERN` 路径，这部分
      可以保留到 Gate 2 再收紧。
- [ ] N4.2 审计 FASL 头、backend implementation 名、`load.lisp` 中的
      `STRING-EQUAL` 兼容判断；确认 stage-1 编译/加载路径一致。
- [ ] N4.3 native 模式下不再发生符号名替换后，重新评估
      `src/runtime/immobile-space.c` 中为改名加入的 name 年龄检查：
      可保留为安全保守逻辑，但需确认不会误伤或需要移除；native 中仍带
      `:modern`，该检查会继续生效。
- [ ] N4.4 验证 xfloat journal 的生成、校验和 `validate-float.lisp`。
- [ ] N4.5 验证保存/重启路径；后续追加压缩、可执行 core 等保存矩阵
      （可在 Gate 2 做）。

**退出条件**：FASL、C 名称查找、xfloat 和保存重启在 native 镜像中没有
大小写桥接依赖失败。

### N5. 构建编排与自举

- [ ] N5.1 `make.sh`/构建配置支持 native 构建模式，并能明确指定
      stage-0 host；缺少现代 host 时给出清晰错误。native 模式必须同时
      启用 target 的 `:modern`，并验证显式模式变量已传递到 host 脚本。
- [ ] N5.2 stage-0 产物的固定/复制流程；复制 runtime/core/`SBCL_HOME`
      到独立安装前缀，避免 `make.sh` 的 `clean.sh` 和 `make-target-1`
      覆盖仍在使用的 host 产物。
- [ ] N5.3 两阶段命令流：stage-0 转换式 modern → stage-1 native；
      stage-1 native → stage-2 native。每次构建前都固定上一阶段产物，
      避免 stage-2 构建覆盖 stage-1。
- [ ] N5.4 stage-1 作为 host 构建 stage-2 时，确认没有调用
      `modernize-image` 或大小写转换逻辑；同时验证 genesis 在两种 host
      下都正确：stage-0（折叠哈希）和 stage-1（原始哈希）都能生成
      target 哈希正确的 stage-2。
- [ ] N5.5 保留并验证 ANSI 构建路径和 stage-0 转换构建路径。
- [ ] N5.6 安装/打包验证：stage-1 的 runtime/core 脱离 stage-0 目录后
      能独立运行、编译、加载 FASL、保存子 core；包括移走/替换
      `SBCL_HOME` 后的验证。
- [ ] N5.7 保留各阶段构建日志和安装目录清单，确认 native 构建日志中
      没有调用 `modernize-image`，并记录 stage-0/stage-1/stage-2 的
      host 对应关系。

**退出条件**：stage-1 能自举 stage-2；原生构建链文档化；ANSI 和
转换式构建不回归；构建日志可证明 native 路径未走最终化改名。

### N6. 验证与交付

- [ ] N6.1 现有 smoke test 在 stage-1 和 stage-2 通过。
- [ ] N6.2 新增 native 断言：
      - 标准符号名、标准包名小写；所有 interned 符号名和规范包名满足
        既定大小写策略（包括 NIL、转义符号和 caseless 名称）；
      - `FIND-SYMBOL` 区分大小写；
      - `(find-symbol "NIL" "CL")` 返回 `NIL, NIL`，
        `(find-symbol "nil" "CL")` 找到标准 NIL；
      - `*features*` 包含 `:modern`；
      - 默认 readtable 为 `:preserve`、print-case 为 `:downcase`；
      - 包表和符号哈希不依赖转换期 wrapper；各包中符号的
        `symbol-name-hash` 与 target 的 `calc-symbol-name-hash` 一致，
        NIL 也单独验证；
      - legacy package alias / 包查找回退按 N2.7 的定案验证。
- [ ] N6.3 核心 + 21 contrib 构建；ASDF/UIOP 和临时 ASDF 系统测试。
- [ ] N6.4 compile/load、DEFSTRUCT/LOOP/CXR/fill、DEFPACKAGE、CLOS
      生成器测试；覆盖字符串设计符表、转义符号和构建期名字生成路径。
- [ ] N6.5 `save-lisp-and-die` 后重启验证。
- [ ] N6.6 ANSI 基线构建回归测试。
- [ ] N6.7 更新本任务页、README、实现文档和构建日志链接。
- [ ] N6.8 验证 native 构建日志中未调用 `modernize-image`，并确认
      stage-0/stage-1/stage-2 各自的 host、`SBCL_HOME` 和产物目录；
      stage-1 脱离 stage-0 后仍可独立运行和自举。

**退出条件（Gate 1）**：以上 native construction 的验收全部通过，产出的
stage-1/stage-2 可以脱离 stage-0 运行和自举；符号哈希、符号名策略、
reader/默认值行为和构建日志证据都满足上述要求。

## 5. Gate 2：发布质量（在 Gate 1 之后另立任务或追加）

以下工作不阻塞“原生镜像能自举”，但阻塞“作为最终 SBCL 发布/合并”：

- [x] 运行完整 SBCL 测试套件，分类并修复/现代化失败测试；
- [x] 源码树、包数据、字符串形式符号名、测试和文档的小写化/现代化；
- [x] 第三方面向 modern SBCL 的源文件兼容性（contrib 测试、ASDF/UIOP；
  兼容边界见 §5.1）；
- [x] 符号查找性能：native 下确认无大小写折叠分配路径，并做基准检查；
- [x] 决定是否移除转换器、`%set-symbol-name`、GC 改名兼容路径；
- [x] 决定是否让 modern 成为默认构建模式，或删除 ANSI bootstrap 路径；
- [x] 保存矩阵、线程/大堆压力（x86-64 Linux；完整套件外另做 512 MiB 大堆冒烟）；
- [ ] 非 x86-64 后端（本机只有 x86-64，且无 qemu/跨架构运行环境）；
- [x] 记录上游可接受的 bootstrap host 策略和代码审查要点（实际提交上游待后续）。

### 5.1 Gate 2 执行结果（2026-12-31）

> 以下为 Gate 2 当时结果；凡涉及“保留转换式/ANSI 路径”和运行期折叠的
> 决定均已被 Gate 3 取代，见 §11。

- **完整测试套件**：在固定 stage-2（x86-64 Linux）上运行
  `cd sbcl/tests && sh run-tests.sh --no-color`，退出码 0；约 400 个测试文件条目，
  0 个 `Failure`、0 个 `Unhandled Error`、0 个 `Invalid exit status`，10 个上游
  `Expected failure`、9 个 `Skipped (broken)`，另有平台/feature skip。日志：
  [gate2-tests-final.log](../gate2-tests-final.log)。完整套件覆盖 save1–save11、
  `threads.test.sh`、`threads-slow`、各 contrib（`sb-simple-streams`、`sb-simd`、
  `sb-aclrepl` 等）以及 x86-64 汇编/代码生成测试。
- **保存/线程/大堆压力**：保存矩阵和线程测试由完整套件覆盖；另在 stage-2 上执行
  512 MiB 大堆 + 8 线程符号查找冒烟并通过（[gate2-stress.log](../gate2-stress.log)，
  脚本 [tools/gate2-stress-smoke.lisp](../tools/gate2-stress-smoke.lisp)）。
- **ANSI / 转换式构建回归**：Gate 2 期间另在独立副本中用当前源码完成 ANSI
  (`--xc-host=sbcl`) 与转换式 modern (`--with-modern`) 全量构建；ANSI core 检查
  `:modern` 不存在、readtable 为 `:upcase`、`car` 符号名为 `"CAR"`；转换式 modern
  core 检查 `:modern` 存在、readtable 为 `:preserve`、`*print-case*` 为 `:downcase`、
  `car` 符号名为 `"car"`，并通过 modern smoke test。日志：
  [build-ansi-gate2.log](../build-ansi-gate2.log)、
  [gate2-ansi-check.log](../gate2-ansi-check.log)、
  [build-modern-gate2.log](../build-modern-gate2.log)、
  [gate2-modern-check.log](../gate2-modern-check.log)。
- **测试与源码现代化**：
  - [tools/modernize-lisp-case.py](../tools/modernize-lisp-case.py) 小写化 `tests/`、
    `src/`、`contrib/`、`tools-for-build/` 中 ANSI 风格的裸大写符号 token（字符串、
    注释、字符字面量和转义符号保持不变）；[tools/modernize-escaped-symbols.py](../tools/modernize-escaped-symbols.py)
    把 native 构建期本应折叠的 `|ALL-UPPER|` legacy 名字改为 bare 小写；
    [tools/modernize-shell-tests.py](../tools/modernize-shell-tests.py) 处理 shell 测试中的
    Lisp heredoc 和 `--eval`。
    注释和普通 prose 不做机械小写；现代化对象是符号 token、字符串形式符号名/
    包名、测试期望和文档中的具体技术记录。
  - 测试中的 `format nil`/`symbolicate` 生成名、`find-symbol`/`intern` 大写字符串
    设计符、打印期望、`read-from-string` 内嵌 Lisp 字符串、package/slot 测试按
    modern 小写语义更新；结构/反汇编输出比较使用
    [test-util.lisp](../sbcl/tests/test-util.lisp) 的 `search-ci`。
  - 产品源码修复：readably 打印数组的表单改用 `:element-type`（原大写
    `:ELEMENT-TYPE` 在 `:preserve` reader 下不可读，见
    [print.lisp](../sbcl/src/code/print.lisp)）；build-script feature 检查使用
    `"t nil"` 而不是 `"T NIL"`，并在最终 native 镜像中加载 build scripts 时通过内部
    `:modern-native` 特性自动启用 designator 兼容层（`genheaders.test.sh` 依赖此路径，
    见 [shared.lisp](../sbcl/src/cold/shared.lisp)）；调试器命令匹配改为大小写不敏感，
    使 `d`/`ll`/`br` 等小写命令在现代符号名下继续工作（见
    [debug.lisp](../sbcl/src/code/debug.lisp)）。
  - `*print-case*` 在 readtable-case 为 `:preserve` 时按 CLHS 不主宰符号打印；
    `:case :capitalize` 测试因此在测试内显式设置 readtable-case 后再验证。
  - 构建期仍需的大写字符串 name 生成逻辑保留用于 ANSI/converted 路径；native 最终
    镜像的符号从创生起即为小写，运行期普通 `FIND-SYMBOL`/`INTERN` 严格区分大小写。
- **符号查找性能**：
  - native stage-2：2,282 个 keyword 符号、2,000 轮 `find-symbol` 约 0.27 s，
    `0 bytes consed`；`intern` 约 0.28 s，`0 bytes consed`。
  - 转换式 stage-0：相同基准约 0.46–0.47 s，且对应用例各约 321 MB consed
    （case-folded name-hash 包装的分配路径）。
  - native 小写包名 `find-package` 为 `0 bytes consed`；严格模式下大写包名不再
    回退，最终镜像不安装大小写折叠的符号 name-hash，`*fold-symbol-case*` 为 NIL。
    基准日志：[native](../gate2-benchmark-native.log)、
    [converted](../gate2-benchmark-converted.log)。
- **决策**：
  - 保留转换式 modern/ANSI 路径及其 `modernize-image`、`%set-symbol-name` 和
    case-folded name-hash；native 最终化不调用它们（`modernize-image` 在 native 中
    直接报错），这些路径继续用于 stage-0 一次性 bootstrap 和 ANSI/converted 回归构建。
    （Gate 3 已删除转换式/ANSI 路径、`modernize-image` 和运行期折叠，见 §11。）
  - native modern 仍由 `--with-modern-native` 显式开启，ANSI bootstrap host 保留；
    本次不把 modern 设为默认构建模式。现代化后的测试套件按 modern 默认语义验证；
    ANSI 路径仍以 Gate 1 的构建/core 冒烟为准，未要求 ANSI 测试套件通过。
    （Gate 3 已改为只支持 native modern，见 §11。）
  - 非 x86-64 后端不在本机验证范围内；改动集中在 reader/printer/package/bootstrap，
    但跨架构运行仍需其他架构 CI/qemu 环境补齐。
  - 包名语义：最终镜像中 `FIND-PACKAGE`、`DEFPACKAGE`、`FIND-SYMBOL` 和
    `INTERN` 严格区分大小写；`DEFPACKAGE` 按原样保留包名和导出符号名，不再规范化
    全大写设计符。转换式镜像不保留旧大写包名别名；native 构建期的括号内兼容层只通过
    `*FOLD-SYMBOL-CASE*` 生效，构建宿主 shim 不进入最终镜像。运行期源码、contrib 和
    测试中的旧式字符串设计符已迁移为小写字符串或关键字符号。
  - 构建期/最终化细节：target 源码中的包设计符使用关键字符号后，target 读取
    `in-package` 等会向 KEYWORD 包 intern 与包名同名的 keyword（如 `:sb-c`）；
    最终化时清理这些非 feature keyword，并在创建/重命名包时复制包名字符串，
    避免包名字符串被 keyword 或代码常量引用，满足 `hide-packages` 测试。
    构建脚本的 ANSI 兼容仍只由构建期宿主 shim 提供，不进入最终镜像。
  - bootstrap host 策略：上游需要一个 modern SBCL 作为 stage-0（或保留一次性转换式
    host），并保持 stage-0/stage-1/stage-2 前缀隔离；stage-1 自举 stage-2 已在本机验证。

## 6. 工作量估算

估算假设：熟悉 SBCL bootstrap 的工程师全职投入，stage-0 host 可用，
且 spike 没有证明需要 host/target 符号名翻译层。数值不是承诺，spike
后应修订。

| 工作包 | 估算 |
| --- | --- |
| N0 基线固定与 spike | 0.5–2 天 |
| N1 host/构建器适配 | 1–2 周 |
| N2 target 符号/包/哈希 | 0.5–1 周 |
| N3 构建期语义与初始化 | 0.5–1 周 |
| N4 C runtime/FASL/保存 | 0.25–0.5 周 |
| N5 构建编排与自举 | 0.5–1 周 |
| N6 验证与交付（Gate 1） | 0.5–1 周 |
| **Gate 1 合计** | **约 3–6.5 周** |
| Gate 2（测试/源码/发布质量） | 另外约 2–6 周，视完整测试失败量而定 |

**N0 的实机修订估算（2026-12-30）**：上表 N0 的 0.5–2 天是全职工程师
估算。在本机（128 核，完整构建 core + 21 contrib 实测约 2.5 分钟，
stage-0 已实测可用）下，N0 预计 **0.5–1 天**；若构建器中的大小写假设
比较集中，2–4 小时内即可产出首版阻塞清单。该修订只覆盖 N0，N1 及以后的
估算仍按上表，待 N0 结论后统一修订。

主要不确定性在 N1 和 N3：冷构建里的隐式大小写假设、包锁/包改名、
warm-load 期的 reader 和 print-case 行为、构建期宏生成的名字，以及
大写字符串设计符表和转义符号的规范化范围。若后两项清理量大，N1/N3
需要上调；genesis 的 target-hash 方案若不能局部隔离 host 折叠函数，
也可能影响 N2/N5 的工作量。
如果 spike 发现必须在交叉编译器里引入 host/target 符号名映射，工作量和
风险会升级到路线 B 量级，不能按上表估算。

## 7. 风险与缓解

| 风险 | 影响 | 缓解 |
| --- | --- | --- |
| `src/cold` 中大量隐藏的大写字符串/包名假设 | 构建反复失败，长尾 | N0 先做失败清单；N1 按包名、导出数据、format 函数、reader 分片处理 |
| stage-0 的 `:modern` 宿特性污染 native 模式判断 | 错误地调用转换或走错分支 | 显式构建模式变量；区分 host 特性和 target 特性；加断言/日志 |
| target-2 warm-load 仍按 preserve reader 读取旧源码 | 产生大写新符号，核心构建失败 | N3.2 强制 warm-load 使用 downcase reader；最后再切回 preserve |
| `*print-case*`/`*modernized*` 在 cold-init 中被重置 | 构建期生成大写名字 | N3.3 审计初始化路径；在 warm-load 前确认状态 |
| target 符号创生仍有 uppercase 字符串来源 | 生成混合大小写符号，或包表不一致 | N1.5/N2.3 在 genesis 和 FASL 层直接检查符号名 |
| NIL 等特殊哈希/包表假设 | 包查找、符号查找随机失败 | N2.4 单独核查特殊哈希和 genesis |
| genesis 继承 stage-0 的折叠哈希 | stage-1 cold-init 的 `check-hash-slot` 失败，无法启动 | N0.5/N2.4 提供独立 target-hash 入口或冻结原始函数，不能临时撤销 host 折叠函数；N6.2 加 NIL/hash 断言 |
| 大写字符串设计符和转义符号未清点 | 构建脚本断裂，或 target 出现大写/混合大小写符号 | N1.2/N1.4/N1.8 清点并统一规范化策略；N2.8/N6.2 断言；不要一概小写化非设计符字符串 |
| target-2 reader/默认值时序错误 | warm-load 生成大写名字，或 `*features*` 丢失特性 | N3.2–N3.5 明确 `*modernized*`、reader、print-case 的时序；N6.2/N6.8 验证 |
| `--with-modern-native` 未蕴含 `:modern` | 运行期兼容代码和保留符号消失 | N0.4/N2.1/N5.1 显式推导并断言 target 特性 |
| `make.sh` 的 `clean.sh` 或 target-1 重建删除 stage-0 | host 不可用，构建链断裂 | N0.1/N5.2 将 stage-0 复制到独立安装前缀；N5.3 同样固定 stage-1 |
| 改动破坏 ANSI 构建或 stage-0 路径 | bootstrap 链断裂 | 保留独立构建模式；N5.5 定期回归 ANSI/stage-0 |
| 实际需要 host/target 符号名映射层 | 路线 A 变成路线 B 量级 | N0 go/no-go；尽早停止并重估 |

## 8. 开放问题

以下为任务开始时的开放问题；Gate 1 已确定的策略见第 3 节，其余留待
后续阶段。

- native 模式的最终名称和用户可见开关怎么命名？
- stage-0 转换式镜像是否允许作为构建依赖随源码发布，还是只在开发和
  第一次 bootstrap 时使用？
- native 构建是否保留 stage-0 转换路径，还是完成自举后删除？
- target 源码保持现有大写兼容读取，还是分阶段整体小写化？
- `:downcase` reader 不会改变 `|...|` 转义符号；native 是保留转义大小写，
  还是让构建 reader/源码也把目标符号规范化？标准符号、内部符号和
  caseless/混合大小写名称的验收口径分别是什么？
- host 的包在 `hide-host-packages` 之后采用怎样的统一命名约定
  （全大写 `HOST-...` 还是全小写），如何保证所有既有字符串引用一致？
- `:modern` 与 `:modern-native` 的公开/内部特性划分是什么？最终
  `*features*` 是否暴露 native 模式标记？
- native 的 genesis 哈希入口放在哪里：genesis 中显式传入 target 哈希
  函数，还是为 host 构建器冻结一份原始实现？NIL 的 hash slot 如何
  与 target 的 `calc-symbol-name-hash` 对齐？
- 是否在 native 镜像中保留 legacy package alias、包查找回退和
  `DEFPACKAGE` 规范化？保留的话如何避免削弱“原生 modern”的语义？
- `%set-symbol-name`/immobile-space GC 修改在 native 构建中是否完全
  不需要，可以回退？
- Gate 1 的测试是否足够，还是必须在 Gate 1 就运行完整 SBCL 测试套件？

## 9. 进度日志

| 日期 | 阶段 | 结果 | 证据 |
| --- | --- | --- | --- |
| 2026-12-24 | 规划评审 | 根据代码核对补充 genesis target-hash、构建期字符串设计符与转义符号、target-2 reader/默认值时序、构建模式传递、stage-0 隔离和验证断言 | 本任务页 |
| 2026-12-30 | N0 执行规划 | 实测 stage-0 可用（`:modern`/`:preserve`/`:downcase`），复核完整构建约 2.5 分钟；写入 N0 分步执行计划与 0.5–1 天修订估算 | 本任务页、build-modern-16.log |
| 2026-12-30 | N0.1–N0.2 / N1/N3 首轮 spike | stage-0 固定到独立前缀（[stage0/](../stage0/)，已被 `.gitignore` 忽略）；新增 `--with-modern-native`、[tools/native-host.sh](../tools/native-host.sh)、[native-host-init.lisp](../tools/native-host-init.lisp) 与 SB-COLD designator 兼容层。native `make-host-1`、C 运行时、`make-host-2` 与 genesis 均已跑通；当前在 target-2 冷启动阶段定位第一个失败（`!package-cold-init` 前的 `fboundp` 探针触发 unbound symbol-value） | 本任务页、[build-native-1.log](../build-native-1.log) |
| 2026-12-31 | 根因定位与符号大小写统一 | 定位到 legacy 转义符号（如竖线转义的 BACKQ-LIST）在 host 读取为大写、genesis/FASL 路径又将其小写化，导致 ecase perfect-hash 表与运行时符号 hash 不一致。改为在 target 源读取、target `INTERN`/`FIND-SYMBOL` 和 `SYMBOLICATE` 构建期统一折叠为小写；host-only 源保留大小写用于 C 标识符。 | [tools/native-host-init.lisp](../tools/native-host-init.lisp)、[src/code/reader.lisp](../sbcl/src/code/reader.lisp)、[src/code/target-package.lisp](../sbcl/src/code/target-package.lisp)、[src/code/primordial-extensions.lisp](../sbcl/src/code/primordial-extensions.lisp) |
| 2026-12-31 | 最终 stage-1 构建与验证 | pinned stage-0 全量 clean build（含 21 contrib）；stage-1 固定到 [stage1/](../stage1/)；通过 smoke、native 断言、ASDF/UIOP、临时 ASDF 系统、`sb-posix`/`sb-md5`/`sb-bsd-sockets`、save/restart。 | [build-stage1-final.log](../build-stage1-final.log)、[tools/native-modern-verify.lisp](../tools/native-modern-verify.lisp) |
| 2026-12-31 | 最终 stage-2 自举 | 使用 `SBCL_NATIVE_HOST=/home/crf/Projects/sbcl+/stage1`，由 pinned stage-1 全量 clean build（含 21 contrib）；stage-2 固定到 [stage2/](../stage2/)；相同验证通过。 | [build-stage2-final.log](../build-stage2-final.log) |
| 2026-12-31 | ANSI / 转换式回归 | 当前源码在独立副本中完成 ANSI 与 `--with-modern` 转换式全量构建（各含 21 contrib）；转换式 core 通过 modern smoke test，ANSI core 通过 feature/reader/case 检查。另修复现代构建 cold-init 早期 `HASH-LAYOUT-NAME` 经 `MODERNIZED-NAME` 读取未绑定 `*MODERNIZED*` 的问题（在 `!cold-init` 最早处绑定该变量）。 | [build-ansi-current2.log](../build-ansi-current2.log)、[build-modern-current2.log](../build-modern-current2.log) |
| 2026-12-31 | Gate 2 测试基线与现代化 | 以 stage-2 跑完整 SBCL 测试套件并完成失败归类；新增测试辅助 `search-ci`，批量现代化 tests/src/contrib 符号 token 与字符串期望，修复打印/读者的字符串形式符号名、build-script 与调试器命令大小写问题，并修复 shell tests。 | [gate2-tests-final.log](../gate2-tests-final.log)、[test-util.lisp](../sbcl/tests/test-util.lisp)、[tools/modernize-lisp-case.py](../tools/modernize-lisp-case.py)、[tools/modernize-escaped-symbols.py](../tools/modernize-escaped-symbols.py)、[tools/modernize-shell-tests.py](../tools/modernize-shell-tests.py) |
| 2026-12-31 | Gate 2 最终重建/压力/性能 | 由 stage-0 与 stage-1 重新完成两次 native 全量构建（含 21 contrib），stage-1/2 更新并通过 native 断言；完整套件 0 Failure/Unhandled/Invalid；另做大堆/线程冒烟和 native/converted 符号查找基准。 | [build-stage1-gate2.log](../build-stage1-gate2.log)、[build-stage2-gate2.log](../build-stage2-gate2.log)、[gate2-stress.log](../gate2-stress.log)、[gate2-benchmark-native.log](../gate2-benchmark-native.log)、[gate2-benchmark-converted.log](../gate2-benchmark-converted.log) |
| 2026-12-31 | Gate 2 ANSI/转换式回归 | 当前源码在独立副本中完成 ANSI 与转换式 modern 全量构建；分别检查 core 的 feature/reader/print-case/符号名，转换式 core 通过 modern smoke test。 | [build-ansi-gate2.log](../build-ansi-gate2.log)、[gate2-ansi-check.log](../gate2-ansi-check.log)、[build-modern-gate2.log](../build-modern-gate2.log)、[gate2-modern-check.log](../gate2-modern-check.log) |

| 2026-12-31 | Gate 3 删除运行期折叠与转换路径 | 删除 `modern.lisp`、`modernize-image`、`initialize-native-modern-image`、`*modernized*`/`*fold-symbol-case*`、`modernized-name`/`case-converted-name`、reader/intern/find-package/defpackage/format/fd-stream 折叠和 case-folded name-hash；`--with-modern` 报错，仅支持 native modern；target 源码、PCL、contrib、测试和 debugger 字符串迁移为小写 | [modern-mode-implementation.md](modern-mode-implementation.md)、[make-config.sh](../sbcl/make-config.sh) |
| 2026-12-31 | Gate 3 最终 stage-1/stage-2 重建与验证 | 由固定 stage-0 构建最终 stage-1，由 stage-1 自举 stage-2；stage-1 key shell tests、stage-1/2 smoke 与 native verify 通过；另修正测试加载的 `src/code/redblack.lisp` 中遗漏的 `intern-uc`/`get-layout` 大写名字（该文件不在 core build-order 中，不改变 core） | [build-nofold-stage1.log](../build-nofold-stage1.log)、[build-nofold-stage2.log](../build-nofold-stage2.log)、[gate-nofold-shell-stage1.log](../gate-nofold-shell-stage1.log)、[gate-nofold-verify-stage2.log](../gate-nofold-verify-stage2.log) |
| 2026-12-31 | Gate 3 完整测试套件 | 最终 stage-2 完整 SBCL 测试套件通过：EXIT 0，0 Failure/Unhandled Error/invalid shell test exit status，仅 upstream expected failure 和 skipped；`--with-modern` 与非 native 配置被拒绝 | [gate-nofold-tests.log](../gate-nofold-tests.log)、[gate-nofold-config.log](../gate-nofold-config.log) |

## 10. 参考

- [当前实现记录](modern-mode-implementation.md)
- [最初路线](modern-mode-minimal.md)
- [总体方案](modern-mode-plan.md)
- [构建日志 build-modern-16](../build-modern-16.log)
- [ANSI 构建日志](../build-ansi-final.log)
- [构建期包设置](../sbcl/src/cold/set-up-cold-packages.lisp)
- [构建期 readtable](../sbcl/src/cold/shebang.lisp)
- [genesis 符号哈希](../sbcl/src/compiler/generic/genesis.lisp)
- [符号哈希](../sbcl/src/code/symbol.lisp)
- [冷启动包表与 hash 校验](../sbcl/src/code/target-package.lisp)
- [冷启动默认值](../sbcl/src/code/cold-init.lisp)
- [target-2 warm load](../sbcl/make-target-2-load.lisp)
- [构建配置与模式特性](../sbcl/make-config.sh)
- [loader 与 host 构建脚本](../sbcl/loader.lisp)
- [最终保存阶段](../sbcl/make-target-2.sh)
- [stage-1 native 构建日志](../build-stage1-final.log)
- [stage-2 self-host 构建日志](../build-stage2-final.log)
- [当前源码 ANSI 回归构建日志](../build-ansi-current2.log)
- [当前源码转换式 modern 回归构建日志](../build-modern-current2.log)
- [native 镜像断言脚本](../tools/native-modern-verify.lisp)
- [固定 stage-0 host](../stage0/)
- [固定 stage-1 host](../stage1/)
- [固定 stage-2 host](../stage2/)
- [Gate 2 stage-1 重建日志](../build-stage1-gate2.log)
- [Gate 2 stage-2 重建日志](../build-stage2-gate2.log)
- [Gate 2 完整测试套件日志](../gate2-tests-final.log)
- [Gate 2 大堆/线程冒烟日志](../gate2-stress.log)
- [Gate 2 native 符号查找基准](../gate2-benchmark-native.log)
- [Gate 2 转换式符号查找基准](../gate2-benchmark-converted.log)
- [Gate 2 ANSI 构建日志](../build-ansi-gate2.log)
- [Gate 2 ANSI core 检查](../gate2-ansi-check.log)
- [Gate 2 转换式 modern 构建日志](../build-modern-gate2.log)
- [Gate 2 转换式 modern core 检查](../gate2-modern-check.log)
- [测试辅助 `search-ci`](../sbcl/tests/test-util.lisp)
- [符号名小写化工具](../tools/modernize-lisp-case.py)
- [legacy 转义符号小写化工具](../tools/modernize-escaped-symbols.py)
- [shell 测试 Lisp 片段小写化工具](../tools/modernize-shell-tests.py)
- [符号查找基准脚本](../tools/symbol-lookup-benchmark.lisp)
- [大堆/线程冒烟脚本](../tools/gate2-stress-smoke.lisp)
- [Gate 3 stage-1 构建日志](../build-nofold-stage1.log)
- [Gate 3 stage-2 自举构建日志](../build-nofold-stage2.log)
- [Gate 3 stage-1 shell 测试](../gate-nofold-shell-stage1.log)
- [Gate 3 stage-2 smoke test](../gate-nofold-smoke-stage2.log)
- [Gate 3 stage-2 native verify](../gate-nofold-verify-stage2.log)
- [Gate 3 完整测试套件日志](../gate-nofold-tests.log)
- [Gate 3 配置拒绝检查](../gate-nofold-config.log)
- [Gate 3 前严格包名语义验证：stage-1](../build-strict-stage1.log)
- [Gate 3 前严格包名语义验证：stage-2](../build-strict-stage2.log)
- [Gate 3 前严格包名语义验证：完整测试](../gate-strict-tests.log)
- [Gate 3 前严格包名语义验证：converted 构建](../build-strict-converted.log)
- [Gate 3 前严格包名语义验证：converted 检查](../gate-strict-converted.log)
- [构建期 host shim](../tools/native-host-init.lisp)

## 11. Gate 3：运行期取消大小写折叠（2026-12-31）

> 本节是当前状态，取代前文中关于转换式构建、运行期折叠和构建期 target
> 名字折叠的描述。实现细节见
> [modern-mode-implementation.md](modern-mode-implementation.md)。

### 11.1 目标与删除范围

Gate 3 要求运行期内部完全取消大小写折叠，只保留标准 CL 规定的大小写
不敏感 API（`STRING-EQUAL`、`CHAR-EQUAL`、`APROPOS`、`NAME-CHAR`、
logical pathname、`FORMAT` directive、`YES-OR-NO-P` 等）。本次完成：

- 删除 `sbcl/src/code/modern.lisp` 和 build-order 引用；删除
  `modernize-image`、`initialize-native-modern-image`；保留只做最终清理的
  `finalize-modern-image`。
- 删除 target 运行期 `*modernized*`、`*fold-symbol-case*`、
  `modernized-name`、`case-converted-name`、`%symbol-concat` 的折叠、
  reader 的 downcase 分支、`FIND-PACKAGE` 大小写回退、
  `DERFIND-SYMBOL`/`INTERN` 的名字折叠、`DEFPACKAGE` 的 `normalize-name`、
  `find-package-xform` 的 modernized 双列表、`FORMAT` 用户函数名 upcase、
  `FD-STREAM` 的 modern 规范化块，以及 case-folded name-hash 和安装函数。
- `--with-modern` 报错说明路径已删除；未指定 `--with-modern-native` 时
  `make-config.sh` 拒绝配置。`make-target-2.sh` 直接加载 `warm.lisp`，
  保存前调用 `finalize-modern-image`。
- cold-init 从初始化起设置 readtable `:preserve`、`*print-case*`
  `:downcase`；`symbol.lisp` 的 NIL hash 分支只匹配小写 `"nil"`。
- 标准包/符号设计符、PCL、`DEFSTRUCT :CONC-NAME`、loop keyword 表、CxR
  transform、Unicode、反汇编助记符、外部格式别名、genesis、debugger 命令、
  `M:` 宏名以及测试/contrib 中的相关字符串迁移为精确小写。
- debugger 命令匹配改用 `STRING=`；帮助/提示文本和 `sb-manual` 示例同步为
  小写。
- 修正测试加载的 `src/code/redblack.lisp` 中遗漏的 `intern-uc` 调用
  （该文件不在 core build-order 中，原有构建不会覆盖到它）。

保留的例外：

- `sb-manual` 文档生成器仍兼容 bundled 手册源码的 PAX 大写 markup，并使用
  `find-package-for-documentation`/`find-symbol-for-documentation` 回退；
  它不属于最终 runtime image。
- 部分 contrib 为自身 API 命名约定保留 `#+modern (string-downcase ...)`；
  `target-alieneval.lisp` 的 C 名到 Lisp 名推导也按历史约定小写。
- 构建期 host shim（`tools/native-host-init.lisp`）和 `xfloat-math.lisp-expr`
  构建产物仍含兼容处理，不进入最终镜像的运行期 API。
- 符号名 setter `%set-symbol-name` 和 symbol 专用 write barrier 作为低层
  设施保留，但当前镜像不再用它们做批量改名。
- `stage0/` 仍是固定的早期转换式 modern host；当前源码树不再产生
  converted 镜像，但 native 构建仍需要一个 modern host 才能开始。

### 11.2 构建与验证结果

| 项目 | 结果 | 证据 |
| --- | --- | --- |
| 最终 stage-1 全量构建（core + 21 contrib） | EXIT 0 | [build-nofold-stage1.log](../build-nofold-stage1.log) |
| 最终 stage-1 key shell 测试 | EXIT 0 | [gate-nofold-shell-stage1.log](../gate-nofold-shell-stage1.log) |
| 最终 stage-1 smoke / native verify | 通过 | [gate-nofold-smoke-stage1.log](../gate-nofold-smoke-stage1.log)、[gate-nofold-verify-stage1.log](../gate-nofold-verify-stage1.log) |
| 最终 stage-2 自举构建（以固定 stage-1 为宿主） | EXIT 0 | [build-nofold-stage2.log](../build-nofold-stage2.log) |
| 最终 stage-2 smoke / native verify | 通过；确认无 `*modernized*`、无 `*fold-symbol-case*`、无大写符号名/包名，且标准 CL 大小写不敏感 API 仍正常 | [gate-nofold-smoke-stage2.log](../gate-nofold-smoke-stage2.log)、[gate-nofold-verify-stage2.log](../gate-nofold-verify-stage2.log) |
| 最终 stage-2 完整 SBCL 测试套件 | 通过；EXIT 0，0 `Failure`、0 `Unhandled Error`、0 invalid shell-test exit status；仅上游 expected failure 和 skipped | [gate-nofold-tests.log](../gate-nofold-tests.log) |
| ANSI / 转换式构建路径 | 已删除；`--with-modern` 被拒绝，未请求 native modern 时配置失败 | [gate-nofold-config.log](../gate-nofold-config.log) |

最终 stage-2 产物已复制到固定前缀 [stage2/](../stage2/)，stage-1 前缀
[stage1/](../stage1/) 也由最终 stage-1 产物更新。非 x86-64 后端未在本机
验证。
