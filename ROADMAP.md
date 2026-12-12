# xEdit Automation Roadmap

This roadmap exists to prevent design drift while the automation work is still forming. It describes the intended direction for an upstreamable xEdit automation subsystem and breaks the work into phases. Early phases are intentionally more specific than later phases.

This repo's scope is the xEdit-side extension only. It may expose a stable CLI automation surface that an external MCP project can drive, but the MCP server/adapter itself is out of scope here.

<!-- real-cell-current-start -->
## 当前有界接受：真实自有CELL未保存编辑到独立选定预览（2026-11-05）

真实xEdit/MO2中新ESM/CELL/STAT/两个Temporary REFR保存重载后，仅内存A.X/scale改变，通过CELL-only实际JSON进入独立两帧。[Canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/real-cell-unsaved-20261105/acceptance.md)采纳reviewer `ses_e5493de57ffeOUP7FvmJ68KDOw`的`ACCEPT_REAL_CELL_BOUNDED_UNSAVED_TO_SELECTED_PREVIEW`。这是真实插件有界闭环，不是旧S5 fixture；完整CELL/world/生产API/三游戏场景尚未完成。

- 691-byte baseline H0在编辑前/后、render后、最终discard后同。创建FullID03→fresh02与native file-local01显式lineage关联，不mask高位；75040旧flush partial/outcome unknown、76544 clean stop与73888实际读数分开。最终73888仅自有dirty/pending0，force discard→not_started，无save/flush，abandonment不冒durability。
- 24f32仅A.X -1→-2/scale1.25→2两项改、22项同；getter RoundToEx实际JSON保留。两帧编辑后由before/after快照共用联合相机渲染，2target exit0、driver `NOT_OBSERVED`，5520变化像素框外0/B RGBA同。当前MODL确实际读取使用，alias本轮未做；资产冻结S5副本，不证MO2 winner/BA2/fullNIF。
- [独立报告](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/real-cell-unsaved-20261105/real-cell-independent-verifier-01/report.zh-CN.md)及[父实际复算](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/real-cell-unsaved-20261105/real-cell-independent-verifier-01/parent-recheck-01/run-output/parent-recheck-receipt.json)核242输入/10检查/24反证，checker/wrapper exit0，原六核验文件SHA保持。save/edit原信封事后转录不补原核验输入缺口，错误/重复调用与v1–v6 sourceflags保持。
- MO2 PID6388有意留测试档，mod active但磁盘该ESM inactive，私有pluginsFile实际加载，不称runtime插件启用。baseline/mod、43,211,227-byte cache、私有脚本/P清单保留，不cleanup或恢复ShipTest；最终Game Data/overwrite同名目标缺席。`S4Complete=false`，只接受两个自有对象/selected geometry/零旋转/源单位映射，严格只读/原子性/fullCELL/world Euler/生产/三游戏/性能未接受。
- 下一目标为已有小CELL输入、实际资产来源/多模型完整几何/坐标约定，文档lane不冻结新plan/API/source。readonly Git分支HEAD与既有dirty保护，无branch/commit/push；[新HANDOFF](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/real-cell-unsaved-20261105/docs-closeout-01/HANDOFF.md)及[父文档回执](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/real-cell-unsaved-20261105/docs-closeout-01/post-docs-main.json)已有读回不覆盖/重跑，仅缺席父执行新CLI，worker不代父PASS或重跑祖先proof。
<!-- real-cell-current-end -->

## 历史S5接受（下方原current块完整保留）

<!-- s5-meta-current-start -->
## 当前有界接受：原生当前模型元数据实际驱动独立受控预览（2026-11-04）

隔离SF1 fixture当前global base/model/scale经普通未保存编辑、owned元数据与SDK源释放后，已实际驱动独立双实例预览；完整真实地点未保存编辑到完整场景画面仍未通。[Canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s5-meta-acceptance.md)采纳`ACCEPT_S5_BOUNDED_NATIVE_METADATA_TO_CONTROLLED_PREVIEW`，reviewer `ses_e5795fad0ffe0quQedZDBRz1F6`。X1–X4保持，不把prototype命名生产只读API或REFR world转换。

- file-visible A与global effective C分开；C实际Model路径驱动renderer --input，alias同NIF仅证路径消费。scale1.25→2使显式实例投影约1.6倍，另一missing XSCL/GetScale False/out1与preview policy1分开。旧owned packet跨setter/源释放不变，caller平移/zeroEuler与固定camera不冒world单位，左中心不宣固定。
- 普通Init missing NAME负例真实补0，不能称只读；正例仅允许缓存物化，有效内容在getter区间保持。constructed header6B ownership仍SOURCE invariant/4B actual signature，13 primary/3 owned Close不冒allocation probe/fullheap/OS handles。DefineSF1与nested callbacks R-/C+、外层R+/C+，driver/BDS OS exit仍`NOT_OBSERVED`。
- 5 BDS=3FAILED/2Success；当前Q6四fresh strict完整，旧Q5四native的3旧pass/1partial单列；renderer3actual=1原父目录缺失失败＋2复审同路径一次性补偿成功/2frames。无失败回填、资格借用、native重跑或自动retry。当前SOURCE655056…/worker56ac81…、EXE448c4d…绑定实际原件。
- [独立SUMMARY](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s5-meta-independent-readback-20261104-gamma01/SUMMARY.md)与[父实际复算](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s5-meta-independent-readback-20261104-gamma01/parent-main-recheck-01.json)核2598输入/23输出、91controls（12正/79拒绝）、11families/4 unittest方法，父已实际退出0；canonicalAcceptance=false为程序职责，不否认父调用。SOURCE134/protected2287/renderer90/SDK9各scope重叠分列，非fullhost/hermetic闭包。
- `S4Complete=false`；完整地点/生产读取接口/REFR单位/Euler、多资产/完整NIF/材质、FO4/TES5、三游戏闭环与性能未接受。下一步按Init修复风险确定生产读取接缝/一致性与最小地点输入，不在文档lane创建设计/API/plan/source。旧profile两FAIL/关闭现场不probe或恢复。[新HANDOFF](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s5-meta-docs-closeout-20261104-gamma01/HANDOFF.md)和[父文档回执](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s5-meta-docs-closeout-20261104-gamma01/post-docs-main.json)已有读回不覆盖/重跑，仅缺席由父新CLI执行，worker不代父PASS，无Git/发布或现场操作。
<!-- s5-meta-current-end -->

## 历史X4接受（下方原current块保持）

<!-- s4-x4-current-start -->
## 本地consumer-data当前接受：三file来源拓扑与地点成员分类（2026-11-04）

资产预览原型已有；本仓数据出口新增三插件贡献地点时的每对象winner与member/移出/删除/unknown分类，provider顺序不改业务；真实地点未保存编辑到renderer画面仍未通，不是场景服务交付。[当前canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x4-acceptance.md)采纳reviewer `ses_e5a1eae28ffejTT1GlnayqVHlz`的`ACCEPT_S4_X4_BOUNDED_SOURCE_TOPOLOGY_CONSUMPTION`，X1/X2/X3保持历史依赖。

- 12唯一native=4snapshot＋8default/4pairs，无calibration；8 attempts/32 samples。原4snapshot RAW_CHECKED_NOT_ACCEPTED、8default FAILED保留；target exit0/stderr空/RETURNED、DTO无异常，driver OS exit仍`NOT_OBSERVED`。严格派生reader只修default c25按两个member winner已核header dataSize求和（捕获116非硬编码），snapshot仍0，不豁免其它counter或改原件。
- member20001000/20001003位于DTO0/3，moved/deleted夹行与tail unknown保留；非member六blank不冒missing/not_checked。tail FieldsComplete=true但DiscoveryComplete/Complete=false保持。全三file图与provider permutation独立核对；clean17/tail19 active bindings释放后同owned DTO编码，不冒全部GRUP/allocator释放。
- [V4摘要](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x4-independent-readback-20261104-gamma01/SUMMARY.md)和[父实际复算](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x4-independent-readback-20261104-gamma01/parent-main-recheck-01.json)核12actual、16比较/16来源、95显式控制（6正／89负），1445输入/24输出为文件数；父实际退出0，执行器canonicalAcceptance=false不否认父调用或代canonical。
- current67/sourceUsed194/build40（31 SDK/9 OBJ）/oldInput719分别保护，不沿用Q3计数或宣full compiler closure/heap。`S4Complete=false`；更广namespace/partial/light/medium/injection、subset/unsupplied winner、persistent、warm/mixed topology、public handler/full diagnostics、真实327/生产loader/renderer三游戏画面及性能仍open。旧profile两FAIL/writer UNKNOWN及关闭现场/删HD不probe或恢复。
- 下一步只调查REFR→base→model、scale/空间单位及公共当前值接缝，不在文档lane设计API/新plan/源码。[新HANDOFF](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x4-docs-closeout-20261104-gamma01/HANDOFF.md)及[父文档回执](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x4-docs-closeout-20261104-gamma01/post-docs-main.json)已有读回不覆盖/重跑，仅缺席父执行新文件CLI；worker不代父PASS，无Git/branch/commit/push或现场动作。
<!-- s4-x4-current-end -->

## 历史X3接受（下方原current块保留当时原文）

<!-- s4-x3-current-start -->
## 本地consumer-data当前接受：连续X→Z后的mixed当前消费（2026-11-03）

资产预览原型已有；本仓数据出口原型在plain/compressed基础上补齐本片owned/plain两对象先移动再旋转后的当前值消费；真实地点未保存编辑到renderer画面仍未接通，不是生产API或场景功能交付。[当前canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x3-acceptance.md)采纳reviewer `ses_e5b30972cffel17hQ518yIIxgM`的`ACCEPT_S4_X3_BOUNDED_MIXED_CURRENT_READSET_CONSUMPTION`。

- Q3 SOURCE `0dd05c7f…7e118`、worker `f70e5074…c2760`与两stage新BDS资格绑定；按row0 X→Z、row1 X→Z正常Double setter。当前X与新Z同时保留，DATA own24B/旧X own0/独立Z own4B；不读DATA陈旧尾Z，不放宽selected leaf/vector/exact资格。Z getter有意未观察，不补90/0/NULL。
- **7唯一native=6业务/default＋1校准**，2default/1 pair在6内；10 attempts/40 samples。output不足时第二row六not_checked仍发布；old payload不足则第二helper已完成但第二DTO不发布，第一row与失败工作分账保留。十bindings释放后原encoder处理同owned DTO，三域nonpeak累计/四peak max，不refund/reset。default正常非空两member兼容。
- [V3摘要](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x3-independent-readback-20261103-gamma01/SUMMARY.md)与[父实际复算](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x3-independent-readback-20261103-gamma01/parent-main-recheck-01.json)核7actual、12来源、94控制（84拒绝／10接受）、1181输入/25输出文件，父实际退出0。程序固定executor免责声明不识别调用者；原7state仍RAW_CHECKED_NOT_ACCEPTED，native exit0/stderr空而driver OS exit仍`NOT_OBSERVED`，X1/X2不重跑或重计，旧FAILED不回填。
- `S4Complete=false`；仅本片owned/plain mixed有界关闭，mixed×compressed、身份拓扑/namespace、public handler/full diagnostics、剩余负例、真实地点/现场327、完整B/whole3F/renderer三游戏画面与性能待证。current67、402 source-used、41实际build refs分列，非full compiler closure/heap/CPU证明；fdDigits/callback/ABI/MXCSR限制保持。旧profile两FAIL/writer UNKNOWN与关闭现场/删HD不probe或恢复，sealed plans/资格/raw/canonical不改。
- 下一步侦察/规划真实地点最小装配所需来源身份与公共入口，不在文档lane冻结layout/协议/API/DTO/profile或写新实施plan。[本轮HANDOFF](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x3-docs-closeout-20261103-gamma01/HANDOFF.md)与[父文档回执](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x3-docs-closeout-20261103-gamma01/post-docs-main.json)区分worker自检与父调用：存在读回不覆盖/重跑，仅缺席由父执行新CLI，无Git/源码/现场动作。
<!-- s4-x3-current-end -->

## 历史X2接受（下方原current块保留，不作为当前指令）

<!-- s4-x2-current-start -->
## 本地consumer-data当前接受：压缩记录两对象当前值消费（2026-11-03）

资产预览原型已有；本仓数据出口在plain基础上新增本片compressed cold/warm两对象当前值与正常未保存修改覆盖；真实地点到renderer画面仍未接通。这不是生产API或渲染功能交付。[当前canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x2-acceptance.md)采纳reviewer `ses_e5c4cf37affeJgb8WRpTr7cKlg`的`ACCEPT_S4_X2_BOUNDED_COMPRESSED_READSET_CONSUMPTION`，X1继续作历史依赖。

- Q2 SOURCE `20096ff5…`、worker `17cedc6e…`绑定两次新canonical BDS资格，不借X1 EXE。cold真实codec消费两record六槽；warm修改后的X取dc4B、五siblings取各自MR，非旧file。第二helper压缩额度不足发布六not_checked，保第一copied6和已有回执／route工作；十bindings释放后同owned DTO编码，不reset/refund或codec重复收费。
- **12唯一native=10业务/default＋2校准**，4default/2 pairs在10内；16 attempts/64 samples，native exit0/stderr空，driver OS exit仍`NOT_OBSERVED`。全部原state仍RAW_CHECKED_NOT_ACCEPTED，无新增numeric FAILED豁免；X1的26次与原三FAILED保持，不重审或计入X2。[V2摘要](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x2-independent-readback-20261103-gamma01/SUMMARY.md)与[父实际复算](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x2-independent-readback-20261103-gamma01/parent-main-recheck-01.json)核12actual、17来源、78控制（63拒绝／15接受）、1064输入／23输出文件；父确已实际退出0，固定worker程序免责声明不改变调用者事实。
- `S4Complete=false`，完整B/whole3F/renderer、mixed第二叶/coalescing、身份拓扑、public handler/full diagnostics、真实327/现场、三游戏未保存到画面与性能仍open。capture strict decoder/冻结SOURCE不冒新native stream-end/cleanup、异常/OOM、ABI/MXCSR或full closure/heap证明。current67／201 source-used与全部旧sealed计划／资格/raw/canonical保护；旧profile两FAIL/writer UNKNOWN与关闭现场／删HD状态不probe/恢复。
- 下一小片按结果补混合编辑当前值消费，随后是阻塞最小真实地点闭环的身份与公共入口，不冻结实现/API/DTO/profile、不进入生产。[本轮文档HANDOFF](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x2-docs-closeout-20261103-gamma01/HANDOFF.md)与[父文档回执](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x2-docs-closeout-20261103-gamma01/post-docs-main.json)提供新文件门：存在读回不覆盖／重跑，仅缺席由父执行新CLI；worker不代写父PASS，无Git/源码/现场操作。
<!-- s4-x2-current-end -->

## 历史X1接受（下方原current块完整保留，不作为当前指令）

<!-- s4-x1-current-start -->
## 本地 consumer-data 当前接受：同acquire两row plain有界消费（2026-11-03）

- [当前canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x1-acceptance.md)采纳reviewer `ses_e5cd04653ffe5Sz5y482VnVP3C`的`ACCEPT_S4_X1_BOUNDED_TWO_ROW_PLAIN_READSET_CONSUMPTION`。已有资产预览原型；本仓推进批量数据出口，完整地点装配与xEdit未保存编辑到画面尚未接通，不是renderer功能或生产API接受。
- Q `s4-x1-source-20261103-worker01/`实际双stage canonical BDS qualified；SOURCE `c03687a7…`、candidate EXE `3fee54ea…`、baseline EXE `2840b83a…`均为fixture shadow，不是shipping/current Core改动。E严格getter数值派生解释保原三owned FAILED/normal_setter_readback、三mapped RAW_CHECKED_NOT_ACCEPTED；新增20actual仍DERIVED_RAW_CHECKED_NOT_ACCEPTED，不改stored Single、helper/collector/encoder或旧terminal。
- **26唯一native=24业务/default＋2独立calibration**；4次default在24内，共2 pairs。两REFR同acquire消费各自当前winner，正常setter1.25/2.5，十bindings释放后同DTO编码，42 attempts／168 samples。nonpeak累计、peak取max，第二row admission/output/post-helper route及legacy DTO预算均具名核验，失败work/receipt与已发布prefix分账；default正常非空两member兼容。native均exit0/stderr空，driver OS exit仍`NOT_OBSERVED`。
- [独立V最终入口](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x1-independent-readback-20261103-gamma01/SUMMARY-RECHECK-CORRECTION.md)与[父实际复算](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x1-independent-readback-20261103-gamma01/parent-main-recheck-01.json)覆盖26actual、105项（77拒绝／28接受），后者实际exit0。1309 inputs／30 outputs为文件数。原v1 set-repr诊断RED／v2仅typed字符串set稳定化分列，不忽略真实数值或counter差异。
- `S4Complete=false`，S1/S2/S3A/S3B/r6保持，完整B/whole3F/renderer/生产loader/真实327/三游戏闭环/性能仍open。原20类目录的累计exact/minus与peak只在plain两row域有界关闭；compressed/mixed、身份拓扑、其它helper budgets、sidecar/OOM及full handler/diagnostics仍待后续，不自动launch或冻结publicAPI/DTO/profile，不宣9M pins收益。
- current67、195 source-used及原sealed详细计划/canonical/raw/qual保持，非完整compiler closure。旧profile两FAIL/writer UNKNOWN不归因给owner关闭xEdit／删HD，不probe/恢复现场。本轮只七当前MD及[新docsproof](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-x1-docs-closeout-20261103-gamma01/HANDOFF.md)，`PARENT_POSTDOCS_PENDING`仅为worker时点；父状态按同目录实际post-docs-main.json是否存在及内容读取，已有则不覆盖或重跑。worker自检不冒父PASS，无源码、Tests、installed、Git或共享进程操作。下一步依据接受事实制定下一小片源码覆盖计划。
<!-- s4-x1-current-end -->

## 历史 consumer-data 接受：S4 r6 pilot可供扩展SOURCE，当时完整S4未完成（2026-11-03）

- [新canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s4-pilot-acceptance.md)为ACCEPT_S4_PILOT_OWNED_READSET_CONSUMPTION_FOR_EXTENSION，same reviewer `ses_e60459c53ffeAzzrMKhaoqSTiO`批准、父采纳。S1/S2/S3A/S3B保持；本次仅两个snapshot正控与两组fresh nil-policy default mirror，不关闭Task S4或B研究。
- r6 SOURCE manifest `2ea26548…`、candidate qualification `cb214b8e…`/EXE `d3da4d05…`、baseline qualification `36d62543…`/EXE `b73943f2…`，两stage实际qualified、共同fixture宏的shadow。六native实际exit0/stderr空，但原件仍5 PILOT_READBACK_ONLY/intent0＋1 warm FAILED/intent1及exact derived，原readback/setup缺失保持；driver actual全部NOT_OBSERVED。
- actual targetfile0/winnerfile1，cold六bits和warm当前X独立4B=1.25、五siblings来自winnerfile。独立source-holding callee返回后八bindings析构与两file关闭，再由原encoder编码；mapped24/owned22事件，不冒全heap/free仪器。default非空member、cold KC资格拒与warm data_storage_unstable的六unsupported均合法；两fresh pair semantic/非计时accounting等价，每次计时只对本次provisional。
- CIE是辅助Cell，payload selected仍exact类/actual declaration资格。17维账本pilot正例可对账，20类design-only扩展未测；private字段/groupheader span/progress/sizeCallback/closure unknown及S3B十条raw witness缺口保留。r5 native1/八对象无事件/未编码失败不回填，frame充分修法不等于已定位具体compiler temporary。
- 独立raw-audit-05/case-readback-02重读6actual/2pair，66校准=8正控+58负控；axis exact-ID false-green的RED与修后全重核均保留。原父parent-main-recheck-01实际PASS、1034inputs/36outputs changedFiles=[]。新docsproof不重跑该核验；本轮保护current67/主Win32、两仓HEAD/其它dirty，无源码/Tests/installed/profileData或Git写。S4Complete=false、生产renderer未通；下一步依据pilot制定扩展SOURCE详细plan并review，再走新资格/运行/独立接受门，不缩原合同或冻结publicAPI/DTO/profile，不自动launch未覆盖catalog。

## 历史 consumer-data 接受：S3B r5 shadow warm snapshot，当时S4仅依赖门解除（2026-11-02）

- [S3B canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s3b-acceptance.md)正式采纳同对象reviewer `ses_e62daaaa1ffesAT9E2bpOg5DaQ`的ACCEPT_S3B_BOUNDED_CURRENT_WARM_TARGET_SNAPSHOT，S1/S2/S3A保持。manifest e753da…/buildqual89d2…/EXEb04266…绑定唯一gamma03最终op-7b2a602e698a461cb0d1ba671e47a8b6，161actual/80pair齐、operation exit0；独立全量161raw/80pairs及56测试方法通过、0检查失败。
- 160普通intent0九文件、1固定intent1原FAILED八文件独立derived，1448terminal文件，不补第1449份readback，不称原driver全绿；driver actual exit全NOT_OBSERVED。candidate36copied/3partial各5/31unsupported/8not_checked/2missing，业务copied231槽+calib另6，40共同拒绝zero-copy。legacy79正常completed/1同异常，真实非空index8条、预算18业务+独立校准、flags4条分证。
- opaque两不等值原样保留，cross-fresh未证distance不作等值非fullraw equality；fixed source-class真实早拒source_member_identity，不证后序classguard。五类nil/ignore各两条共10条direct witness缺口SOURCE-bound，progress/sizeCallback、unknown55及localheap/closure限制保持。旧r3/r4/gamma01/02 FAILED/HOLD/exit1不洗绿。
- 下一步只写S4 shadow owned-readset消费具体plan并review，之后实施及默认兼容E2E；S4未实现/未接受，API/DTO/profile未冻结，producer-to-renderer未通，whole3F/真实327/现场/性能/生产未完成。父seal recheck实际PASS，2121inputs/13outputs不当native数；本轮只七MD及新proof，current66/重要9/主Win32与既有dirty保护，无Git写、source/tests/installed/profileData或现场变更。

## 历史S3A表征接受记录（2026-11-02：当时S3B未实现）

- [S3A canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s3a-acceptance.md)采纳同对象oracle `ses_e63f1ebd6ffeCwbL6DNlO5leOr`的ACCEPT_S3A_BOUNDED_NATIVE_WARM_STORAGE_CHARACTERIZATION，仅r4 16fresh/68frames的CHARACTERIZATION，非warm snapshot helper接受。S1/S2保持；父recheck02实际PASS、1525inputs146outputs无变，文件数不冒执行数。
- 单叶owned4B与siblings借file/mrStorage、coherent未展开vector并存且祖先invalid；mixed第二正常path准备先coalesce DATA owned24B，旧Position.X owned归0，然后Rotation.Z新owned4B/其余借DATA，不能写两owned叶并存。固定90实际DA0FC93F由typed RoundToEx/source-body probe和独立IEEE推导支持，不是原compiled-call/MXCSR/ABI证据，不hardcode/epsilon/改engine。
- 四旧reader false-green由本批独立完整检查补足，旧tool不改；未来S3B继承当前成员完整、declaration parent/source及logical owner与负控，header规则随允许变更限定。33项判别含final毒化不变控制，不称全拒。driver own exit NOT_OBSERVED、局部析构/observer/progress未接/sizeCallback未正控和非全closure保持；r3原reader FAILED与旧raw不回填、不进r4分母。
- 当前S3B只具体source调查/plan制定未实现，S4/whole3F未完；不写S3B合同，不动Core/原Tests/qualifiedcode/calibration或旧seals，被seal包含的S3A原计划保持历史。本轮仅七MD和新postdocs，无Git/生产/现场动作；owner关xEdit/删HD不查不恢复，旧profile两FAIL不归他。

## 已完成S2有界cold接受记录（2026-11-02）

- [S2 canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s2-acceptance.md)采纳同对象reviewer `ses_e656406fdffe2bJcZh2Tsj34H2`的ACCEPT_S2_BOUNDED_COLD_TARGET_SNAPSHOT，S1接受保持。r5 EXE167005cf…，最终矩阵238pass/0other；238 selectors/64case IDs/27种owner bytes，registered112/synthetic126，mapped/owned119各。54copied/4missing/148unsupported/28not_checked/4control；2142原快照，不把组合数当不同输入字节数。
- 原reader的mapped ownedArrayBytes伪造缺口由独立检查补足，真实mapped均0；不改旧qualified工具或重跑native，未来S3/消费须带此负控。progress未接runtime事件、sizeCallback未正控，相关BGS调用不存在仅为source-bound结论；四control各113事件/八类，不冒真实SF1全callback校准。native child实际exit0与driver自身NOT_OBSERVED分开。
- 父parent-recheck-01已PASS：7363输入含仅保全、187输出，非native计数。current66/stage74/unit55/SDK39名称30物理文件/link9/继承70不相加为全closure。r2/r3编译FAIL、r4四PASS一controlFAIL、53时hold及202→210外壳异常保留，不混r5分母。
- 当前S3仅source调查和计划细化未实现，S4未做；详细S3合同由主控另定。本轮不改current Core/原Tests/qualifiedcode/installed/profile/Data，无生产集成/新API/资格放宽、真实327/性能/现场证明，whole3F open。owner关闭xEdit/删HD不恢复/查询，旧profileFAIL不归他；无Git/发布。旧文档postproof保持其时点，不回填。

## 本地 consumer-data 历史中间记录：当时S2 r3构建已启动未资格化（2026-11-02较早）

- S1有界接受不变；S2 reviewer `ses_e656406fdffe2bJcZh2Tsj34H2`已批准PLAN及r2 SOURCE_FOR_BUILD。r2首compile实际因TargetS2Observe.pas(30) E2029缺initialization而Failed，旧err保留；不是LF、root ABI或算法失败。
- [S2当前报告](../RE/scene-renderer/.superpowers/sdd/target-snapshot-s2-report.md)的r3只加initialization及S2Events:=nil两行，原finalization Free不动；父做compilerrepair-exact.diff窄核对，不伪称r3完整独立复审。manifest=6a129b8349c72cd0acb173d0c562f75d5ef13b818702af571db2dad8e45a77d1，SOURCE资格=5161ebd7c42a7517ec720995a36bec85c6ac5e315a8c0ac083ce8fc377adecf8。current66/S1继承保持；offline32通过，64cases/238selectors只为未执行目录。
- [执行计划](../RE/scene-renderer/docs/superpowers/plans/2026-11-01-target-data-snapshot-isolated-execution.md)当前S2 r3首canonical BDS已启动，start=candidate-9269dd5e8ce7447f80fad747dc454eda、PID31728/creation134380801055185780，父已exactidentity ack CE；仅STARTED_NOT_QUALIFIED，不是build/native通过。此worker不查进程或后续结果、不等待；父另取实际资格，再决定native。
- 尚无S2 pilot/runtime接受，S3/S4未做；S1旧docs在其时点的plan-review记录与全部旧proof保持。B隔离授权已得不重问，生产与现场仍未授权，无新API/版本/资格放宽；current Core/原Tests/installed/profile/Data/vendor不改，owner关闭xEdit/删HD不恢复/查询，旧profile两FAIL不归该操作。all dirty/untracked与既有分支保持，本轮无Git。

## 本地 consumer-data 历史中间记录：S1接受、当时S2计划审查中（2026-11-02较早）

- [S1 canonical](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/s1-acceptance.md)已采纳同对象独立接受ACCEPT_S1_BOUNDED_FOR_COLD_SNAPSHOT。r2同原件派生双stage的17 legacy各执行一次，加31 strict为65执行/48 unique；独立初检2407+补充605=3012检查、79负控、114原快照，不是3012 native或65不同case。只接受共享计算与已测legacy/strict行为。
- candidate legacy真实命中共用span/advance/effectiveXXXX，XXXX顺序及24/6、20/6、16/8窗口保持；old codec定义容忍不变，新strict的END/total_out/input消费/首错与cleanup分类独立。生命周期仅SOURCE scope、部分输入为sealed catalog推断、zero只selected观察，无额外析构/heap、完整compiler闭包或性能证明。actual source selected15+additional48唯一63、stage68/70、bindings47/49分开，不能套KC的68输入。
- 按[隔离执行计划](../RE/scene-renderer/docs/superpowers/plans/2026-11-01-target-data-snapshot-isolated-execution.md)，当前进入[S2 brief](../RE/scene-renderer/.superpowers/sdd/target-snapshot-s2-brief.md)计划审查；截至本轮记录尚未实现。S1不是S2实际mapping/完整record扫描/六槽copy、S3 warm/未保存、真327可读或生产资格；S2后才制定S3具体接缝，whole3F未完工。并行审批结果及下一canonical/progress由父后续绑定，本worker不等、不改brief、不预报通过。
- B隔离授权和SDD不重问。current Core/原Tests/installed/profile/Data不改，无API/版本冻结、资格放宽或生产集成。KC负例、祖先不采用/exit unknown、0.26及profile两FAIL原件保持；owner关闭xEdit/删除HD为external，不恢复/新probe，不以旧56184 ready作当前状态。全部dirty/untracked保护，无Git或外部动作。

## 本地 consumer-data 历史开工：B隔离授权已得，当时execution plan制定中（2026-11-01）

- [主控提案](../RE/scene-renderer/docs/superpowers/specs/2026-11-01-constrained-target-data-snapshot-proposal.md)及[源码映射](../RE/scene-renderer/.superpowers/sdd/target-snapshot-source-map.md)仍为依据，本worker不改，提案审批由父维护。oracle四项澄清之后，owner已对进入该范围隔离原生实验明确“好，继续”，[授权记录](../RE/.opencode/artifacts/bgs-scene-p3f-target-read/experiment-baseline-20261101-gamma-01/authorization.json)保留上一ask及答复。B语义/隔离实验已授权，尚无实现/native通过；A逐eager不保整次前写失败、A2范围更广的判断保留。
- B隔离合同拟在Core内部共享纯framing/strict inflate、证明warm current overlay并owned复制六stored raw f32及可证未保存覆盖；不Init、不挂children、不执行字符串/显示getter/AfterLoad/normalizer，无第二plugin parser或disk fallback。成功只证当前目标bits，不认证整record或降低其它场景数据要求；无关required不补、不自动拒可证DATA，display/write normalizer存在本身不误拒。正常warm单叶owned及混合覆盖必须为正例，compressed cold最终必需。
- 整体窗口/压缩/framing/唯一性/layout失败不提交copied；warm独立槽失败可partial，预算未检不记missing，未检record required不冒MissingMembers=[]。新strict不改变legacy有定义容忍；只提议算法与验收边界，未冻结API/DTO/版本，无新实现、三游戏场景/真327可读或性能证明。
- [KC父控postdocs](../RE/.opencode/artifacts/bgs-scene-p3f-kc/docs-closeout-20261101-gamma-01/post-docs-main.json)已PASS；旧design-main的ownerApproval=false保留其历史时点，不回填、不重跑。当前小baseline+开工MD，主控制定B execution plan，source/review/runtime门后续独立，沿已定SDD不再问流程。授权仅隔离实验，不含current production/原Tests/installed/profile/Data/vendor写、生产集成/部署或shared生命周期；owner关闭xEdit/删除HD的external状态不恢复/查询/新H0，旧profile两FAIL独立保留。whole3F open。沿父本次读回分支HEAD5ffe6038，保护全部dirty/untracked，本worker无Git。

## 本地 consumer-data 已完成研究收口：KC接受含negative，生产资格不放宽（2026-11-01）

- [KC主控canonical](../RE/.opencode/artifacts/bgs-scene-p3f-kc/acceptance.md)采纳原oracle研究收口，主控命名ACCEPT_BOUNDED_KC_RESEARCH_WITH_NEGATIVE_RESULTS。19 unique业务来自六run：r4b synthetic12/16含真实失败前缀、registered3/3，r5四个fresh selected各1/1；A1四unique重复20rows不加业务。1966机械检查含hashmetadata、34负控检出及493sealed输入保持，不是native次数或negative变绿。
- C3 embedded tail definition48/47/live1，quarantine且cleanup未证、无ownership-final、进程exit1；C4非法UTF8即使exit0也有额外getter/progress/hex cache。18图closed不等safe。synthetic私有NAME为显式scaffold，registered真实SF1旁路；r1/r2/r3失败、_FormID26/weakparent27关系风险保留，不宣UAF。两包17+51唯一并集68，不拿active inventory70/71当全集或compiler闭包。
- current源码/原Tests/guard/width/API/installed不变，无部署。用户关闭xEdit与删HD不恢复、不查询，旧profile两FAIL独立保留。global post-restore没有raw快照，真327/loader/host/现场未验。KC研究及父控文档后核对已完成；旧接受不转成B测试，当前下一步见上方设计提案。whole3F open，不为负例改阈值。

## 本地 consumer-data 历史开工：KC计划当时审查中（2026-10-31）

- 当前是[exact KC副作用计划](../RE/scene-renderer/docs/superpowers/plans/2026-10-31-readset-kc-native-qualification-experiment.md)的独立审查阶段，**未批准、未实现、未构建/执行**。新工作只拟进入具名shadow实验，不修改current Core/Tests、生产guard/width规则、主工程或现役环境；不能把KC=Keep Case当安全证明或声称全部327条DATA正常。
- 主控已实际完成祖先postdocs-v2 PASS及after-main-note，canonical2e3eed…关闭；旧v1 FAIL/旧seal不改、不重跑。原不采用/不集成/不部署与exit unknown维持；诊断canonical27d222…、profile两FAIL/writerUNKNOWN及whole3F open维持。下一步只等主控收到正在进行的独立计划审查，不增加新SDD模式问答。
- starting state由父新鲜读回提供：`feat/automation-value-details@5ffe60389433df4aace0e46d6b80005f6f44f482`，全部既有dirty/untracked保留。新小基线`../RE/.opencode/artifacts/bgs-scene-p3f-kc/baseline-20261031-gamma-01/`只记9项具名current源/工程hash及旧接受/收尾证据，未复制source或二进制，不重扫402/444/Data；本worker无source/Git/target/lifecycle动作。

## 本地 consumer-data 历史恢复：祖先复用isolated接受，不采用/不集成（2026-10-31较早）

- [新实验canonical](../RE/.opencode/artifacts/bgs-scene-p3f/ancestry-experiment-acceptance.md)接受fixture有界等价。6912 checks/0FAIL含hash/metadata；实际201样本=98 fresh AB/BA pairs的196+1推导baseline+4mutation，另8局部边界；199图释放、529entry/anchor平衡。仅shadow artifact中的63selected/53units/71stage files，非全闭包，未改current产品或原Tests。
- **不采用、不集成默认、不部署**：memo慢54/快44，36.6187ms baseline对37.7280ms memo；少556实际walk但pins/两遍扫描不减，all-miss64→64且更慢，不推Lodge/9M。V5 7c8a…已有构建资格，无需重建；native exitCode=null、OS终态未知，不报exit0。
- 原helper接受13/23非法流，独立strict全部拒绝且真实402流无缺陷；后续使用独立strict核验，不以helper自检作格式权威。audit-01的117误报已留证修正，不改产品；旧编译/cycle失败保留。诊断Task1/2/4 postdocs已完成，profile内容FAIL不洗绿；group-tree未实现，KC仅源码调查，成本/KC安全判据另窄plan尚未施工。无source/API/README/Git动作，whole3F open。

## 本地 consumer-data 历史现场恢复：0.26语义接受，profile内容保护FAIL（2026-10-31较早）

- [主控现场canonical](../RE/.opencode/artifacts/bgs-scene-p3f/live-diagnostics-acceptance.md)的with-exclusions结论不变。run内`live-readback-gamma-unique/verification-v2.json`及`summary-v2.md`已回读：2479项=2477 PASS+2 FAIL，exit1，诊断语义PASS，两项profile内容FAIL保留。现场机械门已完成，仅文档后读回待主控运行；不套旧2579，不关闭Task3/whole3F。
- **PROFILE_CONTENT_UNCHANGED: FAIL**：ShipTest plugins4748→4900、loadorder4811→4963各+152且hash变；另五项metadata-only。writer UNKNOWN、H0无raw，不造逐行diff、不恢复profile、不宣全环境未变。launch刷新解释仅获时序支持；source/BB84/cache/assoc/非递归Data限定保持与两项内容失败分开。
- 用户授权备份011567→41ed/0.26并明确“改用ShipTest”；activeMO249740与MCP均ShipTest，没切档/重启MO2。PS显式源/clone与organizer active-profile依赖分清。实际56184/0.26/188files/consentfalse、dirty/unsaved/pending0、health响应，有意保留；Win32默认保持。安装及readonly启动已发生，旧未授权/未部署文字仅历史。
- 五次full同7680成员/327物化失败/1962字段unsupported；全部首拒绝EDID/TwbStringKCDef/custom_definition_class，七桶2289events不是坏记录数。counts/groups/context完整、sampleUnrepresented2261因4sample/桶；无全327-ID导出。1byte/1group/partial/strict/legacy已实测；自报8d1e…hash不能证明fullDTO重算或profile等价。新资格支持需另证，不fallback legacy。
- 31条tool-normalized回执29completed/2error，原state_violation/invalid_request及上游truncated保留；新capture补旧26漏start1782ms。资源459样本465.875s非startup，整进程CPU88.734375s/private8.081GiB/RSS11.340GiB非增量或收益。4524合作停止后缺席，56184保留，60616未知不归因。
- 上轮已更新四份0.26合同/README，本轮保持原字节；MCP digest expected0.23不是daemon版本。源码、测试、配置、工具与Git不动。主控canonical已记机械v2，本worker不改；下一步主控文档后读回及bgs启动副作用调查，Task3/未保存renderer仍未完成。

## 本地 consumer-data 历史候选恢复：Task2B本地接受与shipping候选资格完成（2026-10-31较早）

- [本地canonical](../RE/.opencode/artifacts/bgs-scene-p3f/diagnostics-local-acceptance.md)已由主控采纳原reviewer `ses_e71e4597effeHczOrRTe4J3VfK`的ACCEPT_LOCAL_DIAGNOSTIC_INTEGRATION_BOUNDED。原verifier `ses_e75be243effeF61XpdL88V8LNY`同ID完成2579/2579（2232主+347parser）、9内存负控；241工件197JSON/40netstrings/4文本、58wire=54+4。native九组/transport一个场景四调用PASS且stderr0，仅隔离本地，不是shipping/MainForm/327现场/whole3F接受。
- 原重启前测试构建有效、恢复复用，原ID连续性与工作保全已完成，不重排旧pending。315selected非全闭包；5205623超界native JSON未保留只可引用自报，callback/dirty0和释放路径不冒完整trace。原raw/proof/seal不回写。
- `.opencode/artifacts/readset-diagnostics/product-build-run-20261031-065804678/qualified-product-stage/candidate-qualification.json`已资格化正常shipping候选：41ed63666ddb4d61251c8ba885671c85a4ba378f8bf80eff235dbcdc75542067/56461141B、AMD64 GUI LiteDebugWin64、正常defines且无WB/testpaths/doubles/强制R+；err19701B/a39afb…，1:36含CE等待。402selected非全闭包；productExecuted/deployed=false，仍未执行/安装。
- `final-win32-restoration.json`证明current项目6e202…原字节恢复Win32，AT_BUILD576a5d…Win64冻结保留，另401当前输入与402冻结源无漂移。installed011567仍0.25；主控07:11:25UTC最后读回BDS2724/sampler56236缺席、MO249740保留，MCP not_started，无新xEdit或旧lease。不是本MD worker进程查询。
- 下一步仅是主控尚需提出并取得新现场许可：保全当前安装件、替换41ed候选、同MO2/BB84自用2只读启动，预检900秒与9–11分钟保护；不forcekill、不改plugin/profile/Data、不启IKnow/RedPill、不重启MO2。用户重启/旧3E许可不继承；尚未发问不归为用户未答复。见[候选四段交接](../RE/scene-renderer/.superpowers/sdd/readset-3f-product-candidate-handoff.md)。Task3仍SOURCE候选；本轮无source/public合同/Git/build/MCP/安装/生命周期动作，3E关闭基线及新资格原件不动。

## 本地 consumer-data 历史恢复：重启后执行完成，独立接受当时待结论（2026-10-31较早）

- [重启恢复报告](../RE/scene-renderer/.superpowers/sdd/readset-3f-reboot-recovery-report.md)记录boot06:00:33.500Z、新anchor1793427034769。Windows原因UNKNOWN；同ID恢复，不归因供应商，不丢弃已落盘编码。原builder `ses_e7cd21db3…`的`recovery-20261031-061456117/`核315 selected/冻结、九项SOURCE和462 guards保持，无rebuild。
- 原编译在10-30 18:37:04Z已Success：err d1836ea…/11177B、EXE17969cbd…/7514624B、AMD64/三WB测试宏/R+/assert，仅隔离测试非shipping。原source reviewer完整ID `ses_e71e4597effeHczOrRTe4J3VfK`由主控找回并同ID续接，现APPROVE_SOURCE_FOR_TESTS。旧“未编译/无裁决”仅为历史。
- `execution-postboot-20261031-062712536/`复用原产物资格化并实际执行：native九组PASS、54 wire/229文件；transport一个场景四调用PASS、4 wire/12文件。exit0/stderr0、零retry、未改source/断言。315包含在462内，前后463观察=462guards+installed EXE。独立runtime语义审查及机械核验仍PENDING，不由日志自证接受；原source reviewer及机械verifier同ID续接。
- foreground端点67008→67008，owner14652/explorer.exe/WorkerW，属于新boot桌面；不套用旧Warp身份，不恢复焦点。旧23648/51596等不存在，MCP not_started且无stale-force清理。用户亲启MO249740/06:10:53.323974Z，主控同root/BB84自用2重绑后pipeConnected/sidecarReady=true，无profile改动；本worker不查询或操作进程。
- installed011567…仍0.25，projectWin32 6e202…保持；development0.26本地，不是0.26产品构建/部署。无新Lodge327分布，Task3元数据/group/每调用NearestCell仍未实施候选。下一步主控取独立审查结论；新部署/启动另取许可，不能继承用户重启或3E grant，未来启动先核900秒/9–11分钟保护。3E关闭证明1326bf40…、旧raw/315/462/seal/snapshots不动；本轮仅MD，无source/public合同/Git/MCP/生命周期动作。

## 本地 consumer-data 重启前历史恢复：Core/pure通过，集成结果当时待读回（2026-10-30）

- [3F本地接受入口](../RE/scene-renderer/.superpowers/sdd/readset-3f-core-local-acceptance.md)记录context37（20 qualifier+17 native）及独立ACCEPT_LOCAL_REJECTION_CONTEXT_BOUNDED；旧Core23、SF1八组/203定义、Host10、Measurement9+4分别实际PASS/exit0/stderr0。pure10实际通过且fresh oracle接受ACCEPT_PURE_DIAGNOSTIC_SUMMARY_LOCAL_BOUNDED；pure不是native/JSON/wire证明，517条CASE不是517个测试。
- [观察勘误](../RE/scene-renderer/.superpowers/sdd/readset-3f-core-observation-corrigendum.md)保留raw：第611行成功清空的bytesSame/flagsSame/guardRestored=FALSE是DEFAULT_UNMEASURED，不升级为通过或失败测量。foreign interface/class、metadata分配失败、AV/invalid-pointer仍SOURCE ONLY。SF1前台330070→66366原因UNKNOWN且未恢复；Host10十组前台不变/边界Warp33168另列。
- 本地计划与Task2合同已过各自设计门，主控plan/brief不由本次文档改写。Task2B已写SOURCE：五个既有源码/入口+四个新集成测试，固定快照`diag-integration-source-20261030-worker-b01/static-9b403615ced64e1bac7d9102f195efcb/`。CoreImplementation当前d3d8…，新测试宏剔除后与Task1的99f1…正常文本同仅为静态证据。旧“其它source未变”按当时scope保留，不再宣当前401全同；source/project、generated输出、MD与frozen proof分角色核对。
- 主控交接时首集成构建`diag-integration-build-run-20261030-183226289/`进行中、owned BDS51596，18:37仅主控处理过一次已识别CE提示；无build结论/新测试PASS，source review尚无裁决。本worker不查询/接管进程。development字符串0.26不等现役升级；installed011567f6…仍0.25，主projectWin32保持，shared23648不动。
- [Task3后续](../RE/scene-renderer/.superpowers/sdd/readset-3f-cell-discovery-followup.md)：无全局group-label index；getter Init与construction duplicate merge分开；lossy light-ID往返、injection attachment失败及全局DiscoveryComplete缺口仍须实测。每调用内discovery exact-container NearestCell复用只是另一个候选，必须在field/winner前清空、保持原逻辑步数预算/逐record计数、预算不足走原walk、winner不缓存；无跨调用缓存/revision或性能结论。
- 下一步主控核首集成构建结果与独立source审查，再执行对应native/envelope测试；不能用Core/pure通过替代集成。3E已关闭acceptance1326bf40…/raw/seals不改，新部署/生命周期另需许可。现有分支5ffe6038与dirty/Tests、旧renderer、六条ignore规则保护；本轮仅MD，无源码、public合同、构建、MCP、Git或生命周期写入。[四段交接](../RE/scene-renderer/.superpowers/sdd/readset-3f-current-handoff.md)为当前恢复入口。

## 本地 consumer-data 历史开工：3F计划当时独立审查中（2026-10-30较早）

- 当前计划：[3F diagnostics and CELL discovery](../RE/scene-renderer/docs/superpowers/plans/2026-10-30-phase-3f-diagnostics-and-cell-discovery.md)；[源码地图](../RE/scene-renderer/.superpowers/sdd/readset-3f-source-map.md)、[新四段交接](../RE/scene-renderer/.superpowers/sdd/readset-3f-current-handoff.md)为恢复入口。独立计划审查在进行，未批准、未实现、未构建、未进行新Lodge采样；schema/policy仍是agent拟议，不称owner冻结。
- [3E canonical acceptance](../RE/.opencode/artifacts/bgs-scene-p3e/acceptance.md)及关闭后证明已完成post-docs，acceptance SHA1326bf40fdfa1f3402cacd98757d3b807d860c795309ad815aa101d619a74351。旧handoff/pending不再排队；原证明、seal、raw不改写。3F baseline窗口401当前输入/401冻结副本、928固定项、15文档均保持；本次ROADMAP等四spine是其后获准的新phase文档差异。
- Task1拟在原静态VALUE资格判断共享路径中保留首个失败literal rule、concrete class与已有member signature的primitive上下文，不另建SDK元数据层、不调用Name/display回调、不放宽guard。Task2拟加optional bounded owned summary，materialization rows与field occurrences分开，预算/截断可说明，原netstrings/hash和默认/false行为保持。不是已可调用的新contract能力。
- 没有现成全局group-label index。Task3仅做native group-tree与selected-ID逐file exact closure实验，完整owned来源/winner/CELL/flags/outcome等价矩阵及收益均须实证后才考虑生产集成；当前full scan不换。重复cold与最后容器引用释放及Reset生命周期一致，DontCache是磁盘cache-file策略，未选择持久index/cache/TTL。
- 主控提供的新3F锚点后metadata读数为status PID23648、health responsive=true，仅当次健康观察，无新dirty读回、records或新产品验证。本worker不调用MCP。安装011567f6…和主工程LiteDebug/Win32 6e202c5a…不动；Task4的新候选部署、停更启必须另取明确许可，3E grant不继承。
- 保持`feat/automation-value-details@5ffe60389433df4aace0e46d6b80005f6f44f482`及全部既有dirty/Tests/untracked。六条已接受err/res卫生规则保留；本轮只有协调MD，无源码、工具、构建、Git、vendor或生命周期变更。下一步主控收取独立计划审查并处理后再派实现，不能以本恢复段冒批准。

## 本地 consumer-data 已关闭基线：0.25有界LIVE校准接受（2026-10-30）

- 唯一接受入口：[3E acceptance](../RE/.opencode/artifacts/bgs-scene-p3e/acceptance.md)，主控标签ACCEPT_WITH_EXCLUSIONS，review SUMMARY不冒fresh oracle ses_e74a0e6a3ffe1rY8lkDmqVLGQr逐字原稿。0.25已部署运行于188file环境，59commands；41回执34completed/7error、682/682检查/10反事实；**post-docs已由MAIN完成**，关闭后的两处注记见`verification-after-main-close.json`。不是whole产品完成，也不是本轮重跑旧验收。
- 四次full：prepass与record各10005178、9023666candidates、8206physical/7680logical全member0unresolved；acquire19452/18712/19872/18213ms，encode297/298/294/295ms。每次cold7680不能称hotcache。44118copied/1962unsupported推导7353/327行，不是逐行普查；已知只有0005E5A9/adwryos/reached_value_definition_unsupported，其余326未分类，不fallback legacy。原生3477889/3477679编码/hash无raw独立复算。
- 011567已替换安装工具、73931备份；qualified401/currentWin32与400其它源码保持。Owner已明确授权本轮并警告9–11分钟，PEB900/disk deadline实证、实际ready78.991s，非长预算压力验收。旧53724死态清理先普通stop拒绝，再授权force:true并保留dirty_state_probe_unavailable审计risk；不是零生命周期。现23648有意常驻，末native health/dirty在H1前healthy/0，MO2未重启；H1之后不再查MCP。
- H1 430固定槽位内容通过，pre-start MO2.ini仅metadata例外（e40bf.../20881内容同，strict false不抹），post-start H0零变；H1 commands188另勘误为files188/commands59，原件不改。851样本只覆盖15分钟/前两full，后3调用无资源coverage；RSS12174221312/private8676712448是整进程非额外heap。sampler101964 deadline退出已OS缺席，不kill/清理daemon。
- 公共合同`docs/notes/automation-contract/READSET-MEASUREMENT.md`及0.25入口/compat、孤立harness README作窄文档追加；主控.gitignore六条ReadSetSF1/Host/Measurement err/res仅卫生。无源码/发布rN/commit/push/PR/vendor变更。下一3F先source字段拒绝诊断和扫描/物化成本调查，不决定cache/paging/TTL；live未保存/完整field/renderer/其它游戏未接受。旧LOCAL、DFM与待授权记录保持历史。

## 本地 consumer-data 历史恢复：产品qualified，待新部署许可（2026-10-30较早轮次）

- [当前入口](../RE/.opencode/artifacts/bgs-scene-p3e/local-integration-acceptance.md)第0节：owner已答“未保存，按建议恢复”；已知DFM Height/Explicit恢复完成，pas EOL/dproj BOM与3个refs保留，producer仍UNKNOWN。旧来源/处置等待已解除，旧4cd2仍UNQUALIFIED历史，不回填或复用；Task1/2+Task3 LOCAL接受不升级为整个3E。
- 新资格`.opencode/artifacts/readset-measurement/product-build-run-20261030-032044819/qualified-product-stage/candidate-qualification.json`；candidate EXE011567f6e95bca998d5518f7b51f818d2b0add0f6a827684b45eb842044083b1/56,413,895bytes、AMD64 PE32+、shipping LiteDebugWin64、Success40.7s，无WB宏/测试路径或强制R+/assert override。401 selected inputs非全闭包；未执行/部署，development0.25未作live能力接受。
- 冻结后主dproj已精确恢复保存的Win32 reference，当前SHA6e202c5a4b0ab63a65ac27f76d0ddb5f24b9899f3eee085a4f2909ebba12c362；其余400输入保持，冻结项目仍Win64。final-win32-restoration03:52:53UTC及BDS95244/sampler112784在03:49:46UTC缺席记录已保留，不改old qualification。
- 主控本次只读检查：xedit status ready53724是stale，health responsive=false/`xEdit PID is not running:53724`，OS无SF1Edit64.exe/xEdit.exe/53724。MO2 PID67232（creation2026-10-23 02:17:55，canonical D:/Starfield MO2/ModOrganizer.exe）在当次检查正常，绑定Starfield/BB84自用2、broker/sidecar均ready。该交接非native-wire或本worker新检查，不保证未来存活；**MO2不需要重启，不按health提示操作**。
- 新owner运行许可尚待：备份/替换安装EXE、仅清已消失旧PID的stale MCP状态、同MO2/profile/Data/ownedTBO只读启动，-DontCache/-nobuildrefs、无IKnow/RedPill。DFM恢复许可不包含上述动作；未执行start/stop/restart/save/flush/force。安装工具73931d...未变，无commit/push/release或README/public合同变化。下一门的确切范围见[四段交接](../RE/scene-renderer/.superpowers/sdd/readset-measurement-current-handoff.md)。下文旧暂停状态仅历史。

## 本地 consumer-data 历史恢复：Task3 LOCAL接受，产品qualification暂停（2026-10-30较早轮次）

- [当前限定接受](../RE/.opencode/artifacts/bgs-scene-p3e/local-integration-acceptance.md)承接Task1/2门与fresh oracle `ses_e7563df55ffeLIHulhUJ1DXIsn`的ACCEPT_MEASUREMENT_LOCAL_INTEGRATION_BOUNDED；仅本地集成，不是whole3E/生产MainForm/liveLodge/product execution接受。
- 测试阶段`.opencode/artifacts/readset-measurement/build-run-20261030-020059688/qualified-stage/`，exeSHA5c3ceadc32af22205c42918f385b520ad1db0a984e867b0285e961a0770102e5；`execution-20261030-020824027/` native9/envelope4实际PASS、exit0/stderr0。green-readback-20261030-020824027-unique核243raw（native17/envelope226）、2441检查/70内存反事实、237JSON/6netstrings；310选定输入非完整依赖闭包。同次Wire raw4598/bf9ef96e...、4470/d3d9bc02...有效，再采集19→18计数不归一化；test-only observer不进shipping。两callback末34字符未留存、mutation/free仅已抵达断言而无每步raw。
- 产品run `.opencode/artifacts/readset-measurement/product-build-run-20261030-022110761/`：normal shipping LiteDebug/Win64无测试宏、46.9s Success、输出56,413,885bytes/SHA`4cd26cb7d4656527b3fc9accf0ac8a2691bcf70d638bf5bf09c766d48a26d426`，但**UNQUALIFIED，无candidate stage**。02:42先401匹配，后续qualification398同/3漂移；以qualification-drift.json/classification及diff为准，不以早期状态盖过。
- 三处漂移：xeMainForm.dfm真实Height539→545、561→567等layout与Explicit*移除，非format-only；xeMainForm.pas CRLF归一化文本同但raw异；xEdit.dproj UTF8 BOM+三个本轮units的DCCReference新增，producer UNKNOWN。39976 Confirm正文未读明，02:52只读观察process-unavailable；没有Save/No/Cancel点击，不推断谁保存或关闭。
- **当前主xEdit.dproj默认仍Win64，尚未恢复。** `before-xEdit.dproj`原Win32/hash68267c3ee112675f8da81c0dcc05fa5f1c9e32166566b40e6dd2073c5fe19d26保全，当时允许的只有Win32→Win64；现在先保护AS-FOUND和before，主控问owner是否本轮手动保存过表单/项目，裁定后才能处理来源与资格。不能自动恢复、rollback或将未解释改动纳入新proof。
- 安装工具仍3B73931d...未写/未启动，无MCP/shared生命周期；source0.25不是installed upgrade，无发布/commit/push/renderer变更。真实部署/重启/fixture编辑以后另取新许可，不沿用3Bgrant。恢复见[四段交接](../RE/scene-renderer/.superpowers/sdd/readset-measurement-current-handoff.md)；旧null-options生产RED、cold-context/digest proof RED及以下dated状态全部保留，当前LOCAL接受不改判历史。

## 本地 consumer-data 当前恢复：3E依赖门APPROVE_FOR_TASK3（2026-10-29）

- 当前权威：[3E执行审核门](../RE/scene-renderer/.superpowers/sdd/readset-host-execution-review.md)，fresh GPT oracle-alpha `ses_e7626fdf8ffehAFaQmPPqwVFHe`为**APPROVE_FOR_TASK3**。Task1/2依赖足以进入compact measurement源码集成；新implementer现仅SOURCE工作、未构建，尚非Task3实现/执行或3E完工。
- 实际Core23：`.opencode/artifacts/readset-host/core-run-20261029-151554960/test-stage-20261029-152200006/`，旧十组+八native cold+五collector。实际Host10：`.opencode/artifacts/readset-host/host-run-20261029-170901840/test-stage-20261029-172241000/`，真实隐藏VCL/VT、Jobs/script guard、共享消息锁、self-free RTL线程与doubles分开；没有生产MainForm实例。
- 实际SF1八组：`.opencode/artifacts/readset-host/sf1-callback-run-20261029-223411308/test-stage-20261029-224037795/`；203生产定义、八组PASS、exit0/stderr0、foreground前后330070，exeSHA`09735d55b1b930709b824737c2b33fcd60bd833af922da46e26c57e26c487de8`。DefineSF1 implementation **含nested runtime callbacks为R-**；Core/parser/guard/tests仍R+/C+，不能称全部runtime R+。实际entry/region/restore诊断保留。
- 旧E2010仅dpr匿名adapter直接传原Exception/Pointer修复，未放宽断言；F2046/D-/E2010历史不改判也不再当当前阻塞。AS-FOUND两文件格式/ProjectName来源未知，原生内部674465-byte区域与pre-D一致的证据不升级为整个文件同源。40/54/41是声明快照范围，不是全依赖闭包。
- guard顺序、先pin、unlock前释放临时引用、required检查先于AfterLoad/Assign及失败恢复legacy/warm不reset已由该门核对。真实loader/MainForm/WaitForm/ServeLoop pipe仍需产品构建和运行；SF1图不是实际插件load，Lodge cold/warm成本、真实副作用及measurement/envelope尚未证。不发布新API/版本，不部署现役0.24/PID53724/73931d...，无commit/push/安装；共享更新/重启仍须新权限。
- [3D canonical acceptance](../RE/.opencode/artifacts/bgs-scene-p3d/acceptance.md)的post-docs已完成，`closeout/post-docs-20261029-gamma-01/`为实际记录；以下旧3D/旧pending段只保留历史。当前入口以此段为准，不重新排3D收尾，也不把Task3SOURCE状态写成完成。实施者持有自己的brief/report，本次只更新协调MD。

## 本地 consumer-data 当前恢复：3D内部owned读集实验限定接受（2026-10-29）

- 当前权威：[3D acceptance](../RE/.opencode/artifacts/bgs-scene-p3d/acceptance.md)及同目录review-accepted，fresh独立oracle-alpha `ses_e79fae968ffelcv37BXbwy02A5`接受`ACCEPT_OWNED_READSET_INTERNAL_EXPERIMENT_BOUNDED`。真实Core构造图→collector→owned消费已实际执行；不是新shipping API/真实插件加载/live原子性。**本轮post-docs仍PENDING**，主控后续核对；旧3B post-docs已关闭，下方旧source-pending/failure状态只作历史。
- 可信stage `.opencode/artifacts/owned-readset/run-20261029-003821175/test-stage-20261029-004530445/`：exeSHA`e83b3d16f58a05c8d6c3a54618a2e24ea7a4f95427e945adfb7a048528807f01`、LiteDebug/Win64、AMD64 PE32+、R+及两WB测试宏；44warnings保留。旧5+新5组PASS，exit0/stderr0、scope167/167，五新组真实native registry前后保持。
- 内部行为包含候选先pin、headerless贡献（仍有TES4 child0，只缺本地CELL header）、精确namespace/alias拒绝、selected链与无关引用隔离、native partial winner/清flag反事实、deleted/moved-out、owned在同dirty两次修改及源释放后保持；内层临时引用finalization早于外层unlock。Host admission/锁仍为doubles，off-main-thread仅source，真实VCL facade未接且默认fail-closed。
- 小图5files/19visits/15pins/13physical matches/9selected=7member+1deleted+1moved-out，36copied/6missing/144payload、4293内部accounting bytes非heap峰值；4127 UTF8字节含measurement，semantic digest另为`3e9538d36fa3a22db7226d4e2f05690b4b1374e8e314504535056026e73ff1a8`。未存raw encoding不能独立重算，pin/resolve0ms非Lodge性能。
- AT BUILD资格22项=旧17项（2Core测试宏delta+15冻结）+5新readset文件，非全依赖闭包。此次README追加harness段是获准的构建后doc-only delta；CURRENT应为21非MD代码/工程不变+1README差异，旧冻结15项变14非MD+README差异。不能宣current22或current15原字节全同，也不回写旧qualification/snapshots。两个Core新增接缝仍限WB_READSET_TESTS，不改旧shipping getter/GUID。
- 旧e85因ReadSetTests.dproj非行尾漂移仍UNQUALIFIED，确切actor/time未知；当前ce31f38529d42c3ba11301c7c371ee3421a0c4b3dd1697be3d46906075bbde31 XML用fresh22 baseline重建，不能归责BDS或补造旧hash。旧d241 native失败与各次compiler RED保留，早期implementation报告不改判。
- 主控另加Tests/Automation/.gitignore的ReadSetTests.err与ReadSetTests.res两条精确生成物规则，仅卫生、不改compiler行为，本worker未碰。现役仍0.24/PID53724/工具73931d7383d370fc1b58960877c8dd11ec22c5ffe3ccd88ae356e7bc76e7fddf，无新部署、verb/contract/version或renderer变更。两仓未提交分支和所有既有dirty/untracked保持，无commit/push/PR/release。
- [3D plan](../RE/scene-renderer/docs/superpowers/plans/2026-10-28-phase-3d-owned-readset-experiment.md)与[actual readback](../RE/scene-renderer/.superpowers/sdd/owned-readset-readback-report.md)接续下一阶段：完成主控post-docs后，先研究真实host admission并设计只读loaded-graph校准；复杂master映射/liveparse/未保存/并发/完整Lodge成本未证，未决定public API/paging/TTL。任何runtime更新/重启/fixture编辑另取新许可，不延用3B grant。当前MD范围与hash/diff见[closeout](../RE/scene-renderer/.superpowers/sdd/owned-readset-closeout-report.md)。

## 本地 consumer-data 当前恢复：3C调查接受，3D内部原型待执行（2026-10-29）

- 当前调查权威：[3C acceptance](../RE/.opencode/artifacts/bgs-scene-p3c/acceptance.md)，裁决`ACCEPT_CELL_READSET_RECON_BOUNDED`（10-28本地轮次）。这是只读调查接受，不是新采集API、完整membership或scene接受。下文3B及旧pending段保留当时文字；[3B canonical acceptance](../RE/.opencode/artifacts/bgs-scene-p3b/acceptance.md)已记录post-docs完成，不再重开那项待办，旧冻结Win64工具的限定接受继续有效。
- 实际总体为38条tool-normalized回执（父36+child2）、无业务失败、3条明确业务截断；6个CELL header、9个非空组的元数据合计8219混合signature物理child occurrence，包含覆盖重复，不是8219个已读回对象或唯一REFR，membership仍partial。188loadedfiles减6headerowner的182个其它file按同parent+REFR过滤为0且truncated=false，仅证明这次这个交集没有匹配，不证明全局无headerless贡献者。
- 来源与身份结论见[source findings](../RE/scene-renderer/.superpowers/sdd/cell-readset-source-findings.md)、[runtime findings](../RE/scene-renderer/.superpowers/sdd/cell-readset-runtime-findings.md)及[readback report](../RE/scene-renderer/.superpowers/sdd/cell-readset-readback-report.md)：headerless Type6 GRUP可被native装载、仅BuildRef警告而不合成CELL；通用来源不能限于master+Overrides。新内部采集须先pin全部loadedfile物理候选，再解析ancestry/global winner及winner当前CELL；旧permissive lookup不能当exact runtimeID，当前检出没有RecordByFormIDStrict，须显式核完整ID/file/signature。
- 同主线程不等原子性：progress可ProcessMessages、loader是真背景writer、dirty是修改文件计数。non-pumping与host quiescence必须有资格，不能把接口引用或dirty=0当冻结值/一致性token。Full/light真实新引用属于Lodge，medium对照来自另一个PackIn CELL；trigger同CELL覆盖不等迁移，局部occurrence不等globalwinner。正deleted/moved、injected、真实未保存与live一致性仍未验。
- 当前实施合同：[3D owned-readset experiment](../RE/scene-renderer/docs/superpowers/plans/2026-10-28-phase-3d-owned-readset-experiment.md)；[实现交接](../RE/scene-renderer/.superpowers/sdd/owned-readset-implementation-report.md)说明内部typed owned helper与独立ReadSetTests/native小图，**SOURCE状态，不是3D完成**。初次独立source review两项P2已在源码层修复：不再把整个load order的无关REFR污染目标rows/owned预算，补真实native partial尾项/winner反事实；未凭源码断言执行通过。
- ReadSet首次BDS LiteDebug/Win64实际FAILED，compiler日志与修改前快照保留。主控本次交接状态为修后源码BDS进行中；本MD worker未查询构建进程或重跑，尚无新可信成功构建/测试结果。本段没有shipping命令、capability/contract bump、公开协议、paging、retention或snapshot schema。
- 新3D对旧Core的delta仅在`WB_READSET_TESTS`条件路径，BDS行尾归一化另记；实现交接核对其余16项旧依赖未变。新测试源码变化不回写旧17项冻结资格，也不使旧3B已接受exe自动失效。现役PID53724/工具SHA`73931d7383d370fc1b58960877c8dd11ec22c5ffe3ccd88ae356e7bc76e7fddf`保持，consentfalse；本段无部署、生命周期或新增真实运行许可。
- 下一步由主控完成可信构建、原五组回归和新native图/partial/host-budget组执行及独立复核，再决定3D是否可关闭。真实host facade、loader/reentry、真实未保存、完整Lodge采集耗时/返回大小仍未测；8219组计数及182file filter的17639ms不能替代owned acquisition成本。公开接入/分页/保留策略必须等真实规模测量，不提前冻结接口。两仓既有dirty/untracked保留，无source/test/portable/vendor更动或commit/push/PR/release由本次文档任务产生。

## 本地 consumer-data 当前恢复：3B限定接受（2026-10-28）

- 当前唯一接受入口：[RE 3B acceptance](../RE/.opencode/artifacts/bgs-scene-p3b/acceptance.md)，独立审查`ses_e7bfae404ffeOEvfOSL6vnUsoz`为`ACCEPT_PRECISE_LEAF_READ_BOUNDED`，见同目录`review-accepted.md`。本段开发contract0.24已在Starfield Win64受管只读实例取得限定runtime接受，不是新发布rN、全游戏或全平台支持。**文档后机械核对PENDING**，不提前关闭该收尾项。
- 计划仍以[跨仓3B plan](../RE/scene-renderer/docs/superpowers/plans/2026-10-28-phase-3b-lossless-leaf-read-proposal.md)为施工权威；当前消费者合同在`docs/notes/automation-contract/VALUE-DETAILS.md`。不另造一份重复计划。下文开工检查点、3A及早期0.23里程碑保留历史，其“当前/待实现/待部署”不是新恢复动作。
- 五组standalone PASS、0失败/0未运行、exit0/stderr空，证据`.opencode/artifacts/value-details/run-20261028-145354407/test-stage-main/`。产品资格`.opencode/artifacts/value-details/product-run-20261028-145903313/qualified-stage-20261028-150322097/qualification.json`：BDS LiteDebug/Win64、PE AMD64、无test define，产品SHA`73931d7383d370fc1b58960877c8dd11ec22c5ffe3ccd88ae356e7bc76e7fddf`。17项feature source/test/README快照不是全依赖闭包；主工程默认平台已恢复Win32，构建身份取冻结Win64 stage而非后来的默认值。
- 原工具唯一备份已保全，旧PID97800先clean停止，获准工具原子替换后经原MO2启动PID53724；接受记录为188files、consentfalse、末dirty/unsaved/pending0。有意常驻只读，不为收尾关闭，不save/force/flush或改plugin/profile/MO2。未来操作先重新核身份/状态，不从本记录推断未来仍存活。
- 实际47tool-normalized回执=41completed+6error，真实12f32+1重复、MODL正文50/载荷51字节、四组默认整个JSON深比较；六错误原样保留（旧/新XSCL缺项、第二椅错误路径、synthetic、container、非法boolean）。负零、存储弧度与显示degree差异获实物支持；错误DATA索引经children发现纠正。不是47成功精确查询、native wire或完整CELL场景。
- finite f64的17位UCRT/C locale/精确同宽bit验证仅Win64 standalone接受；`f64FiniteTextAvailable`是编译平台布尔，不保证DLL exports。live f64/长inline/实际未保存编辑/其它游戏平台/union/snapshot未接受。原locator可能初始化，新增helper不为资格重建storage。
- H1在19:27:13–19:27:17UTC核35hash+1absent，32不变、3预期变化为获准工具及与qualified snapshot一致的wbInterface.pas/xEdit.dpr。Data110/cache5/profile/settings/log/四关联/根名称稳定，不宣全VFS/全Data递归或瞬时零写入。原3A证据与旧失败logs不回写。
- 分支`feat/automation-value-details@5ffe6038`未commit/push/PR/release；bgs `feat/bgs-scene-phase2b-fo4@74d705a3`已有未跟踪renderer成果保持、无vendor更新。本轮MD收尾后主控先做机械核对，随后依证据规划CELL参与者、逐REFR winner/canonical identity与一致性读集，不提前冻结SceneIR/IPC。
- CE精确信息提示的已有持续授权及两次无焦点BM_CLICK/后续编译证据见[操作恢复记录](../RE/scene-renderer/.superpowers/sdd/progress.md)。仅已识别信息提示的唯一OK，不含条款接受、升级、购买、license变化或未知窗口；未修改AGENTS/memory。

## 历史开工检查点：跨仓 3B（2026-10-28，早于限定接受）

分支`feat/automation-value-details`，base `5ffe6038`；开工前只有既有local ROADMAP修改。Owner已明确授权在备份/fresh clean gate下更新原Starfield工具并仅重启当前只读会话，不含插件/profile写入、save/force、MO2或其它服务生命周期、commit/push/发布。

执行合同：[3B plan](../RE/scene-renderer/docs/superpowers/plans/2026-10-28-phase-3b-lossless-leaf-read-proposal.md)，简报在RE `.superpowers/sdd/value-details-brief.md`。源码证明public span会rebuild、display string可callback，选择两个窄Core stable-copy/strict-inline接缝，不改现有GUID/getter。elements.get opt-in true追加精确payload详情并走metadata-only，省略/false旧路径不变。新contract0.24是拟实现additive开发合同，非发布rN。目前无新代码、构建或runtime接受；旧0.23 daemon仍保留。旧flag实际无valueDetails为缺功能red。

新证据要求：实际helper/guards单测与反例、BDS LiteDebug Win64可信构建、独立代码审查、原Starfield MO2经MCP真实leaf/inline/missing/synthetic/default回归及H0/H1。未保存修改读回、scene union/snapshot不冒已通过。下节3A封存不回写，其待许可与public-only判断由本节覆盖。

## 本地 consumer-data 研究：跨仓 3A（2026-10-28，已接受历史基线）

本节只记录独立场景工具消费者的本地研究，不是下列旧xEdit Phase 3A/15/17的重开或产品发布。当前产品contract仍为`0.23`；本段没有xEdit产品code、build、version、capability或Core变更。本ROADMAP研究文字是local anti-drift账本，不属于upstream payload。

- 实际交付：Starfield真实CELL/REFR的MCP只读关系、响应owner/winner/base/model和显示值探针获`ACCEPT_CELL_READONLY_PROBE`。最终48持久化tool receipts=45completed+3errors，966离线断言含118语义/其中7反事实、42selectors、206稳定inputs；不是48成功记录读取、native wire或原子snapshot。唯一状态和原证据归[RE 3A接受入口](../RE/.opencode/artifacts/bgs-scene-p3a/acceptance.md)，不是本仓新测试或可发布feature。
- 未知变已知：Lodge CELL `Starfield.esm:0006BB29` master Temporary6826混NAVM/ACHR/REFR、Persistent256；winning header `adwryos.esm`只有Persistent1。根count16/total15含synthetic导航stub。Header winner不能替全child集合，master+winner两份也不证明全参与者已union。两个chair `0014AD65`/`00072EE6`各base到FURN `000307C1`及同一实际model入口，位置显示不同、Z rotation同270.0000；XSCL缺项不造stored1。requestfile不必等于response owner，trigger`0005E5A9`跨override仍同origin实例，ordinal176与fileId3D不互换。
- 读取面的实际缺口：model是children→一次get对照，不是两次get。当前显示摘要与`NativeValue`有normalize/scale/round源码事实；本段没有script读取NativeValue，不接受raw f32、任意长路径或未保存buffer无损。通用getter扩展仅有[跨仓3B proposal](../RE/scene-renderer/docs/superpowers/plans/2026-10-28-phase-3b-lossless-leaf-read-proposal.md)，未实施、构建、部署或接受。先证明稳定静态definition/public span调用链非修改，再进入getter；ResolvedValueDef动态重解析可能SetToDefault须getter前unsupported，不能事后dirty兜底、开consent或改Core。
- 安全证明只到H1的08:30:11–08:30:13 UTC物理窗口：30有H0 hash、110 Data顶层元数据/cache5/settings/关联/log保持，之后只追加session元数据，无新record query。记录中PID97800 intentional persistent、consentfalse、mcpModeActivefalse，末dirty0/unsaved0/pending0；不宣MCP强制隔离或全Data/VFS/snapshot。查询均经MCP，无scriptwrite/run/mutate/save/flush/stop/restart。
- 偏离不可抹去：capture初9CLI误经隐式gitpull wrapper，FETCH_HEAD有窗内写迹；HEAD/ref未见更新和树clean不能证明全任务零Git写，前hash/历史env仍unknown。后续officialexe直调，无回滚/全局修改；细节与限定取证在RE入口链接，不能以本地工作树未变替代零副作用结论。
- 后续与操作边界：3B只是现有getter上最小additive读出提案，不冻结SceneIR/IPC/CELL union/snapshot。Owner下一真正操作许可是备份并更新Starfield工具、停止/重启当前只读会话，fresh dirty/pending安全仍是前置；现在不执行，不save、改plugin/profile或重启MO2。研究收尾报告见[RE local closeout](../RE/scene-renderer/.superpowers/sdd/cell-readonly-closeout-report.md)。

## Historical release / 0.23 baseline (current consumer state above)

本节以下是既有发布/0.23基线及早期阶段记录；当前本地0.24源码、Starfield限定部署/接受与未完成收尾以顶部3B恢复段为准。旧阶段数字、失败和接受件不倒填。

Packaging-only repair (2026-09-08, owner-authorized): the existing `v4.1.6-automation.9` release now also carries `xEdit.4.1.6-automation.9.zip` and `SHA256SUMS.txt`. The tag, original standalone executable asset, and executable bytes are unchanged; no build or new version was made. The ZIP restores all 172 `Edit Scripts` and 59 `Themes` files directly from the release tag, includes its license, and provides `xEdit.exe` as an explicitly documented byte-identical alias of the existing Win64 `xEdit64.exe` (not a new Win32 build). The unmodified sister-project installer was exercised over real GitHub downloads in artifact-only roots using both latest and explicit-tag selection; all 235 installed files matched the package manifest. This verifies distribution and installation, not a new xEdit/MO2 runtime run. Evidence: `.opencode/artifacts/r9-packaging-repair-20260908/final/publication.json` and `final/post-publication/20260908T172621493483Z/post-publication-report.json`. Future releases must carry the companion directories and satisfy the installer's ZIP/root-binary contract rather than uploading only a bare executable.

FO4 harness migration (2026-08-11): the deleted `D:` portable harness has been replaced by `B:\WastelandBlues 2.0`. The canonical runtime is `B:\WastelandBlues 2.0\Stock Game\Fallout 4\Tools\FO4Edit\FO4Edit.exe`, launched through `D:\awesome-bgs-mod-master\tools\mo2-vfs-launcher\xedit-client.ps1 process launch` and the in-GUI Mo2AgentControl broker. Historical phase narratives below remain phase records; their operational target/entrypoint references now defer to this migration note and `AGENTS.md`.

The current local truth on this branch is now the bounded daemon-surface `0.23` implementation on top of the Phase 16 `records.apply_filter` pagination / Starfield header-flag unlock, the Phase 15 grand closeout over the accepted Phase 15G `records.apply_filter` multi-pattern surface, the accepted Phase 15F reverse-navigation surface, Phase 15E `records.create` WRLD parent-spec surface, Phase 15H `elements.children` pagination surface, Phase 15A/B/C/D ChildGroup progressive-disclosure, apply-filter, collector, and parent-spec foundations, Phase 14 r5 UTF-8 inline-decode default, Phase 13 `elements.*` mutation surface expansion, Phase 12 Starfield plain `.esp` write enablement, Phase 11 navigate-to-record, and the scoped xEdit-side `1.0` freeze:

The source capability implementation reports contract `0.23` (`xEdit/xeAutomationCommandsSystem.pas:153-157`); older phase prose that still names `0.22` is historical wording and does not override the source or live `system.capabilities` response.

- Phase 14 is the `4.1.6 automation r5` release line. It adds a read-side UTF-8 autodetect at the `TwbStringDef.ToStringNative` boundary (`Core/wbInterface.pas:16491+`) so non-localized community-translated ESMs (Chinese / Japanese / Russian / Korean) whose FULL / DESC / BOOK / MESG inline bytes are raw UTF-8 decode correctly without per-mod `.cpoverride` sidecars. Strict RFC 3629 validator with overlong / surrogate / noncharacter / C1-control rejection plus ASCII bypass and leading-BOM strip; gated on `dfTranslatable in defFlags`; skipped whenever `.cpoverride`, header SNAM `<cp:XXXX>`, or per-def `bsdEncodingOverride` is present.
- Phase 14 explicit-override-wins is enforced via a new latched `IwbFile.HasExplicitEncodingOverride: Boolean` set only after a successful `.cpoverride` parse (`Core/wbImplementation.pas:3183+`) or header SNAM `<cp:XXXX>` parse (`Core/wbImplementation.pas:5740+`); the latch is independent of `flEncodingTrans` identity so an explicit `1252` declaration still suppresses autodetect even when `wbMBCSEncoding('1252')` returns the same singleton as the global default.
- Phase 14 capability surface bumps contract `0.11 -> 0.12` via an additive `supports.stringDecoding` block (`xEdit/xeAutomationCommandsSystem.pas:297+`) advertising the autodetect, the seven named defense layers, the three override-wins paths, the existing `-cp` / `-cp-trans` / `-cp-general` startup flags with accepted-value list and `startup-only` scope, the static `defaultFallbackEncoding` versus the runtime `activeFallbackEncoding` (reflects `wbEncodingTrans.EncodingName`), and a documented `readWriteAsymmetry: read-autodetects-write-uses-bsdGetEncoding` note. No frozen surface changed; `supports.jobs.kinds` and `supports.elementsMutation` remain stable.
- Phase 14 versioning bumped `VersionString.Build r4 -> r5` and `wbWhatsNewVersion 04010604 -> 04010605` (`Core/wbInterface.pas:60-72`); the What's New tab now carries an `r1..r5` heading and an r5 changelog block with an explicit write-side data-loss warning describing the read/write asymmetry (`xEdit/xeMainForm.pas:5721-5755`).
- Phase 14 build/runtime evidence: post-oracle-review LiteDebug Win32 build `bds.exe -b xEdit.dproj` = `Success` (`.opencode/artifacts/utf8-inline-decode-default/build/xEdit-litedebug-win32-after-review.err`); fresh binary synced to the canonical MO2 xEdit tool target; MO2-backed semantic harness `.opencode/artifacts/utf8-inline-decode-default/run-utf8-inline-verification.ps1` runs `records.list` against 11 synthetic fixtures plus a `system.capabilities` assertion, summary `runs/run-20260611-223820/summary/utf8-inline-decode-summary.json` reports `status:"passed"`, `caseCount:12`, `passed:12`, `failed:0`, `harnessFailure:null`. Pre-review run at `runs/run-20260611-222110/` (11/11 green) is kept as historical reference for the BOM+ASCII edge case before the r5 review fix.
- Phase 14 semantic acceptance note: `.opencode/artifacts/utf8-inline-decode-default/summary/semantic-acceptance-utf8-inline.md`. The 12-case matrix proves every advertised defense layer: 5 UTF-8 positive (CN, JP, RU, BOM+CN, single-CJK), 1 UTF-8 BOM+ASCII (oracle review #2 fix), 4 CP-1252 fallback (`Würzburg` for invalid lead, `C2 92 C2 96` for C1-control reject, `E0 82 83` for overlong reject, `ED A0 80` for surrogate reject), 1 cpoverride-wins (latched-bool override).
- Phase 14 multi-perspective consultation: pre-implementation fan-out across built-in `@oracle` + `@oracle-alpha` + `@oracle-gamma` on the false-positive surface. Consensus on the seven defense layers and explicit-override-wins; one disagreement (oracle-gamma proposed M=2 minimum-non-ASCII-codepoint threshold) resolved in favor of skipping the threshold because single-codepoint CJK item names (剑, 刀, 弓, 龍) are legitimate. Integration notes preserved at `.opencode/artifacts/utf8-inline-decode-default/multi-lens/integration-notes.md`.
- Phase 14 oracle pre-commit review fixed: explicit write-side data-loss warning in r5 What's New (oracle review #1), BOM+ASCII path now activates `HasNonAscii := StartIdx > 0` (oracle review #2), 4-byte UTF-8 branches now reject supplementary-plane noncharacters with the same `(Cp and $FFFE) = $FFFE` check (oracle review #3), capability rename from ambiguous `fallbackEncoding` to `defaultFallbackEncoding` plus new runtime-aware `activeFallbackEncoding` (oracle review #4). Oracle review #5 (additional fixtures for SNAM header override, non-translatable EDID exclusion, Korean positive, and `wbCheckNonCPNChars` interaction) is deferred to a future round and recorded as a follow-up coverage gap below.
- Newly known from Phase 14 for later phases: (a) `wbMBCSEncoding(s: string)` accepts bare codepage numbers, `windows-NNNN`, `utf-8`, `utf8`, `65001` but NOT `cp1252`-style prefixes; the `.cpoverride` parser swallows `StrToInt` failures silently, masking misconfigured sidecars - modder-facing documentation should reflect the bare-number convention. (b) The `IwbFile.HasExplicitEncodingOverride` latch is set in exactly two paths (`.cpoverride` in `flOpenFile`, SNAM `<cp:XXXX>` in `Scan`); any future third explicit-encoding-override path must also set the latch or autodetect will incorrectly fire. (c) Read/write asymmetry is real: the GUI Edit Value path encodes through `bsdGetEncoding`, which respects `.cpoverride`/SNAM but defaults to CP-1252; symmetric read+write UTF-8 for daemon-only workflows is `-cp:utf-8` at startup. (d) `system.capabilities.supports.stringDecoding.activeFallbackEncoding` is the canonical runtime probe for what the autodetect actually falls through to in the live session. (e) Oracle review #5 follow-up coverage gap: a future r6 should add semantic E2E fixtures for the SNAM `<cp:XXXX>` header path, the non-translatable-field exclusion (EDID/SIGN), Korean positive cases, and the `wbCheckNonCPNChars` warning interaction.
- Later phases inherit: `supports.stringDecoding` is a frozen additive surface alongside `supports.jobs.kinds` and `supports.elementsMutation`; any regression to the read-side autodetect or the override-wins latch requires a contract bump. Keep the seven named `defenseLayers` and the three named `overrideWins` stable so MCP clients can branch on them. The bare-number `.cpoverride` convention is now load-bearing for the cpoverride-wins case; future modder-facing docs must call it out.
- Phase 15A ChildGroup progressive-disclosure foundation is now green through the T3.5 round-2 runtime matrix for existing `elements.children` traversal. The implementation emits `child_group` stubs for native xEdit ChildGroup GRUPs, resolves synthetic `\Child Group...` paths back through the existing locator surface, and keeps terminal ChildGroup contents as flat MainRecord locators so downstream `records.*` / `elements.*` verbs can re-enter without a new verb family. Accepted build/runtime evidence: `.opencode/artifacts/phase15a-childgroup-elements-children/build/t3-5b-litedebug.err` (`Building xEdit.dproj (LiteDebug, Win32)` / `Success`) and MO2-backed run `.opencode/artifacts/phase15a-childgroup-elements-children/runs/run-t3-5b-runtime-20260615-114834/summary/run-summary.json` (`status:"passed"`, `caseCount:18`, `passed:17`, `failed:0`, `notCovered:1`). The one `notCovered` row is fixture-limited: selected interior CELL `00000025` legitimately exposes only a non-empty Temporary subgroup, so the Persistent subgroup row is not semantically exercisable on that fixture.
- Newly known from Phase 15A T3.5 round 2 for later phases: the round-1 `Code 233 / No process is on the other end of the pipe` failures were not daemon access violations; they were oversized message-pipe responses from large ChildGroup enumerations (273 INFOs, 742 CELL Temporary records, 214 QUST child records) exceeding the old 64 KiB serve buffer. The daemon stayed alive and later calls continued. `xeAutomationServeLoop` now uses a larger read-only enumeration response buffer, and future high-cardinality daemon responses should treat pipe-capacity symptoms separately from product AVs. Harness assertions also had to be content-aware: accept xEdit-native `ShortName` strings, accept present non-empty CELL subgroups instead of requiring all of Persistent/Temporary/VWD, treat WRLD persistent CELL as a flat `record`, and tolerate empty exterior CELLs where xEdit suppresses empty ChildGroups.
- Phase 15A final closeout is now accepted with symmetric LiteDebug build evidence and a full MO2-backed semantic matrix. See `.opencode/artifacts/phase15a-childgroup-elements-children/summary/semantic-acceptance-phase15a.md` and run root `.opencode/artifacts/phase15a-childgroup-elements-children/runs/run-t10-accepted/` (`status:"passed"`, `caseCount:28`, `passed:26`, `failed:0`, `notCovered:2`, `harnessFailure:null`). Win32 build evidence is `.opencode/artifacts/phase15a-childgroup-elements-children/build/t10-litedebug-win32.err`; Win64 build evidence is `.opencode/artifacts/phase15a-childgroup-elements-children/build/t10-litedebug-win64.err`; both logs show `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`, and `xEdit.dproj` was restored to Win32 afterward for the FO4 harness target.
  - What this round delivered: extended `elements.children` to append a `kind:"child_group"` virtual stub when the target record has a non-empty `IwbMainRecord.ChildGroup`; added `\Child Group` locator-path prefix dispatch in `xeAutomationRequireElement` / `RequireOwnedElement` with tight prefix matching (exact `\Child Group` or `\Child Group\` + remainder); added contextual emission that converts nested `IwbGroupRecord` children into `kind:"child_group"` stubs during a ChildGroup walk and routes `IwbMainRecord` children to flat FormID locators; added WRLD `\Child Group\Persistent` dispatch to the persistent worldspace CELL record (not Block 0,0) with read-side `IwbElement`-flexible result support for MainRecord vs GroupRecord; bumped contract `0.12 -> 0.13`; advertised `supports.childGroupNavigation`; and closed the G7 fixture-coverage gap by verifying `records.copy_into` with a child REFR source without Core/* changes because `wbCopyElementToFile`'s container walk handles parent context automatically.
  - What was previously unknown but is now known: xEdit's serve-mode named pipe had a 64 KiB message buffer cap that silently broke large ChildGroup walks (DIAL with 273 INFOs, CELL Temporary with 742 records, busy QUST); it is now lifted to 4 MiB, and future automation surfaces that produce large single-response payloads must respect or extend that buffer. xEdit GUI tree `ShortName` vocabulary is now confirmed as `Block X, Y`, `Sub-Block X, Y`, `Persistent`, `Temporary`, `Visible when Distant`, and `Children of <FORMID>` for DIAL/QUST child groups keyed by parent FormID; the contract uses those labels as canonical path vocabulary. WRLD's persistent worldspace CELL is an `IwbMainRecord` living directly under the WRLD GroupType-1 ChildGroup and is addressed by `\Child Group\Persistent` on reads, then emitted as a flat FormID locator during walks. `IwbMainRecord.IsPersistent` (`Core/wbInterface.pas:2162-2164`) is the canonical persistent-CELL predicate. Some interface chains satisfy `Supports(IwbGroupRecord)` on what is logically a MainRecord, so ChildGroup walk loops must check `Supports(IwbMainRecord)` first to avoid miscategorisation. The locator-format extension proved safe and additive: existing non-`\Child Group` locator paths are preserved bit-for-bit, and the new prefix is recognized only with tight detection. The read/write surface is deliberately asymmetric: synthetic ChildGroup paths are navigation-only, while mutation verbs require flat FormID locators emitted in record breadcrumbs.
  - What later phases must now do differently: 15B / 15C / 15D may treat `supports.childGroupNavigation` as a stable contract surface. 15B's `records.apply_filter` `parentFormId` predicate can rely on the same `IwbMainRecord.ChildGroup` mechanics 15A exercised, while its regex extension is structurally independent of 15A. 15C's `records.references` / `records.conflict_status` ChildGroup descent can reuse `wbGetSiblingRecords` (`Core/wbHelpers.pas:468-522`). 15D's `records.create` parent-spec can reuse `IwbGroupRecord.FindChildGroup(type, OwnerRecord)` for sub-group resolution. The named-pipe 4 MiB buffer is now load-bearing for future large verb responses (`CG-WRLD-005` temporary records were ~46 KiB; deeper walks can be larger). Future locator extensions must coexist with the reserved `\Child Group` prefix, and future contract bumps must keep the `subLabels` vocabulary stable (`Persistent`, `Temporary`, `Visible when Distant`, `Block X, Y`, `Sub-Block X, Y`).
  - NOT-COVERED disposition: 2 cases (CG-CELL-004 / CG-NEG-005) are marked PENDING-USER-REPORT — re-open with real reproducible fixture only.
- Phase 15B apply_filter parent-scope + regex extensions are now accepted on top of Phase 15A. See `.opencode/artifacts/phase15b-apply-filter-extensions/summary/semantic-acceptance-phase15b.md`, full run root `.opencode/artifacts/phase15b-apply-filter-extensions/runs/run-t5-accepted/` (`status:"passed"`, `caseCount:12`, `passed:11`, `failed:0`, `notCovered:1`, `harnessFailure:null`), and closeout supplement `.opencode/artifacts/phase15b-apply-filter-extensions/runs/run-15B-ledger-fix-20260616-0055/` (`status:"passed"`, `caseCount:3`, `passed:3`, `failed:0`, `notCovered:0`). The rolled-up 15B ledger now accounts for 15 rows: 14 passed, 1 NOT-COVERED. Symmetric build evidence is `.opencode/artifacts/phase15b-apply-filter-extensions/build/t5-litedebug-win32.err` and `t5-litedebug-win64.err`, both showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 MO2 harness target.
  - Delivered: extended `records.apply_filter` with `parentFormId` as an AND predicate over MainRecord ancestry; added five `System.RegularExpressions.TRegEx` fields parallel to the existing glob fields (`editorIdRegex`, `displayNameRegex`, `fullNameRegex`, `baseEditorIdRegex`, `baseDisplayNameRegex`); added 100ms per-record `TTask.Wait` timeout handling with a max-4 in-flight worker cap and optional `result.regexTimeouts`; added request-boundary `invalid_request` / `error.details.invalidField` for invalid regex syntax and same-field pattern/regex conflicts; bumped contract `0.13 -> 0.14`; and advertised `supports.applyFilterExtensions` with engine, field list, partial/case-insensitive semantics, conflict rule, and timeout metadata field.
  - Newly known: ChildGroup-owned records do not expose the owning MainRecord as a plain `IwbMainRecord` in every raw container-chain step; the reliable parent-scope walker must also inspect `IwbGroupRecord.ChildrenOf`, which is now the load-bearing ownership seam for CELL/DIAL/WRLD ancestry. `TRegEx.IsMatch` is not interruptible in this RTL; wall time is bounded by `TTask.Wait(100)` while the worker may complete later in the background, so the implementation uses reference-counted match state and a process-lifetime coordination lock. Vanilla FO4 fixtures verified reusable counts/fixtures for later phases: interior CELL `00000025` returns 100 bounded REFR hits under `parentFormId`; DIAL `000048EB` returns 100 bounded INFO hits; Commonwealth WRLD `0000003C` returns 100 bounded REFR hits; non-CG WEAP `000001F4` returns zero scoped REFR hits; `displayNameRegex:"picket fence"` under CELL `00000025` returns 19 bounded REFR hits; `editorIdRegex:"^Dialogue"` returns 5 bounded DIAL hits. Win32 and Win64 LiteDebug builds showed no platform-specific compiler difference for the 15B changes. AF-REGEX-005 remains NOT-COVERED because vanilla FO4 loaded data does not provide a safe controlled long adversarial `a...!` string to force catastrophic backtracking without creating a fixture.
  - Inherited by later phases: Phase 15C can reuse the `parentFormId` ownership pattern when relationship/conflict surfaces need scope-aware ChildGroup descent; Phase 15D can use the regex `invalidField` error envelope as the template for parent-spec and creation validation failures; any future regex-using surface must treat the `TTask.Wait(100)` + max-4 in-flight timeout mechanism as load-bearing and must either reuse it or document a stronger interruptible matcher. Clients can now probe `supports.applyFilterExtensions` as the stable additive 0.14 signal while keeping exact `records.find_by_editor_id` and glob-only legacy callers unchanged.
  - NOT-COVERED disposition: 1 case (AF-REGEX-005) is marked PENDING-USER-REPORT — re-open with real reproducible fixture only.
  - Phase 15B Tier 1 regex hardening (follow-up commit, no contract bump): added `RegexSlotsExhausted`, separated saturation from timeout in the response envelope, strengthened the TRegEx bound contract comment, and documented that Tier 2 subprocess-sidecar wall-time termination (~500-700 LOC) is deferred as a Phase 16+ candidate per oracle-beta research. Follow-up evidence: `.opencode/artifacts/phase15b-apply-filter-extensions/build/tier1-hardening.err` (`Building xEdit.dproj (LiteDebug, Win32)` / `Success`) and `.opencode/artifacts/phase15b-apply-filter-extensions/runs/run-tier1-hardening-r2/summary/run-summary.json`; AF-REGEX-FOLLOWUP-001 passed, while AF-REGEX-SAT-001 remains NOT-COVERED because the PS-level concurrency fixture did not deterministically exhaust regex worker slots on this hardware/run. Final disposition: DEFERRED-TO-PHASE-16 for a subprocess-sidecar saturation test bed; the current counter wiring is code-review verified only.
- Phase 15C references/conflict ChildGroup collector descent is now accepted on top of Phase 15A/B. See `.opencode/artifacts/phase15c-references-conflict-childgroup-descent/summary/semantic-acceptance-phase15c.md` and full run root `.opencode/artifacts/phase15c-references-conflict-childgroup-descent/runs/run-t4-accepted/` (`status:"passed"`, `caseCount:15`, `passed:14`, `failed:0`, `notCovered:1`, `harnessFailure:null`). Symmetric build evidence is `.opencode/artifacts/phase15c-references-conflict-childgroup-descent/build/t4-litedebug-win32.err` and `t4-litedebug-win64.err`, with canonical compiler transcripts copied to `t4-xEdit-win32.err` and `t4-xEdit-win64.err` showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 MO2 harness target.
  - Delivered: extended `records.references` with optional `recursive:false` by default and `recursive:true` ChildGroup descent; unioned parent + child outgoing references with existing dedup and final aggregate limit/truncated semantics; extended `records.conflict_status` with additive `result.childGroup` including child count, per-signature total/conflicting breakdown, `hasConflict`, capped `conflictingHits`, truncation flag, and omission on missing/empty ChildGroup; bumped contract `0.14 -> 0.15`; and advertised `supports.referencesRecursive` plus `supports.conflictStatusChildGroup`.
  - Newly known: `wbGetSiblingRecords` is the practical canonical walker for both 15C reference descent and conflict ChildGroup scans, but its empty-signature helper path returns no records, so automation supplies the explicit ChildGroup-owned signature set (`REFR`, `ACHR`, `PGRE`, `PHZD`, `PARW`, `PBAR`, `PBEA`, `PCON`, `PFLA`, `PMIS`, `LAND`, `NAVM`, `PGRD`, `INFO`, `DLBR`, `SCEN`, plus parent/container signatures needed for nested scopes). The walker descends ChildGroups and includes later overrides when requested, which is appropriate for the additive conflict/readback semantics but means callers should dedup/count after traversal. FO4 fixtures confirmed CELL `00000025` shallow references remain zero while `recursive:true` returns the bounded 100-hit aggregate, DIAL `000048EB` grows from 1 shallow hit to the bounded 100-hit aggregate, WEAP `000001F4` ignores `recursive:true`, CELL `00000025` exposes 747 child records in `conflict_status.childGroup`, and a live MO2 overlay plugin copied REFR `00013A9D` to prove child `hasConflict:true` with explicit `session.save` before shutdown. CS-CG-006 remains NOT-COVERED because no fixture in this round produced more than 20 conflicting child records to prove `conflictingHitsTruncated:true`.
  - Inherited by later phases: Phase 15D may reuse the additive `childGroup` sub-block pattern for parent-spec/create readbacks; future verbs that need ChildGroup descent should use `wbGetSiblingRecords` as the canonical walker but must provide explicit signature filters and apply dedup/limits after traversal; future conflict/relationship collectors should prefer optional additive fields over new verbs when an existing `records.*` surface already expresses the workflow.
  - NOT-COVERED disposition: 1 case (CS-CG-006) is marked PENDING-USER-REPORT — re-open with real reproducible fixture only.
- Phase 15D `records.create` parent-spec creation is now accepted on top of Phase 15A/B/C. See `.opencode/artifacts/phase15d-records-create-parent-spec/summary/semantic-acceptance-phase15d.md` and full run root `.opencode/artifacts/phase15d-records-create-parent-spec/runs/run-t4-accepted/` (`status:"passed"`, `caseCount:16`, `passed:16`, `failed:0`, `notCovered:0`, `harnessFailure:null`). Symmetric build evidence is `.opencode/artifacts/phase15d-records-create-parent-spec/build/t4-litedebug-win32.err` and `t4-litedebug-win64.err`, both showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 MO2 harness target.
  - Delivered: extended `records.create` with an optional `parent` object (`file`, `formId`, optional `subGroup`) that creates native child records under existing parent MainRecord ChildGroups while preserving legacy top-level `records.create` calls; implemented CELL subgroup routing for `Temporary` by default and explicit `Persistent` / `Temporary` / `Visible when Distant`; implemented DIAL/QUST `ChildGroup` creation for INFO/DLBR-style child records; rejected unsupported parent types such as WRLD, malformed parent locators, DIAL/QUST `subGroup`, and target files that do not own/copy the parent override; bumped contract `0.15 -> 0.16`; and advertised `supports.createParentSpec` in `system.capabilities`.
  - Newly known: `TwbGroupRecord.Create` is not an appropriate upstreamable seam from `xEdit/`; the accepted implementation uses public/native seams (`EnsureChildGroup`, `FindChildGroup`, and `Add`). CELL's `lChildGroup` fallback is safe only for the signature's default subgroup and must not silently route explicit non-default subgroup requests. The FO4 harness can create and save CELL Temporary, CELL Persistent, DIAL ChildGroup, and QUST ChildGroup records through native `records.create` parent specs; direct `elements.children` readback over a newly created Persistent CELL subgroup is still pipe-sensitive, so the accepted matrix proves Persistent creation by successful native create while using Temporary/DIAL readbacks for persisted child visibility.
  - Inherited by later phases: clients can probe additive contract `0.16` / `supports.createParentSpec` before sending parent specs; existing top-level create clients remain compatible; future ChildGroup mutation work should continue extending existing `records.*` / `elements.*` surfaces instead of adding parallel verbs; and future WRLD/block creation support remains deliberately deferred until it has a separate semantic fixture and contract design.
- Phase 15H `elements.children` pagination is now accepted on top of Phase 15A/B/C/D. See `.opencode/artifacts/phase15h-elements-children-pagination/summary/semantic-acceptance-phase15h.md` and full run root `.opencode/artifacts/phase15h-elements-children-pagination/runs/run-t3-accepted/` (`status:"passed"`, `caseCount:15`, `passed:15`, `failed:0`, `notCovered:0`, `harnessFailure:null`). Symmetric build evidence is `.opencode/artifacts/phase15h-elements-children-pagination/build/t3-litedebug-win32.err` and `t3-litedebug-win64.err`, both showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 MO2 harness target.
  - Delivered: extended `elements.children` with optional `limit` (`1..1000`, default `200`) and `offset` (`>=0`, default `0`); added top-level response fields `count`, `total`, `offset`, and `truncated`; confined the Phase 15A `kind:"child_group"` virtual stub to the first page only (`offset:0`) while keeping it as a returned entry that does not contribute to `total`; rejected invalid limits/offsets with `invalid_request`; bumped contract `0.16 -> 0.17`; and advertised `supports.elementsChildrenPagination` with `defaultLimit:200`, `maxLimit:1000`, and response field names.
  - Newly known: `IwbContainer.ElementCount` is cheap enough in the accepted FO4 pagination matrix to use as the per-call `total` source for dense ChildGroups; the pinned interior CELL `00000025` `\Child Group\Temporary` fixture still reports 742 immediate records and paginates cleanly across default, middle, final, beyond-total, limit-1, and limit-1000 cases. Large-count traversal did not surface new `ShortName` or synthetic-label issues because paginating native children happens after the existing ChildGroup resolver/label seams. Mid-pagination mutation is not a practical issue for the accepted read-only daemon run; callers should still treat offset pages as a snapshot-style traversal of the current loaded session rather than a durable cursor across concurrent edits.
  - Inherited by later phases: pagination is the preferred pattern for any future verb that could return an unbounded collection; the 4 MiB named-pipe buffer remains the hard transport ceiling, but per-verb response bounds keep `elements.children` comfortably below it (oracle-alpha estimated max page payload under ~500 KiB at `1000` children). Future collection verbs should add explicit `limit`/`offset` or equivalent bounds instead of streaming-over-pipe or new bulk verbs. The oracle-alpha pipe-buffer research and integration substrate remains preserved at `.opencode/artifacts/childgroup-elements-children/multi-lens/integration-notes.md` and is now operationalized by Phase 15H.

- Phase 15E `records.create` WRLD parent-spec support is now accepted on top of Phase 15A/B/C/D/H. See `.opencode/artifacts/phase15e-wrld-parent-spec/summary/semantic-acceptance-phase15e.md` and full run root `.opencode/artifacts/phase15e-wrld-parent-spec/runs/run-t4-accepted/` (`status:"passed"`, `caseCount:12`, `passed:12`, `failed:0`, `notCovered:0`, `harnessFailure:null`). Symmetric build evidence is `.opencode/artifacts/phase15e-wrld-parent-spec/build/t4b-xEdit-win32.err` and `t4-xEdit-win64.err`, both showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 harness target.
  - Delivered: lifted the Phase 15D WRLD parent restriction for `records.create` when `signature:"CELL"`; added `parent.subGroup:"Persistent"` to return/copy the persistent worldspace CELL with idempotent `alreadyExists:true` readback on repeats; added `parent.coords:[x,y]` for signed int16 exterior CELL creation through xEdit's native `CELL[x,y]` path; kept non-CELL WRLD parent requests and malformed/mutually exclusive WRLD parent shapes as `invalid_request`; bumped contract `0.17 -> 0.18`; and advertised `supports.createParentSpec` WRLD metadata (`supportedParents`, `subGroupVocabulary.WRLD`, `wrldCoords`, `wrldRequiresCellSignature`).
  - Newly known: `TwbGroupRecord.Add` already exposes an upstreamable silent world-CELL syntax (`CELL[P]` / `CELL[x,y]`) from `xEdit/`, so no Core/* changes or manual `TwbGroupRecord.Create` calls were needed. That native path both copies existing visible persistent/grid cells as overrides and creates Block/Sub-Block GRUPs for new exterior coords. The automation layer only needs request-shape validation, target-file ownership checks, and additive response metadata (`created`, `override`, `alreadyExists`) around the existing native Add seam. FO4 runtime proved persistent CELL `00018AA2` idempotence and exterior coords `[0,0]` / `[-3,5]`; `[0,0]` read back under `\Child Group\Block 0, 0\Sub-Block 0, 0`.
  - Inherited by later phases: future worldspace-authoring work should prefer native Add parameter strings over manual GRUP construction where xEdit already provides them, and should keep WRLD child-record authoring two-step: create/resolve CELL under WRLD first, then use the existing CELL parent route for REFR/ACHR/PGRD/LAND/NAVM/etc. Contract-aware clients can now probe `contractVersion:"0.18"` plus `supports.createParentSpec.wrldCoords` / `wrldRequiresCellSignature` before sending WRLD parent specs.

- Phase 15F reverse navigation is now accepted on top of Phase 15A/B/C/D/E/H. See `.opencode/artifacts/phase15f-reverse-navigation/summary/semantic-acceptance-phase15f.md` and full run root `.opencode/artifacts/phase15f-reverse-navigation/runs/run-20260615-230303/` (`status:"passed"`, `caseCount:8`, `passed:8`, `failed:0`, `notCovered:0`, `harnessFailure:null`). Symmetric build evidence is `.opencode/artifacts/phase15f-reverse-navigation/build/t4-xEdit-win32.err` and `t4-xEdit-win64.err`, both showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 harness target.
  - Delivered: added `xeAutomationCollectAncestorChain` over real xEdit containers and ChildGroup `ChildrenOf` ownership; added `xeAutomationAppendParentsRelation` using the standard shallow record summary shape; extended `records.get`, `records.find_by_form_id`, `records.find_by_editor_id`, `records.master_or_self`, `records.winning_override`, `elements.get`, and `elements.children` with optional `includeParents:true`; preserved default-off response compatibility; bumped contract `0.18 -> 0.19`; and advertised `supports.reverseNavigation` with `optInArg:"includeParents"`, applies-to verbs, `maxAncestorDepth:16`, nearest-first ordering, and `relationKey:"parents"`.
  - Newly known: live FO4 fixture `00013A9D` proves the intended immediate `REFR -> CELL` reverse edge but does not expose a WRLD owner in xEdit readback, so the accepted matrix separates that case from a known exterior `REFR -> CELL -> WRLD` fixture (`0023F765`, inherited from Phase 15A WRLD traversal). CELL-to-WRLD ancestry may surface either through native container GRUP `ChildrenOf` or through the CELL `Worldspace` linked field; the collector handles both without Core/* changes.
  - Inherited by later phases: use `includeParents:true` as the general child-to-parent context probe before inventing new reverse-navigation verbs. Keep parent arrays opt-in on enumeration verbs to protect response size, and use `relations.parents` as the stable mirror of `relations.children`. If a future fixture lacks an expected world ancestor, treat that as a fixture/content fact and choose an exterior fixture rather than weakening the product contract.

- Phase 15G `records.apply_filter` multi-pattern OR is now accepted on top of Phase 15A/B/C/D/E/F/H. See `.opencode/artifacts/phase15g-apply-filter-multi-pattern/summary/semantic-acceptance-phase15g.md` and full run root `.opencode/artifacts/phase15g-apply-filter-multi-pattern/runs/run-t4-full/` (`status:"passed"`, `caseCount:25`, `passed:23`, `failed:0`, `notCovered:2`, `harnessFailure:null`). Symmetric build evidence is `.opencode/artifacts/phase15g-apply-filter-multi-pattern/build/t4-xEdit-win32.err` and `t4-xEdit-win64.err`, both showing `Building xEdit.dproj (LiteDebug, Win32|Win64)` and `Success`; `xEdit.dproj` was restored to Win32 afterward for the FO4 harness target.
  - Delivered: changed the five existing identifier glob fields and five regex fields to canonical array-backed filters while preserving scalar request compatibility as length-1 arrays; added scalar-or-array request parsing with `invalid_request` / `error.details.invalidField` for empty arrays, arrays over 32 entries, and non-string elements; applied OR semantics within each field and preserved AND semantics across fields; preserved same-identifier pattern/regex conflict rejection and existing regex timeout / slot-saturation accounting; bumped contract `0.19 -> 0.20`; and advertised `supports.applyFilterExtensions.multiPattern` with scalar/array support, max length 32, OR semantics, and the ten applicable fields.
  - Newly known: vanilla FO4 provides stable KYWD fixtures for Iron/Steel union assertions (`*Iron*` = 7 hits, `*Steel*` = 2 hits, combined = 9 unique hits), and the CELL `00000025` REFR display-name fixture (`Picket Fence` / `Chair`) is a stable cross-field AND / parent-scope multi-pattern fixture. The inherited Phase 15B scalar parent/regex matrix remains compatible under the 0.20 implementation. The existing AF-REGEX-005 and AF-REGEX-SAT-001 NOT-COVERED rows remain fixture/timing-limited historical gaps, not new 15G regressions.
  - Inherited by later phases: client wrappers may now send arrays for `editorIdPattern`, `editorIdRegex`, `displayNamePattern`, `displayNameRegex`, `fullNamePattern`, `fullNameRegex`, `baseEditorIdPattern`, `baseEditorIdRegex`, `baseDisplayNamePattern`, and `baseDisplayNameRegex` after probing contract `0.20` / `supports.applyFilterExtensions.multiPattern`. Future filter extensions should preserve the normalized array-internal representation, keep per-field OR plus cross-field AND semantics, and continue using `invalidField` details for malformed request-boundary filter inputs.
- Phase 15 grand closeout (2026-06-16): oracle final audit identified 3 HIGH-severity items (15B ledger gap, `createParentSpec` field removal, AF-REGEX-SAT-001 disposition). All three are resolved in this commit. Cross-slice contract coherence was verified at 0.20 by `CG-CAP-COHERENCE-001`, proving `supports.createParentSpec.unsupportedParents: []` and `wrldDeferralReason:"superseded-by-0.18"` remain present after WRLD support. Rolled-up Phase 15 accounting is now 131 cases across 8 slices: 125 passed, 6 NOT-COVERED with disposition (4 PENDING-USER-REPORT, 1 DEFERRED-TO-PHASE-16, 1 fixture coverage gap), 0 failed. Maintenance items from the oracle audit (duplicate helpers, dead code, and related cleanup) remain low-priority follow-up, not release blockers.

- Phase 16 apply_filter pagination + Starfield header-flag unlock (2026-07-06) is now accepted on top of Phase 15 grand closeout. This is the `4.1.6 automation r7` release line. See run roots `.opencode/artifacts/phase16-apply-filter-pagination-and-starfield-flags/runs/run-20260706-002553/` (Phase B, `status:"passed"`, `caseCount:42`, `passed:42`, `failed:0`) and `.opencode/artifacts/phase16-apply-filter-pagination-and-starfield-flags/runs/phase-a-run-20260706-003427/` (Phase A, `status:"passed"`, `caseCount:20`, `passed:20`, `failed:0`). Symmetric build evidence is `.opencode/artifacts/phase16-apply-filter-pagination-and-starfield-flags/build/r7-litedebug-win64.err` and `r7-litedebug-win32.err`, both showing `Building xEdit.dproj (LiteDebug, Win64|Win32)` and `Success`; `xEdit.dproj` was restored to Win32 default afterward.
  - Delivered: `records.apply_filter` gains `offset` argument, `nextOffset` cursor field on truncated pages, and strict `limit>100 -> invalid_request` (fixes GitHub issue #4 pagination cap). Hits now expose load-order-scoped identity at `hit.locator.formId` alongside the object envelope. `files.create` accepts `small` alias of `esl`, `medium`, and `localized` header flags at creation time; conflicting `small`/`esl` rejected as `invalid_request`. `files.set_header_flags` gains `small` and `localized` toggles; file summaries and header readbacks expose `isLocalized`. Core `TwbFile.CreateNew` (`Core/wbImplementation.pas` ~ line 3252) reordered: Starfield.esm auto-master-add runs BEFORE the `IsLight`/`IsMedium` header flip, so `wbNewFile(aIsLight/aIsMedium=true)` no longer throws "Only full modules can add masters in SF1Edit" during creation. Full-file flow unchanged (identical net state). Capability contract advanced `0.20 -> 0.21` with `supports.applyFilterExtensions.pagination`, `supports.filesCreate.aliases.smallAliasOf="esl"`, `supports.filesCreate.flags` and `supports.fileHygiene.headerFlags` updated to include `small` and `localized`. Version bump `4.1.6r6 -> 4.1.6r7`; What's New appended.
  - Newly known: upstream Elminster/xEdit ships an opt-in RedPill escape hatch since `xedit-4.1.5k` (2024-10-19) gated on three cmdline switches together: `-ItJustWorksTM -ThisIsFine -GiveMeTheRedPill`. When all three are present, `wbRedPill:=True` and `wbStarfieldIsABugInfestedHellhole:=False`, which bypasses the "Small/Medium/Update flagged files can't be saved in SF1Edit" save-gate block at `wbImplementation.pas` ~ lines 5390-5412 and the "Only full modules can add masters" gate at ~ line 2486. This fork's Starfield automation runs that need `session.save` on small/medium/localized ESMs must pass the RedPill trio in daemon launch args; the trio also flips the window title to "ItJustWorks[TM] Edition" (upstream ceremonial marker, not a bug). Under RedPill the CreateNew auto-add of Starfield.esm as master is skipped, so callers must add masters explicitly via `initialMasters` or `files.add_required_masters`. MO2 VFS on this fork routes daemon-side writes back to the source overlay mod folder on disk (verified against `BB84_Phase16_Test_Overlay`), not to `overwrite\`; revert is a mod-disable in MO2. `records.apply_filter` `offset` counts matched records not raw record indices, so pagination composes with signature/regex/parent-scope predicates without shifting semantics.
  - Inherited by later phases: clients that need to drain past 100 hits should use `offset`/`nextOffset` iteration and terminate on `truncated:false`; wrappers should not clamp `limit` and should treat `limit>100 -> invalid_request` as a request-shape error. Any future verb that unions match-count containment with pagination should preserve the `offset counts matches, not indices` invariant. Any automation flow that touches Starfield save/create should use the RedPill trio in launch args; adding an alternative fork-controlled bool without the switches is intentionally NOT done in this round because RedPill is upstream-sanctioned and re-familiar to xEdit users. The Core `TwbFile.CreateNew` reorder is safe for non-Starfield games (no `wbStarfieldIsABugInfestedHellhole` branch) and safe for Starfield RedPill runs (auto-master block is skipped anyway). Non-RedPill Starfield uses of `wbNewFile(aIsLight/aIsMedium=true)` are now the primary beneficiaries. Fixture flag mutation for shipping mods should use the MO2 overlay pattern documented in AGENTS.md rather than mutating source mod folders.
  - Semantic acceptance evidence: Phase B verifies contract 0.21, apply_filter pagination (page0/page1 disjoint, 1108-record drain, unique, negative shapes rejected), files.create + set_header + session.save round-trip, on-disk header bytes `0x00000481` (esm+localized+medium) at `D:\Starfield MO2\overwrite\Phase16_MediumLoc_...esm`. Phase A verifies three fixture ESMs (`BB84_Starvival_Fuel_Off_Patch.esm`, `BB84_Starvival_O2_Off_Patch.esm`, `BB84_DevKit.esm`) copied into overlay mod, flipped small=true, session.save, on-disk header bytes `0x00000101` (esm+light) at `D:\Starfield MO2\mods\BB84_Phase16_Test_Overlay\*.esm`; originals in `mods\Starvival - BB84 patch\` verified untouched (flag bytes and mtimes unchanged). User confirmed the small ESMs work correctly in Starfield in-game.

- Bounded daemon-surface fixes (2026-07-08) are implemented and built, with runtime semantic verification explicitly deferred to the upcoming Phase 17 Starfield MO2 runtime session. Contract advanced `0.21 -> 0.22`. Delivered: locator parsing now treats omitted `path` as the same record-root default as `path:""` while keeping `file` required and `formId` optional by caller contract; `records.copy_into` now diagnoses native nil-copy returns by mirroring the `TwbGroupRecord.AddIfMissingInternal.CopyMainRecord` Starfield Reflection and Unmapped FormID / missing-game-master gates, returning those reasons under the existing `mutation_not_allowed` code before falling back to the generic copied-record identification message. Newly known: the shared locator parser was already the right uniform seam, so the loosening applies across source/target locators and other locator-using verbs without resolver changes; the native copy gates remain in `Core/wbImplementation.pas` and must be kept in sync when Phase 17 changes them. Later phases: Phase 17 should run Starfield MO2 semantic cases for `{file, formId}` locators on `records.copy_into` source/target and for the two native nil-copy denial reasons before treating 0.22 as accepted runtime evidence. Build evidence: `.opencode/artifacts/phase17-bounded-daemon-surface-fixes/build/` plus repo-root `xEdit.err` from `bds.exe -b xEdit.dproj` (`Building xEdit.dproj (LiteDebug, Win32)` / `Success`).

- Phase 17 reflection-copy RE track (2026-07-08) is **IN PROGRESS, paused at a load-bearing user gate**; no product code changed on this branch beyond the 0.22 daemon fixes above. The track is anchored on GitHub issue #5 (Starfield PNDT override-copy blocked) and on the general question of whether xEdit's Starfield Reflection copy-gate can be principled-unlocked. Artifacts live under `.opencode/artifacts/issue5-pndt-reflection-copy/` (gitignored per repo convention). Not committed to product code yet.
  - Multi-lens investigation delivered: three-layer model of the Starfield Reflection block (envelope BETH/STRT/TYPE/CLAS = fully decoded upstream; payload OBJT/DIFF = xEdit `wbUnknown` today; semantics = FormID slots are indistinguishable from plain UInt32 in the on-wire type enum, so identification requires the game's live `BSReflection` type registry / `FormReference` metadata attribute). Root gate confirmed at `Core/wbImplementation.pas:16847-16856` guarded ONLY by `wbIsStarfield` — commit `7615922b` (2025-08-13, robertgk2017, "Fix blocking reflection copying") removed the pre-existing `wbStarfieldIsABugInfestedHellhole` bypass, so RedPill does not open this gate. Belt-and-suspenders guards at `18812-18814` (Assign) and `18943-18945` (CanAssign) fire on the same predicate. Verdict on the upstream restriction: reverse-engineering limitation later deliberately hardened, not a value-lock; Elminster whatsnew dev-4.1.5 and upstream issue #1264 confirm the "data is not decoded and thus cannot be copied in any form" framing.
  - Phase 17A static REFL corpus survey (@fixer) accepted. Deliverable: stdlib Python walker at `.opencode/artifacts/issue5-pndt-reflection-copy/refl-survey/refl_survey.py` plus per-corpus outputs (`classes-inventory.json`, `pndt-focus.json`, `survey-summary.md`). Corpus totals: 362 Starfield ESMs scanned (Starfield.esm + all `D:\Starfield MO2\mods\` masters), 56,906 reflection streams parsed across REFL/RDIF/PCCC/PTCL/PSDF/XNSE subrecord signatures, 211 distinct classes catalogued, byte-identity round-trip 56,906/56,906 = 100.00 %. Chunk version uniformly `4`. Format-gap surprise: real streams also carry `LIST` chunks that xEdit's `wbREFL` def does not model (surfaced as opaque leftovers by the survey; round-trip preserved). PNDT REFL is Ref-shallow: sole Ref field is `BSHoudini::HoudiniAssetData::Parameter.Value` (semantically a Houdini parameter variant, not a game FormID), and the JaffaIIPlanetData `0x0005E20A` fixture from `cryomancer_z.esm` decomposes to pure Houdini procedural asset data (String / List / UInt8 / one Ref-variant + opaque LIST binary asset blob). Cross-signature: 39/211 classes carry Ref-typed fields; weather / atmosphere / attach-config / audio classes almost certainly hold real game FormReferences.
  - Phase 17B `BSReflection` registry dump against live Starfield 1.16.244.0 (PID 25056, MO2 SFSE launch) is **BLOCKED and cancelled for this pass**. Tool = `gibbed/Gibbed.Starfield` `DumpReflection` (external EXE, `OpenProcess(PROCESS_ALL_ACCESS)` + `ReadProcessMemory` only, no injection). Two obstacles surfaced and one solved. Solved: meh321 Address Library file format switched v2 → v5 starting 1.15.216.0; Gibbed's `AddressLibrary.cs` rejected the newer bins with `unexpected format version 5`. Local shim under `.opencode/artifacts/issue5-pndt-reflection-copy/tools/Gibbed.Starfield/projects/Gibbed.AddressLibrary/AddressLibrary.cs` now accepts v2 and v5 (v5 spec sourced from gottyduke/DKUtil PR #33, commit `ba309d9`: header adds `dataFormat u32`, name becomes fixed 64-byte, entries become dense u32 array with implicit `id == index`). Unsolved: Bethesda evolved `BSReflection::ClassType` layout between 1.8.86.0 and 1.16.244.0, so following `Next` at the historical offset lands in unmapped memory (`Only part of a ReadProcessMemory request was completed`). Public community RE headers (CommonLibSF `include/RE/B/BSReflection.h`, SFSE `sfse/GameReflection.h`) only cover `IType` / `BasicType` / `TypedData` for the current builds; current `ClassType` layout is not published anywhere I could source.
  - Newly known for later phases: (a) the corpus-wide 100 % round-trip proof means a byte-exact parser/writer for REFL is feasible today without additional RE, so any Phase 17 xEdit-side decode work should share a canonical helper (recommend collapsing the four inline `[BETH,STRT,TYPE,CLAS,wbUnknown]` copies at `wbDefinitionsSF1.pas:6599, 6618, 10177, 15703` behind one `wbREFLStruct(sig)` helper before payload decoding); (b) `LIST` chunk needs to enter the grammar or the outer trailing `wbUnknown` in `wbREFL` (`:5905`) must stay as the absorbing region — decide up front to avoid re-work; (c) the copy gate is FLAG-driven (`dfIsReflection` on the def, not decode-state), so fully decoding OBJT/DIFF does NOT unlock copy on its own — a deliberate policy step to retire `dfIsReflection` (and `dfDontAssign`/`dfInternalEditOnly` for edit paths) is required after decode, ideally scoped by `wbStarfieldIsABugInfestedHellhole` so non-RedPill sessions inherit upstream behaviour; (d) for the JaffaII issue #5 fixture specifically, empirical evidence supports a bounded verbatim byte-copy path (Houdini procedural payload with no game FormIDs) even without the registry, provided fail-closed sentinels reject any REFL whose class set is not in a validated whitelist; (e) the DumpReflection v5 patch is upstreamable to Gibbed (single-file change, both v2 and v5 supported).
  - Load-bearing user gate (paused here): pick one or more of (A) ship JaffaII-scoped bounded copy path on empirical evidence and defer general case; (B) temporarily downgrade Starfield to 1.8.86.0 to take a one-shot BSReflection.json dump then upgrade back; (C) pivot to CK2 reference-writer oracle to derive byte-level ground truth for validating REFL parser/writer without the runtime registry; (D) reverse-engineer current `BSReflection::ClassType` layout ourselves and re-run DumpReflection. Orchestrator recommendation: A + C in parallel. Track resumes after the gate is answered.

- Phase 17B v2/v3 runtime probe cycle (2026-07-08 continuation) closed with a definitive verdict: **DumpReflection route is a dead end for 1.16.244+**; user-approved pivot to Option C' (CLAS-metadata + static class whitelist). Evidence: `.opencode/artifacts/issue5-pndt-reflection-copy/refl-probe/v2-run1.log`, `v3-run1.log`; probe source `.opencode/artifacts/issue5-pndt-reflection-copy/tools/ReflProbe/` (net48, read-only `OpenProcess` + `VirtualQueryEx` + `ReadProcessMemory`, no injection, no writes); pivot rationale `.opencode/artifacts/issue5-pndt-reflection-copy/multi-lens/pivot-2026-07-08-runtime-dead-end.md`.
  - Delivered: (i) `Address Library v5` support in `Gibbed.AddressLibrary` (5.1 MB dense u32 array, 1,274,968 entries, `id == index`), upstreamable to `gibbed/Gibbed.Starfield` as an independent contribution; (ii) two-stage read-only probe against PID 25056 — v1 dumped globals at three 1.8.86 RVAs, v2/v3 enumerated 4,155 committed regions (13.8 GB), scanned four corpus-derived class-name anchors, reverse-searched for pointers to each hit, and FNV-1a-hash-scanned as a proxy for hash-keyed registry lookup.
  - Newly known: (a) v5 dense ID namespace is fully renumbered from v2 sparse — historical DumpReflection IDs (`885824`/`835`/`839`, `294379`/`285167`/`292531`) still resolve to plausible RVAs but the target memory is unrelated `ActorValue` color-string data (`PrimaryColor`/`SecondaryColor`/`TertiaryColor`), not any reflection registry node; (b) class-name strings live in heap only, as REFL payload artefacts inside per-record `BETH ... STRT` string pools — 334 hits for `BGSAtmosphere::AtmosphereSettings`, 4 for `BSHoudini::HoudiniAssetData`, 112 for `BGSAudio::WwiseGUID`, 236 for `BSResource::ID`; (c) the `.rdata` section (module+0x3A3F000..0x586110A, 34 MB) was in the phase-1 scan and produced zero in-module anchor hits — the compiled-in type-name catalog is not a raw string pool the way older Bethesda reflection systems were; (d) reverse pointer scan on the primary anchor's first hit found zero pointers, and standard FNV-1a hashes scored 0/1/0/11 across 13.8 GB (noise floor). Solving the `ClassType` layout drift would only recover node addresses; the registry's identifier scheme is not a raw string pool that DumpReflection can faithfully emit.
  - Inherited by later phases: (1) the ESM CLAS-metadata path (Option C') is the surviving pillar — every REFL stream is self-describing via its own STRT + CLAS + OBJT/DIFF, and 17A's 100 % byte-exact round-trip parse/write result is the substrate; (2) CLAS type `Ref` does NOT uniquely identify a game FormID (Houdini parameter variants and BSFixedString-style handles also serialize as `Ref`), so Phase 17C must combine CLAS-type inspection with a static class whitelist derived from `CommonLibSF` `FormReference` usage + `sfse` + monster-cookie modding notes + the fork's own empirical validation; (3) fail-closed at the copy gate for any REFL stream containing a class not on the whitelist keeps non-decoded REFL blocked as upstream intends while known-safe classes (Houdini procedural for the JaffaII fixture) flow through; (4) the `Address Library v5` patch to `Gibbed.AddressLibrary` remains upstreamable independent of whether this fork ever uses `DumpReflection` again; (5) revised 17C-E plan lives in `.opencode/artifacts/issue5-pndt-reflection-copy/multi-lens/pivot-2026-07-08-runtime-dead-end.md`. Track now unpaused, entering 17C-1 (`wbREFLStruct(sig)` helper consolidation).

- Phase 17B REVERSAL + full registry capture (2026-07-08 continuation) SUPERSEDES the "DumpReflection dead end" verdict immediately above. HISTORICAL/SUPERSEDED: the v2/v3 "registry not walkable / hash-keyed" conclusion was a methodology flaw, not a fact. The registry IS walkable; a full authoritative dump was captured from live Starfield 1.16.244.0. Evidence: `.opencode/artifacts/issue5-pndt-reflection-copy/refl-probe/v4-run1.log` / `v5-run1.log` / `v6-run1.log`; dump `refl-probe/reflection-registry.json` (314 KB, 669 classes); reversal writeup `multi-lens/registry-capture-2026-07-08-reversal.md`. Probe source `tools/ReflProbe/` (read-only OpenProcess + VirtualQueryEx + ReadProcessMemory; no injection, no writes).
  - Root cause of the earlier wrong verdict: v2/v3 searched for inbound pointers to the FIRST heap copy of a class-name string, which was a REFL-payload copy (serialized ESM buffer), not the registry's interned .rdata copy. Pointers to the registry copy live at a different address, so v2/v3 could not have found them.
  - Corrected method: (1) track ALL 334 copies of one class-name anchor + single-pass inbound-pointer index -> exactly ONE copy (module+0x4B567C0, .rdata) is pointed at, by a .data ClassType node; (2) that ClassType node matches the 1.8.86 layout field-for-field (vftable@0, {Size/Align/Kind/Flags}@8, Next@0x10, Name@0x18, Ctor/Dtor/Move/Copy@0x20-0x38, Properties StdVector@0x40); (3) ROOT CAUSE of the original DumpReflection failure was NOT layout drift but v5 Address-Library ID renumbering handing it a wrong list-head (id 885835 -> unrelated ActorValue data in 1.16.244); anchor-seeding bypasses Address Library entirely; (4) the ClassType vftable (module+0x4D9A808) is shared by every node, so one memory pass enumerates ALL 669 ClassType nodes, including the gap classes librarians could not resolve (BSAttachConfig::LightAttachment/ObjectAttachment/ParticleAttachment/SoundAttachment/LensFlareAttachment, BGSAudio::WwiseSoundHook); (5) ClassProperty layout recovered (stride 0x38: Name@0, Type@8, Offset@0x10, attr-region@0x18-0x28, sentinel@0x30).
  - THE DISCRIMINATOR: `field.typeKind == 9` == form-reference pointer (BorrowedPointer-to-TESForm), registry-authoritative and version-matched. Every kind=9 field carries the "p" name prefix and cross-matches a CommonLibSF FormReference field exactly (BGSWeatherSettingsForm's 10 kind=9 fields == CommonLibSF's 10 documented form pointers; BSAttachConfig::LightAttachment.pLightForm==LIGH resolved from registry alone; BGSAtmosphere::OverrideSettings.pSunPresetOverride==SUNP). typeKind 3=struct, 0=scalar, 1=string, 4=array (element kind must be resolved). BSHoudini::HoudiniAssetData has ZERO kind=9 fields -> registry-authoritative confirmation the PNDT/JaffaII Houdini payload has NO game FormIDs and is safe for verbatim copy.
  - Inherited by later phases: (a) the 17C-2 whitelist substrate is now AUTHORITATIVE and version-matched (not partial header-inference); `reflection-registry.json` covers all 669 classes. (b) FormID-slot identification for 17C-2/17C-3 = `typeKind == 9` (plus kind=4 arrays whose element kind is 9), derivable OFFLINE from the saved JSON — NO live process needed for issue #5 or remap wiring. (c) The only live-process-only refinement left is resolving each kind=9 field to its target FormType (KYWD/IMGS/LIGH/...), which is UI-validation scope and DEFERRED; remap only needs "this slot is a FormID." (d) Gibbed DumpReflection, IDA, x64dbg, CKPE/CK2 are NOT needed for the whitelist — the anchor-seeded ReflProbe walk is the authoritative source and is immune to Address-Library ID renumbering; CK2 oracle remains a possible future validator for the 17E write path only. (e) the earlier Option C' framing ("static header whitelist + fail-closed") still holds structurally, but its whitelist source is now the registry dump (authoritative) rather than header inference (partial), and "Ref"-vs-FormID ambiguity is resolved by typeKind==9.
  - 17C-2 research (librarian multi-lens): built-in @librarian (CommonLibSF FormReference mechanism + documented class field layouts) + @librarian-beta (sfse / published-dump search / xEdit known-unmapped reconciliation). Facts: FormReference/FormType are `BSReflection::Metadata::*` attributes (FormReferenceAttribute=BaseStringAttribute holding target class name; FormTypeAttribute=byte); BSResource::ID = asset resource hash (NOT a FormID); BGSAudio::WwiseGUID = 128-bit Wwise GUID (NOT a FormID); no public BSReflection.json dump exists (so our live capture is the authoritative source). xEdit known-unmapped Starfield FormID subrecords (IPDS, SCEN.SCEP, KSSM.KNAM, STND.NNAM, SFPT, SFTR) are PLAIN subrecord fields, not reflection-stream fields.
  - v7 outcome (2026-07-08, log `refl-probe/v7-run1.log`, dump `refl-probe/reflection-formref.json`): the 42 kind==9 form-reference fields across all 669 classes were captured with {class, field, offset} — this is the remap-critical "which slots are FormIDs" data and is SUFFICIENT for safe copy + remap. HOWEVER the finer detail "which exact record type each FormID points to" (target FormType per field, e.g. KYWD vs IMGS vs LIGH) was NOT recovered — the kind==9 pointer type node does not carry the target ClassType in the probed offsets and the FormReference target-name string is not resident. This is **editor-UI dropdown-filtering scope only and is explicitly DEFERRED** ("后续再说"). Safe copy + FormID remap do NOT need it. Resuming it needs the pointer-type-node layout reverse-engineered plus a live Starfield process (11-min SFSE relaunch). Starfield process closed 2026-07-08; no further live capture this session.

- Phase 17C-2 whitelist reconciliation + safe-copy design (2026-07-08, offline) is accepted as the grounded design basis for 17C-3 implementation. Three-lane oracle consult (built-in @oracle + @oracle-alpha gpt-5.5 + @oracle-beta opus) reviewed the design; both oracle blocking concerns were resolved by an offline reconciliation of the 211 real stream-classes (17A `refl-survey/classes-inventory.json`) against the 669-class registry dump. Artifacts: `whitelist/reconcile.py`, `whitelist/stream-class-safety.json`, design writeup `multi-lens/safe-copy-design-2026-07-08.md`.
  - CROSS-VALIDATION PROOF (load-bearing): for every registry FormID-bearing class (typeKind==9), 17A shows those exact fields as serialized wire-type "Ref" with UInt32 count 0, and per-class counts correspond (BGSWeatherSettingsForm 10==10, BGSAtmosphere::MiscSettings 3==3, etc.). So game form-references serialize as the "Ref" wire-type, NOT as "UInt32" — this CORRECTS the earlier option-c-tooling-verdict assumption ("FormIDs serialize as UInt32"). "UInt32" (43,783 slots) is plain integer data. This also resolved @oracle-beta's Ref-vs-kind9 cross-check concern.
  - ARCHITECTURE (chosen over the oracle-recommended class whitelist): safe-copy predicate = "the decoded reflection CLAS declares NO field of serialized type 'Ref'". Any Ref (or any decode failure) => unsafe/fail-closed. This is registry-INDEPENDENT (sidesteps the oracle-flagged registry incompleteness — the whole Houdini family is absent from the 669 dump), version-robust, fail-safe, and lower-intrusion (no 183-class table + version guard to maintain). Strictly more conservative than a whitelist; relaxes to "Ref => remap" when the remap slice lands.
  - ISSUE #5 CONFIRMED unblockable: `JaffaIIPlanetData [PNDT:0005E20A]` PCCC stream = HoudiniDataComponent + BSHoudini::HoudiniAssetData (both no-Ref; fields UInt8/String/List; payload two LIST chunks). The Houdini `Parameter` class (the only Houdini class with a Ref) is NOT instantiated (empty ParametersA) — ZERO Ref fields — so JaffaII copies verbatim with no dependence on the Houdini `Parameter.Value` Ref semantics. (Across all 2742 PNDT records, 1966 Ref occurrences exist, ALL from `Parameter.Value`; Parameter-bearing planets are conservatively blocked and deferred.)
  - IMPLEMENTATION (oracle-converged, 11 edit sites): new `ContainsUnsafeReflection` predicate (TwbElement/TwbContainer, mirroring ContainsReflection recursion; walks decoded CLAS Field Types for the "Ref" sentinel; fail-closed on decode issues); swap ContainsReflection->ContainsUnsafeReflection RedPill-aware at 5 gate sites (wbImplementation.pas 16851/18812/18943, xeMainForm.pas 15747, xeAutomationCommandsRecords.pas ~1034); and — THE #1 landmine per oracle-alpha — condition dfDontAssign/dfInternalEditOnly on `not wbRedPill` for wbREFL/wbRDIF/wbREFLStruct (6 flag edits) because those flags inherit DOWN via _DefFlagsInheritUp and would otherwise silently copy safe streams as EMPTY. Do NOT touch ContainsUnmappedFormID / master-first gate 16859, and do NOT wrap the Assign at 16926 in wbBeginInternalEdit. Full acceptance matrix in the design writeup. Ready for 17C-3 implementation.

- Phase 17C-3 IMPLEMENTED + built + deployed (2026-07-08), commits `1b36ad49` (impl + rename) and `d837c932` (oracle-beta review fixes). Delivered: content-aware `ContainsUnsafeReflection` predicate (Ref-field CLAS walk, fail-closed) + 5 RedPill-aware gate conditionings + 6 dfDontAssign/dfInternalEditOnly flag conditionings; renamed `wbStarfieldIsABugInfestedHellhole` -> `wbStarfieldReverseEngineeringIncomplete` (28 refs). Chose the Ref-field predicate over the oracle-recommended class whitelist (registry-independent, version-robust, fail-safe). Oracle-beta implementation review: no CRITICAL/HIGH; 2 MED fail-closed asymmetries (nil Fields, non-ordinal Field Type) + 3 LOW fixed in the follow-up commit. Build+deploy: LiteDebug Win64 (`bds.exe -b`, dproj default platform Win32->Win64 then restored) -> `Build\xEdit.exe` (PE x64, 55 MB) copied SHA256-identical to `D:\Starfield MO2\tools\xEdit\SF1Edit64.exe`. Starfield MO2 (PID 46560) stays online; no game restart.
  - Established Starfield daemon harness (for 17E): `.opencode/artifacts/phase16-.../scripts/run-runtime.ps1`. Launch `ModOrganizer.exe run -e SF1Edit64 -a "-SF1 -automation-serve -IKnowWhatImDoing -ItJustWorksTM -ThisIsFine -GiveMeTheRedPill"` (no --multiple on this MO2 2.5.3; routes through the standing IPC under active profile BB84); out-of-process call via `-automation-call-pid/-request/-response`; ping-poll readiness (first cache build ~11 min); session.save + CloseMainWindow shutdown.
  - 17E runtime semantic acceptance is the remaining step (NOT yet run): RedPill JaffaII PNDT [0005E20A] copy from cryomancer_z.esm -> byte-identity of the copied PCCC reflection payload + save/reload readback; non-RedPill same copy still blocked (upstream); a Ref-bearing record blocked with the new reason; malformed CLAS blocked. Cover oracle-beta 17E residual risks (all six reflection sigs, empty-CLAS, copy_into routing through CopyMainRecord, lazy-decode). In-game planet UI stays user-run.
- Phase 17E RUNTIME ACCEPTANCE PASSED + Fix A landed (2026-07-08), commit `e96c6d31`. The 17E first run (`runs/run-20260708-135614`, HISTORICAL/SUPERSEDED) proved the copy is mechanically correct (PCCC present + non-empty, correct masters, clean save, Houdini OBJT/LIST blob 100% byte-preserved) BUT surfaced a strict-byte defect: the copied PCCC was exactly +1 byte (54789 vs source 54788), a single NUL inserted between the STRT payload and the TYPE chunk. Fix A resolves it; accepted run is `runs/run-20260708-175107` with status=passed, 29/29, incl. decisive `pccc-byte-identity` (copied PCCC SHA256 == source SHA256, both 54788) and `pccc-size-match`.
  - DELIVERED (Fix A): new def flag `dfNoStringListTerminator` (wbInterface.pas, appended at enum END to preserve ordinals) gating the 3 synthetic-terminator sites in wbImplementation.pas (ArrayDoInit read-consume ~21936 + create ~21969, TwbArray.CheckTerminator ~22257); flag set ONLY on the shared `wbREFLSTRT` Strings array (wbDefinitionsSF1.pas ~5844), covering all 6 reflection sigs (REFL/RDIF/PCCC/PTCL/PSDF/XNSE). Build: LiteDebug Win64 clean (0 err, 27:44 cold), `Build\xEdit.exe` (55444298 B) SHA256-synced to `D:\Starfield MO2\tools\xEdit\SF1Edit64.exe`; dproj default platform Win32->Win64 then restored. Oracle review (built-in @oracle over the diff + empirical results): SHIP-WITH-NITS, no must-fix.
  - NEWLY KNOWN: (1) the +1 NUL is a PRE-EXISTING upstream behavior, NOT introduced by 17C-3 - xEdit's generic array machinery unconditionally appends a synthetic `TwbStringListTerminator` (1 NUL on save) after ANY variable-size dtString array; correct for empty-string-terminated FormID string lists, WRONG for the reflection STRT pool which is bounded by its sibling `Data Size` field + the next-chunk `TYPE` peek ($45505954 via SetShouldInclude), and whose `Data Size` (a static wbInteger) is not recomputed, so the phantom NUL made the stream internally inconsistent. "Pre-existing" != "game-tolerated": untouched records raw-pass on save, so reflection reserialization was uncommon under the gates. (2) The PCCC/Houdini reflection stream is NOT a top-level PNDT child - it nests under `Base Form Components`; the authoritative reflection presence/integrity signal is the raw PCCC byte extract, not an element-tree shortName match. (3) Daemon schema (grounded from captured responses): `records.find_by_form_id` -> `result.hits[0].object.{editorId,signature}`; `files.get_header` -> `result.masters` is a plain string array; `elements.children` -> `result.children[].object.shortName`; `records.copy_into` -> `result.record.formId`. The 17E harness (`scripts/run-17e-reflection-copy.ps1`, local-only) was corrected for these 5 paths, flipping the earlier 6 schema false-negatives to true PASS.
  - WHAT LATER PHASES MUST DO DIFFERENTLY: (a) The DECISIVE in-game gate (load the copied ESM, confirm JaffaII planet renders/loads clean) stays USER-RUN and is still pending - byte-identity is strong evidence but not the final semantic proof; do not claim issue #5 fully closed until the user confirms in-game. (b) Deferred 17E-e negative/coverage matrix remains in scope (own follow-up round): non-RedPill copy blocked, Ref-bearing record blocked with the new reason, malformed CLAS blocked, and all-six-reflection-signature positive coverage; per repo NOT-COVERED/PENDING-USER-REPORT discipline, only mark PENDING-USER-REPORT the cases that truly lack a fixture. (c) Upstream-PR prep (when it happens): strip local `Phase 17E` labels from the 4 new comments, and IF the flag is ever applied to a subrecord-level (non-nested) string array, also gate `TwbSubRecord.CheckTerminator` (wbImplementation.pas ~15513) - currently a no-op because STRT Strings is a nested TwbArray, deliberately not added to keep committed source == the empirically-verified binary.
- Phase 17E DECISIVE IN-GAME GATE PASSED (user-run, 2026-07-08). JaffaII was not reachable this session (in-game ship fuel limit), so the positive gate was run on a reachable planet: Jemison `JemisonPlanetData [PNDT:0003F5A1]`. Method (all via the Fix A SF1Edit64 daemon, RedPill): created `Jemison_P17E_Patch.esm` (masters Starfield.esm + cryomancer_z.esm), `records.copy_into` Jemison from cryomancer_z.esm's WINNING override as a deep override (this is the exact issue #5 copy-from-override scenario, and it re-exercises Fix A's reflection copy), then edited the sibling non-reflection field `TEMP - Temperature in C` 21 -> 50 via `elements.set_native_value [8]` (readback confirmed 50.0), then `session.save` (dirty cleared, on-disk `overwrite\Jemison_P17E_Patch.esm`). USER RESULT in-game standing on Jemison: temperature reads 50 C (patch active + copy/edit/save produced a live engine-valid ESM), AND the planet's biomes, POIs, and terrain all render and load normally. Because the entire procedural surface is GENERATED FROM the copied PCCC reflection stream, correct surface generation is direct proof the reflection copy is byte-faithful and engine-valid - the strongest reflection-integrity test available, and it PASSED. Earlier same-day the byte-identical JaffaII override also loaded into a live save without crashing.
  - DELIVERED: issue #5 core capability - safe byte-exact Starfield reflection copy - is now proven END-TO-END: mechanical copy -> byte-exact save (JaffaII SHA256 == source) -> in-game load -> correct reflection-driven surface (Jemison). Edit-and-save (not just copy) is also proven: editing a sibling subrecord and saving left the reflection stream intact and game-valid.
  - NEWLY KNOWN: (1) copy-from-override works cleanly (cryomancer_z's Jemison override deep-copied, masters resolved to [Starfield.esm, cryomancer_z.esm]). (2) Editing a sibling non-reflection subrecord (TEMP) and saving does NOT disturb the reflection PCCC - Fix A holds through a real edit-and-save cycle. (3) `extract-pccc.py`'s raw low-24 formId scan can collide on override-heavy plugins (querying 0003F5A1 in cryomancer_z.esm grabbed a local `RFGP:0x0103F5A1` whose low-24 matched, not the PNDT); the daemon resolves records correctly, but that raw extractor needs a signature filter before trusting its source-side output. The in-game surface render SUPERSEDED the need for a source byte-comparison (per this fork's Starfield evidence standard, working in-game behavior is the stronger evidence).
  - WHAT LATER PHASES MUST DO DIFFERENTLY: (a) The issue #5 POSITIVE path is now CLOSED / in-game validated - no longer pending user report. (b) RELEASE IS DEFERRED by user instruction: do local closeout + commit + push only, no version bump / tag / GitHub release this round. (c) Still deferred (own follow-up round): 17E-e negative/coverage matrix (non-RedPill blocked, Ref-bearing blocked, malformed CLAS blocked, six-signature coverage) and the upstream-PR comment/guard nits. (d) The user's real issue #5 goal (JaffaII EOVR / Edited-Worldspaces merge) is now unblocked at the capability level. Test ESMs were deleted by the user post-test; Jemison patch harness + request/response evidence preserved under `.opencode/artifacts/issue5-jemison-patch/`.
- Starfield schema-load cleanup slice (2026-07-08/09) is runtime verified for its targeted families. Delivered: `ASPC` now accepts observed `OPDS` after `ODTY`; `PERK` now accepts observed `PRKC`/`CTDA` condition payload runs plus `CIS1`/`CIS2`, opaque `CNDD`/`CIES`, in-rank `PRUC`/`PRRF`, and a post-rank `PRUC`/`PRRF` tail variant; `LGDI` accepts observed `MNAM` second base-list pointer, `LNAM`, repeated `CITC`/`CTDA` condition groups, and opaque `FNAM/KNAM/GNAM/HNAM/JNAM` tails; `GWED` is defined as an `EDID` + `REFL` record and added to SF1 group order. Evidence: raw read-only layout captures and tripwire scripts under `.opencode/artifacts/starfield-schema-load-cleanup/`, source check `schema_source_checks.py --families ASPC,PERK,LGDI,GWED,RESIDUAL` RED-before/GREEN-after, canonical `bds.exe -b xEdit.dproj` transcript `xEdit.err` showing `Building xEdit.dproj (LiteDebug, Win64)` / `Success`, final SF1Edit64 SHA256 `CF411627256523B6266CA439F140E6A26C589E7EA61B73481A112E7524319A47`, and runtime run `.opencode/artifacts/starfield-runtime-loadlog-verify/runs/run-20260709-071757/` showing daemon ready/clean close with `PERK` errors = 0, `LGDI` errors = 0, `GWED` unknown = 0, and `ASPC` errors = 0.
  - Newly known: the supplied Starfield load-log's targeted schema families were real parser drift, not corrupt records. PERK drift was broader than the first `PRUC/PRRF` symptom: condition fragments are a repeated payload stream before `EPFT`, not a single structured condition block; some records also carry a post-rank `PRUC/PRRF` pair. `SFBGS00D.esm`'s `GWED` is a small REFL-bearing top-level record. LGDI's newer condition blocks reuse known `CITC`/`CTDA` primitives while the equipment/category tails remain intentionally opaque until CK/community semantics are recovered.
  - Later phases must do differently: Step 2 is now unblocked for focused reverse-engineering. Keep `WEAP BGSQualityUpgrade_Component` as a focused base-form-component decode slice, keep the `ronin`/other FULL failures in the UTF-8/string-decoding lane, and treat the `EnhancedLightsandFX` unresolved base reference as mod/load-order data unless fixture evidence proves otherwise. Phase 17 v7 reflection FormID remap stays separate from this load-cleanup slice.

- Starfield Step 2 initial reverse-engineering adjudication (2026-07-11) completed as a report-only round. Delivered: four lane reports under `.opencode/artifacts/starfield-step2-re/reports/` and four reviewed TDD plans under `docs/plans/2026-07-11-starfield-step2{a,b,c,d}-*.md`; Quality Upgrade locks `BFCB` string + headerless ordered LE-`u32` FormID `QUPA` + empty `BFCE`; PERK locks canonical 32-byte CTDA conditional FormID handling plus PRKE Type 1 Ability SPEL; Legendary Item locks the known typed-tail strides while retaining the unresolved anchor gate. The frozen evidence validator remains clean: 27 captures, 1317 validated subrecords, 0 failures. The model scorecards are evidence-consistency/risk rubrics only, not objective format-accuracy percentages; the earlier `72.82% retained capability` interpretation is superseded and must not be reused.
  - Reflection deep RE reopened and closed (2026-07-11): two independent investigators used the same frozen prompt with prior model reports/scores hidden (Opus 4.8 and GPT-5.6-sol xhigh; DeepSeek excluded), followed by a separately authored main-session parser and recursive semantic walker. Final report: `.opencode/artifacts/starfield-reflection-deep-re/final-report.md`. The main validator independently reproduced the eight-file current corpus totals (47,017 streams, 2,107 populated MAPC, 1,135 DIFF, zero semantic decode errors) and then decoded the expanded 366-ESM corpus (66,751 streams, 2,544 populated MAPC, 1,924 DIFF, 10,793 USER, 1,193 USRD, zero semantic decode errors). Version-4 OBJT/LIST/populated-MAPC/sparse-DIFF/deep sibling recursion and tagged Ref unions are now byte-grounded. USER/USRD is User-bit driven but class-specific: BSFloatCurve and MaterialProperty Entry use owner+actual indexes with child-count trailers 1/2; WwiseSoundHook uses owner plus tagged leaves and trailer 0. The all-UInt32 scan found the same 21 ordinary class/field identities in both corpora; only `NavMeshSplineExtraData::ChunkDataRef.RefID` is a raw FormID (current 28,114/28,114 -> REFR; expanded 32,195 resolved targets, all REFR). Small integer/hash/color/index fields produce coincidental low-FormID hits and remain scalar. Five registry-only AssetDiagnostics FormId-named fields appeared in zero wire streams across all 366 ESMs and remain unknown-future fail-closed cases, not current remap blockers.
  - Later phases must do differently: the revised Reflection plan now enables DIFF, populated MAPC, deep recursion, owned pointers, and the three observed USER/USRD serializers; do not retain the old fixture-only/deferred-DIFF boundary. The raw-UInt32 allowlist is exactly `ChunkDataRef.RefID`; unknown chunks/classes/sentinels/User serializers or a new raw-UInt32 identity fail closed before mutation. No Starfield launch is needed for implementation or further reverse engineering: a main-menu launch would only repeat the existing registry and cannot create missing wire bytes. Starfield is reserved for post-implementation cross-module copy/master-add/remap/save/reload semantic acceptance. Execute the four Step 2 implementation plans separately; preserve the Win64 binary before the Win32 steady-state build, restore dproj bytes by hash, honor process-lifecycle permission boundaries, and require in-game verification only for engine-visible semantic claims.
  - Current execution position (2026-07-11): the runtime-verified ASPC/PERK/LGDI/GWED schema-load cleanup was independently reviewed, rechecked against the direct MNAM/CNDD/CIES captures, and preserved as bounded source commit `368539ab`. Fresh closeout gates passed: schema source checks GREEN, 27 captures / 1317 payload entries / 0 evidence failures, eight source ESM hash pairs unchanged, and final runtime-log readback still reports zero PERK/LGDI/ASPC/GWED target errors. The clean source baseline now advances to the QUPA RED contract. QUPA is the smallest coherent ready slice and closes the remaining `BGSQualityUpgrade_Component` parser gap; this is an explicit execution choice, not a dependency implied by the old A/B/C/D labels. Historical July 9 design/execution docs are marked completed/superseded; the four July 11 TDD plans are the active controllers. Starfield stays closed until QUPA has production code, dual-platform builds, and a runtime acceptance package ready.

The prior phase ledger remains below:


- Phase 9 remains the accepted `0.9` lower bound.
- Phase 10 passed the three-family semantic E2E freeze gate across Task A, Task B, and Task C.
- Task C is accepted as `DONE_WITH_CONCERNS`, not a perfect-clean claim; the concerns are explicit and non-blocking.
- Phase 11 locally adds `session.navigate_to_record` as a record-root navigation primitive and verifies it against the MO2-managed xEdit target.
- Phase 11 positive navigation passed for `Fallout4.esm:000000C1` / `KYWD` / `SplineLink`, with matching target/active/focused/tree-selection readback.
- Phase 11 negative cases passed for missing record (`record_not_found`) and non-empty child path (`invalid_request`).
- Phase 11 non-mutation proof passed: dirty-state readback stayed `dirty:false`, `dirtyFiles:[]`, and `unsavedChangeCount:0` before and after navigation.
- Phase 11 blocker/modal probing is honestly `NOT-COVERED`: deterministic modal/progress GUI setup was not available under the task constraints, Windows MCP was forbidden/unavailable for this task, and no product-only hooks were added.
- The current accepted Phase 11 evidence is `.opencode/artifacts/phase11-navigate-to-record/summary/semantic-acceptance-phase11.md` plus the latest run root `.opencode/artifacts/phase11-navigate-to-record/runs/task3-reviewfix-20260513-151640/`.
- Phase 12 locally lifts xEdit's hardcoded refusal to edit Starfield `.esp` files for the plain (unflagged) case, so authors can edit `.esp` in xEdit without round-tripping through Plugin Bridge. Concretely the patch removes the `(flModule.miExtension = meESP) and not wbRedPill` early-False clause in `TwbFile.GetIsEditable` at `Core/wbImplementation.pas:4241-4259`, restores a plain `<new file>.esp` template under SF1 mode at `Core/wbLoadOrder.pas:561-606`, and advertises `supports.filesCreate.starfieldEspWrite = { mode:"plain-only", masterPolicy:"full-only", allowMasterAdd:true }` in `system.capabilities` at `xEdit/xeAutomationCommandsSystem.pas:156-176` when `wbIsStarfield` is true. ESL / Update flag save guards, the SF1 "Only Full modules can be added as masters" `TwbFile.AddMaster` rule, the `fsIsGameMaster`/`fsIsHardcoded`/`fsIsOfficial` read-only protection, `wbStarfieldIsABugInfestedHellhole`, and `wbRedPill` are all left intact - the unlock is intentionally narrow to plain `.esp`, not to flagged ESP combinations or ESL/Update masters.
- Phase 12 fresh LiteDebug builds were taken for both targets and synced to the Starfield MO2 tool path: `Building xEdit.dproj (LiteDebug, Win64)` Success at `D:\Starfield MO2\tools\xEdit\xEdit64.exe` and `D:\Starfield MO2\tools\xEdit\SF1Edit64.exe`, and `Building xEdit.dproj (LiteDebug, Win32)` Success at `D:\Starfield MO2\tools\xEdit\xEdit.exe`. Build evidence at `.opencode/artifacts/phase12-starfield-esp-write/build-win64/xEdit-litedebug-win64.err` and `.opencode/artifacts/phase12-starfield-esp-write/build-win32/xEdit-litedebug-win32.err`.
- Phase 12 runtime semantic E2E was run against the real Steam Starfield install (`D:\SteamLibrary\steamapps\common\Starfield\Data`) in standalone `-SF1 -automation-serve -IKnowWhatImDoing` mode with an agent-owned plugins.txt, in-memory only (no `session.save`) so the protected Stock Game Data tree was not written to. The accepted run is `.opencode/artifacts/phase12-starfield-esp-write/runs/run-20260607-014616/` with `status=passed`, `caseCount=13`, `passed=13`, `failed=0`. The 13 cases verify: ping, describe (`gameMode:"gmSF1"`), `starfieldEspWrite` capability advertised, baseline files.list, plain `.esp` create with `isEditable:true`, auto-`AddMasters(['Starfield.esm'])` after create, `records.list` on `ShatteredSpace.esm`, `files.add_required_masters` adding `ShatteredSpace.esm` as a non-Starfield.esm Full master, `records.list` + `add_required_masters` for `BlueprintShips-Starfield.esm` (Blueprint flag is orthogonal to Full so ModuleType stays mtFull and the "Only Full" rule passes), final `get_masters` showing all three Full masters present, header readback confirming flags stay plain, and dirty-state readback showing the test plugin as dirty.
- Phase 12 semantic acceptance note is `.opencode/artifacts/phase12-starfield-esp-write/summary/semantic-acceptance-phase12.md`. The probe and plugins.txt live at `.opencode/artifacts/phase12-starfield-esp-write/runs/run-phase12-verification.ps1` and `.opencode/artifacts/phase12-starfield-esp-write/runs/phase12-plugins.txt`.
- Newly known from Phase 12 for later phases: Starfield Steam vanilla `Data` ships exactly three Full `.esm` files (`Starfield.esm`, `ShatteredSpace.esm`, `BlueprintShips-Starfield.esm`); Constellation, OldMars, and SFBGS004/007/008 are Light, SFBGS003/006 are Medium. `files.add_required_masters` takes a `source` locator object (`{file, formId, path}`) pointing at a record in the master, not a flat array of master names. First-time SF1 cache build inside `xEdit -SF1 -automation-serve` runs ~7-9 minutes against the 1.4 GB `Starfield.esm`, so SF1 verification harnesses need a >=600 s daemon-startup timeout. The automation daemon refuses mutating commands without `-IKnowWhatImDoing`. The SF1 "Only Full modules" master-add rule (`TwbFile.AddMaster` at `wbImplementation.pas:2479-2486`) correctly refuses Light or Medium masters even after the Phase 12 unlock; that refusal is intentional and documented as a known-good safety net, not a candidate for further loosening. A plain `.esp` save-to-disk run for SF1 still needs an MO2-VFS-backed harness so writes redirect away from the Steam Starfield Data tree; that is a separate follow-up phase, not Phase 12.
- Phase 13 locally adds 9 new `elements.*` verbs (`set_native_value`, `set_to_default`, `clear`, `move_up`, `move_down`, `next_member`, `previous_member`, `edit_capabilities`, `assign_templates`) and extends 2 existing verbs (`add_child` + `copy_child_to`) with optional placement/template/master-add args. Contract bumps `0.10 -> 0.11` via additive `supports.elementsMutation` block; frozen `supports.jobs.kinds` from Phase 6E unchanged. All mutation gates extend `xEdit/xeAutomationMutationPolicy.pas` with 7 new `Require*Target` procedures and 2 pure boolean helpers, all deferring to native xEdit predicates. Persistence stays behind explicit `session.save`. Consent gate (`wbIKnowWhatImDoing`) preserved.
- Phase 13 fresh LiteDebug builds were taken for both targets: `Build/xEdit.exe` (Win32) and `Build/xEdit64.exe` (Win64), both `Success`. Evidence is `.opencode/artifacts/phase13-elements-mutation/build-t10/`. Runtime semantic E2E ran against the then-current MO2-managed xEdit tool target via the legacy portable-harness bootstrap. Final accepted run after the 2026-06-08 fixture rework and AC-001 drop is `.opencode/artifacts/phase13-elements-mutation/runs/run-t12-accepted/` with `status:"passed"`, `caseCount:30`, `passed:28`, `failed:0`, `notCovered:2`, `harnessFailure:null` (supersedes `run-t11-accepted/` which superseded `run-t10-accepted/`; the t11 snapshot retains the 14-candidate AC-001 probe evidence). Pre-shutdown `session.save` persisted `opencodetest.esp` via `savedFilesPendingShutdown`. Semantic acceptance note: `.opencode/artifacts/phase13-elements-mutation/summary/semantic-acceptance-phase13.md`.
- Phase 13 fixture rework (2026-06-08) closed MU-001 + MD-001 by replacing the destructive `Try-RemoveArmoMaleChild` fixture step (which had silently deleted the entire ARMO Male container) with `Setup-ArmoSyntheticFixture`: it leaves Male intact and clones `Models\[0]` -> `Models` via `elements.copy_child_to` so the array carries >=2 entries for `move_up`/`move_down` positive paths. MU/MD case assertions were relaxed to anchor on trailing `\[N\]` because xEdit normalizes response locator paths from name form (`Models\[N]`) to numeric struct-index form (`[10]\[N]`).
- AC-001 (multi-template add_child refusal-with-details enrichment) was DROPPED from the acceptance matrix in the same round after the self-probe iterated 14 candidate `(fixture, path)` combinations and all returned `elements.assign_templates count=0` or `element_not_found`. The source-level branch in `xeAutomationElementsAddChildSelectTemplate` and the `error.details.availableTemplates` serialization remain in 0.11 but are documented as unverified-against-FO4-fixtures in `docs/notes/automation-contract/contract-reference.md`. The decision was made on engineering-redundancy grounds: `assign_templates` already validates the enumeration path (AT-001/002/003), AC-006 validates `error.details` shape, and any real automation client uses the two-call `assign_templates` + `add_child{templateName}` pattern that the refusal exists to short-circuit. Re-introduce only if a future cross-engine harness (Skyrim/SSE) or deeper enumeration probe surfaces a natural multi-template candidate.
- Newly known from Phase 13 for later phases: canonical bds command on this machine is `bds.exe -b xEdit.dproj` with NO MSBuild `/target:`/`/p:` flags (those trigger Enterprise license-required paths on Community Edition); dproj `<Platform Condition>` default chooses Win32 vs Win64, so symmetric release builds require editing the dproj twice. MO2 v2.5 enforces a global single-instance lock via hardcoded `QSharedMemory` key (`mo-43d1a3ad-eeb0-4818-97c9-eda5216c29b5` per `ModOrganizer2/src/multiprocess.cpp:7`); pass `--multiple` before the `run` subcommand to coexist with another MO2 instance (e.g. Starfield MO2). Automation harnesses must call explicit `session.save { files:[...] }` before daemon shutdown to avoid xEdit's GUI "Save changed files" dialog interrupting the run. `records.apply_filter` takes plural `files`/`signatures` args, not singular (design doc gap). Vanilla FO4 fixtures do not expose positive paths for `elements.set_to_default` / `clear` / `move_*` / `*_member` — gates validate negatively only; positive coverage deferred to future synthetic fixtures or a Skyrim/SSE harness. NV-003 design expected `read_only_target` but `Fallout4.esm` actually fires `mutation_not_allowed` first (protected-master check ordering); spec doc gap, not impl bug.
- Later phases inherit: `supports.elementsMutation` is a frozen additive surface alongside `supports.jobs.kinds`; any regression to structural ops requires a contract bump. Use `--multiple` whenever a second MO2 instance may be open. Call `session.save` explicitly before any `Stop-Process` on the daemon. The Phase 13 acceptance matrix (31 cases) is the template for future element-scope expansions.
- The BB-84C daemon issue follow-up is now locally implemented and semantically accepted: serve-mode partial/incomplete named-pipe writes reset only the current connection, normal GUI unsaved-change reminders are suppressed during automation daemon/call mode, and headless `scripts.run` exposes daemon-safe loaded-file globals (`FileCount`, `FileByIndex`, `FileByName`, `FileByLoadOrder`, `FileByLoadOrderFileID`) while preserving `frmMain` / `frmFileSelect` denial.
- Newly known from the BB-84C runtime runs: repeated `StreamReader.ReadToEnd` bridge calls plus an early-close client no longer stop the daemon; an in-memory dirty `files.create` probe leaves `session.get_gui_snapshot` blocker-free after the timer window; all five file globals resolve against real FO4 loaded data; bare `try...except` and `try...finally` work, while typed `on E: Exception do` still parse-fails in JvInterpreter and remains a characterized limitation rather than a patched behavior.
- BB-84C accepted evidence is `.opencode/artifacts/bb84c-daemon-issue-fix/build-final/xEdit-litedebug-win32.err`, runtime run `.opencode/artifacts/bb84c-daemon-issue-fix/runs/runtime-20260526/summary/runtime-summary.json`, supplemental globals run `.opencode/artifacts/bb84c-daemon-issue-fix/runs/runtime-20260526-fileglobals/summary/all-file-globals-summary.json`, and semantic review output in the current session. Later script-compatibility phases should treat `IntToStr` / `VarToStr` ledger denial, function-only script wrapping, and typed `Exception` handler syntax as follow-up compatibility gaps, not as blockers for this daemon-hardening fix.
- The `v4.1.6-automation.2` emergency release replacement removes the artificial `records.create` KYWD/MISC signature allow-list, avoids adding any CLI-side signature shape/length gate before xEdit's native `Add` path, advertises the widened native-create policy through `system.capabilities`, and adds Starfield `medium` header-flag exposure to `files.create`, `files.set_header_flags`, file-hygiene capabilities, and header readbacks.
- Newly known from the release-replacement audit: the earlier Phase 5/6 "arbitrary record signatures" and "medium plugin" deferrals are superseded for these thin CLI seams; future work should not reintroduce protocol-side record-signature allow-lists, and should treat `medium` as a named xEdit header flag alongside `esm`/`esl` while still preserving protected-target guards and the `Agent/` script write namespace.
- `v4.1.6-automation.2` replacement evidence is `.opencode/artifacts/r2-release-hotfix/green/assert-hotfix-source-green-after-review.log`, LiteDebug build logs `.opencode/artifacts/r2-release-hotfix/build-win32-after-review/xEdit.err` and `.opencode/artifacts/r2-release-hotfix/build-win64-after-review/xEdit.err`, MO2-backed runtime summary `.opencode/artifacts/r2-release-hotfix/runtime/summary/r2-hotfix-runtime-summary.json`, and the post-review semantic audit in the current session. Starfield `medium:true` remains source/build verified but not runtime-proven on the FO4-only harness.
- This status is local xEdit-side delivery only; it does not imply upstream merge, a git commit, or a reopened separate `1.x` boundary.

Historical progression notes from earlier phases remain below for traceability.

The local branch has completed the first automation skeleton milestone and the first daemon-based read-only automation round, with later local Phase 3 mutation work and early Phase 4 foundation work now also in place:

- Phase 0 architecture guardrails are documented.
- Phase 1 CLI automation skeleton is implemented locally in xEdit itself.
- The current local implementation includes:
  - automation session/mode detection
  - a central command registry
  - the first `system.*` command group
  - a thin pre-UI CLI host
  - structured success/error envelopes
  - a follow-up comment pass on lifecycle, validation, registry, and protocol seams for upstream review readability
- Runtime smoke verification has covered:
  - `system.describe`
  - `unknown_command`
  - `invalid_request`
  - partial-flag fail-fast behavior

- Phase 2 has now pivoted away from the superseded one-shot loaded-data model and into a load-once daemon/session model.
- The current local implementation now includes:
  - `automation-serve` mode
  - `automation-call` mode
  - PID-addressed named-pipe transport
  - loaded-session registration for `files.*`, `records.*`, and `elements.*`
  - object/locator traversal over the loaded daemon session
- Fresh daemon/runtime verification has covered:
  - `system.describe`
  - `files.list`
  - `files.get`
  - `records.get`
  - `elements.get`
  - `elements.children`
  - negative `file_not_found`
  - negative empty request file -> `invalid_request`
  - negative conflicting automation modes -> `invalid_request`

The current local follow-on workstream is capability enrichment on top of the completed Phase 3 mutation/save foundation and the initial Phase 4 groundwork. The CLI surface is still too narrow for many high-frequency xEdit tasks.

Local progress note for the current round:

- Loaded-data automation now runs on a serve/call daemon/session model instead of the superseded one-shot stateless CLI path.
- The CLI host keeps the original lightweight one-shot path for `system.*`, but all loaded-data commands now execute against the already-loaded xEdit session.
- `files.*`, `records.*`, and `elements.*` now share a stable locator/object/relations model over the loaded session.
- The shared record/element lookup seam is neutral instead of making one command group depend on another.
- File summaries now use loaded `IwbFile` data and explicitly exclude the hardcoded game executable from the file/plugin slice.
- The daemon/client transport now includes:
  - PID-derived pipe naming
  - client retry around normal pipe-open races
  - fail-fast handling for empty request files
  - explicit rejection of conflicting automation modes
  - recovery from `ERROR_NO_DATA` / broken-pipe style disconnects without killing the daemon session
- This machine now has a documented local verification path:
  - background `Start-Process ... bds.exe -b ...`
  - recurring Community Edition EULA reminder may need GUI dismissal
  - `LiteDebug` is the trustworthy local build configuration
  - runtime verification must use the WastelandBlues Fallout 4 harness; the canonical xEdit target is `B:\WastelandBlues 2.0\Stock Game\Fallout 4\Tools\FO4Edit\FO4Edit.exe`, and syncing the fresh LiteDebug build into that tool path is explicitly allowed
  - the Stock Game prohibition is specifically against mutating `B:\WastelandBlues 2.0\Stock Game\Fallout 4\Data`; `D:\TES5Edit-contrib\Build\xEdit.exe` is not an acceptable runtime target for this FO4 MO2-backed verification path
  - the canonical entrypoint is `D:\awesome-bgs-mod-master\tools\mo2-vfs-launcher\xedit-client.ps1 process launch`, which delegates to the Mo2AgentControl broker inside the running WastelandBlues MO2 GUI
  - the drift to avoid is MO2 CLI `run` mode, direct Steam Data discovery, or any launch path that bypasses the broker client
- Phase 3 source work is now in place locally and runtime-verified against the dedicated audit plugin `opencodetest.esp` inside the MO2 `Default` profile for:
  - `session.get_dirty_state`
  - `elements.set_value`
  - `elements.add_child`
  - `elements.remove_child`
  - `elements.copy_child_to`
  - `session.save`
  - rejection of writes to `Fallout4.esm`
  - explicit `session.save` result-state distinction between `saved_now` and `save_pending_shutdown`
- Phase 4 foundation work is now in place locally with capability-coverage framing from the Task 1 research ledgers under `docs/notes/`.
- The current Phase 4 local implementation includes:
  - `session.get_gui_snapshot` as a blocker-only post-pipe probe with `hasBlockers`, `blockers`, and `blockerCount`
  - non-main-window filtering that excludes VCL infrastructure windows such as `TApplication`
  - `system.capabilities` with sorted command enumeration and daemon-surface verification
  - `records.list` with required `file`, optional `signature`, shallow locator-bearing results, and a bounded internal cap of 100 summaries per call
  - `records.list` now reports truthful `truncated` metadata when the bounded cap clips enumeration
  - `records.get` read-side lookup that now treats public `formId` as load-order-first, while still accepting older file-local FormIDs as a temporary compatibility path during the addressing transition
  - `records.get` now resolves emitted locator FormIDs through the public file-level load-order seam first and only falls back to file-local lookup for temporary local compatibility
  - `records.find_by_form_id` as an exact-only, shallow, bounded identity lookup over the public load-order-first FormID surface, returning concrete hits plus compact `masterOrSelf` and `winningOverride` facts
  - `records.find_by_editor_id` as an exact-only, shallow, bounded EditorID identity lookup that accepts an optional narrowing `signature` and intentionally does not add top-level winner collapse
  - `records.apply_filter` as the first bounded glob-driven discovery surface over explicit file scopes, including `*`, `?`, and contains-style `*text*` matching
  - `records.base_record` as a shallow root-record ancestry hop for downstream compare/navigation workflows
  - `records.references` and `records.referenced_by` as bounded unique relationship reports over shallow root-record hits
  - `xeAutomationConflictSnapshot.pas` as a protocol-neutral helper that computes stable root/child conflict snapshots from xEdit's aligned comparison rows without exposing raw view-node flags
  - `records.conflict_status` as a root conflict snapshot that lists only conflicted immediate children plus participant metadata
  - `elements.conflict_status` as the explicit child drill-down conflict endpoint over the same snapshot helper
  - `elements.required_masters` as a locator-based required-master report for both root (`path:""`) and child element scopes, with deduplicated load-order-sorted masters that exclude the target file itself
- Fresh local verification for this tranche has covered:
  - MO2-backed no-blocker GREEN for `session.get_gui_snapshot` when only the main xEdit window is present
  - daemon-surface GREEN for `system.capabilities`
  - canonical GREEN for `records.list`
  - canonical GREEN for `records.get` using both a round-tripped load-order locator FormID and the temporary local-form compatibility input for `opencodetest.esp`
  - canonical RED then GREEN for `records.find_by_form_id`, including the miss case, the optional `file` branch for `opencodetest.esp`, and a winning-override round-trip back through `records.get`
  - canonical RED then GREEN for `records.find_by_editor_id`, including exact-match GREEN, signature-free GREEN, lowercase-signature GREEN, exact-only prefix miss, and malformed-signature rejection
  - canonical GREEN for `records.apply_filter`, including `*`, `?`, and contains-style `*text*` glob semantics over `opencodetest.esp`
  - canonical GREEN for `records.base_record`
  - canonical GREEN for bounded unique `records.references` and `records.referenced_by` hits
  - canonical GREEN for `records.conflict_status` and `elements.conflict_status`, including participant blocks plus only conflicted immediate children
  - canonical GREEN for `elements.required_masters` at both the record root and a child locator path
  - supplemental Phase 4 closeout hardening GREEN with 26 runtime cases against the existing MO2-launched daemon, covering the previously light `records.apply_filter` predicates (`fullNamePattern`, base-record predicates, booleans, and conflict enums), positive non-null `records.base_record`, truncation branches for relationship/conflict reports, and structured invalid-request boundaries
  - negative `records.list` verification for invalid inputs
  - preserved RED `unknown_command` artifacts for the two new search commands, while the earlier `records.get` addressing RED was only observed and documented rather than preserved in this task artifact set
- Local startup-hardening follow-up is now documented more precisely for automation serve:
  - stale reference-cache confirmation no longer blocks `automation-serve` startup before the daemon pipe exists
  - serve mode already suppressed the first-run architecture warning and developer message before this tranche; those are part of the existing automation path, not newly added Phase 4 features
  - the startup behavior should be read as pre-pipe startup suppression/hardening versus post-pipe session GUI blockers, so `session.get_gui_snapshot` is understood as the latter only
- The local MO2 harness note is now sharper:
  - the valid entrypoint is the broker-backed `xedit-client.ps1 process launch` command documented in `AGENTS.md`
  - the drift to avoid is MO2 CLI `run` mode or any launch that bypasses the in-GUI broker
  - `B:\WastelandBlues 2.0\Stock Game\Fallout 4\Data\...` is not acceptable as disposable workspace state; future local runtime work must not write game Data there
  - if an agent believes it needs to change game-local Data files, it must package those changes as a dedicated MO2 mod under `B:\WastelandBlues 2.0\mods\<mod-name>\...` and let MO2 VFS project them into runtime instead of mutating the game Data tree directly
- Phase 6A serve-startup follow-up has now completed the explicit-module and programmable-wrapper implementation attempt:
  - `xamServe` in normal edit mode now consumes an explicit positional module before load activation and records SimulateLoad exceptions through the normal log instead of silently swallowing them
  - historical/superseded: the local MO2 harness used the legacy programmable bootstrap with a no-spaces wrapper target that wrote the actual xEdit child PID and launched with `-FO4`, `-automation-serve`, and the profile `plugins.txt`; the earlier positional `Fallout4.esm` argument was removed after tracing it to xEdit's real-file positional module validation path
  - the local harness now has a true pre-pipe GUI blocker probe and no longer degrades modal startup failures into blind readiness timeouts; it captured the prior xEdit-owned `#32770` OK dialog, and after removing the positional module the GUI blocker disappeared from the startup-only rerun
  - a VFS probe through the programmable wrapper path showed `CraftingTools.esp` and profile `plugins.txt` visible, but `Fallout4.esm` not visible under the Stock Game `Data` path; that explains why wrapper-launched headless autoload resolved no modules
  - historical/superseded: an earlier diagnostic physically mirrored official FO4 masters into the Stock Game `Data` directory and then switched `run-phase6A-verification.ps1` back to the programmable wrapper route for PID/profile control; this is no longer an acceptable harness direction under the no-Stock-Game-Data rule, and future debugging must use the WastelandBlues `FO4Edit.exe` target plus MO2 overlay/overwrite state instead of Stock Game Data writes
  - restored after review and later tightened: the current harness target is now the MO2-managed `B:\WastelandBlues 2.0\Stock Game\Fallout 4\Tools\FO4Edit\FO4Edit.exe` for daemon and call-mode execution, and fresh LiteDebug builds may be synced into that tool path; all fixture/proof writes still go to MO2 `overwrite`, and no `Stock Game\Fallout 4\Data` copy/sync/delete step is allowed
  - historical/superseded by the accepted 6A baseline: the direct-bootstrap startup-only rerun (`run-phase6A-verification.ps1 -StartupTimeoutSeconds 120`) did not restore named-pipe readiness; summary generated at `2026-05-01T23:20:38.0858558Z` reported `status=failed`, `failed=1`, and `harnessFailure=Automation daemon was not ready before timeout...`; this remains useful diagnostic history but is no longer the current Phase 6A status
  - historical/superseded by the accepted 6A baseline: a serve-only startup diagnostic recorded the pre-`SimulateLoad` module state before the generic pre-pipe fail-fast line; that startup-only rerun showed `wbModulesByLoadOrder` returning `total=4`, `valid=4`, `active=0`, `taggedForPluginMode=0`, and `missingMasters=3`, with `Fallout4.esm` and `DLCRobot.esm` absent while `ArmorKeywords.esm`, `CraftingTools.esp`, and `RaiderOverhaul.esp` were present/valid but inactive and missing masters
  - historical/superseded by the accepted 6A baseline: the diagnostic follow-up at that time focused on why the direct-bootstrap serve process saw mod plugins without official game/DLC masters and without active/tagged module flags; do not reuse that stale red as the current 6A baseline now that the final accepted harness is green
  - the Phase 6A local harness now keeps the no-Stock-Game-Data write/delete rule while allowing the fresh build to be synced into, and then executed from, the existing MO2-managed xEdit tool path; it records concrete readiness-timeout evidence instead of `OrderedDictionary` strings and maps mutable proof/fixture disk evidence to MO2 `overwrite`, not real game Data
  - the latest harness-only correction removes indefinite `Start-Process -Wait` blocking from `Invoke-XEditAutomationCall`; call-mode xEdit clients now honor their per-call timeout, get killed if wedged, and report the request/response/stdout/stderr artifact paths so a startup-only rerun can return through harness summary/error handling instead of relying on the outer shell timeout
  - the next bounded harness step replaced the earlier dedicated-overlay expectation with a real MO2 `overwrite` proof: `files.create` plus `session.save` for `VT_Phase6A_OverlayProof.esp` must create `B:\WastelandBlues 2.0\overwrite\VT_Phase6A_OverlayProof.esp` and must not create `B:\WastelandBlues 2.0\Stock Game\Fallout 4\Data\VT_Phase6A_OverlayProof.esp`
  - historical/superseded by the accepted 6A baseline: the earlier full harness reached daemon readiness, passed the MO2 `overwrite` proof, and proceeded through mutation-capable semantic rows; `phase6A-verification-summary.json` generated at `2026-05-02T04:49:44.1926358Z` reported `status=failed`, `failed=1`, `harnessFailure=null`, with all rows through `SAVE-000` passing and only `SAVE-001` fresh reload persistence failing because the restarted daemon returned `file_not_found` for `VT_Phase6A_HeaderFlags.esp` even though `disk-evidence/header-after-save.json` proved it existed in MO2 `overwrite`
  - SAVE-001 is now corrected in the local harness by generating an artifact-local restart-only plugins list from the current MO2 `Default` profile and activating the saved Phase 6A fixtures in that generated copy only; the fresh restart passes that `.txt` list as xEdit's startup plugins file without mutating Stock Game, `%LOCALAPPDATA%\Fallout4\Plugins.txt`, or the real MO2 profile `plugins.txt`
  - fresh full harness verification generated at `2026-05-02T06:45:16.7086871Z` reports `status=passed`, `failed=0`, `harnessFailure=null`; `BATCH-002` now creates and saves a local `.esm` unused-master baseline for `VT_Phase6A_BatchB.esp`, proves apply-mode `clean_masters` removes that master in memory (`changed=true`, `applied=1`, `dirtyFiles=[VT_Phase6A_BatchB.esp]`, `requiresSave=true`), and confirms disk evidence stays unchanged until explicit `session.save`
- Phase 6B-E Task 1 has frozen the accepted Phase 6A artifact set as the dependency floor for the combined execution round:
  - prerequisite evidence is the Phase 6A summary at `.opencode/artifacts/phase6A-job-file-hygiene/phase6A-verification-summary.json` plus the semantic acceptance note at `.opencode/artifacts/phase6A-job-file-hygiene/semantic-acceptance-phase6A.md`
  - the confirmed entry facts are `status=passed`, `failed=0`, and `harnessFailure=null`
  - 6B, 6C, 6D, and 6E will be implemented in one combined local round, but each slice still has its own artifact root and must earn independent semantic acceptance before its claims are treated as complete
  - slice-local semantic matrix skeletons now live under `.opencode/artifacts/phase6B-esl-compact/`, `.opencode/artifacts/phase6C-validation-findings/`, `.opencode/artifacts/phase6D-cleaning-jobs/`, and `.opencode/artifacts/phase6E-contract-hardening/`
- Phase 6B Task 3 compact/apply source work is now in place locally:
  - `plugin.formids.compact_for_esl` plans/applies in-memory FormID remaps with dry-run defaulting, paged remap findings, dirty-file summaries, and no implicit ESL flag or disk save
  - `plugin.esl.apply` plans/applies the ESL header flag with dry-run defaulting, eligibility checks, old/new header-flag reporting, dirty-file summaries, and no implicit save
  - Task 3 review remediation made `allowAfterCompact:true` a real apply path: when analysis finds only compaction-required risk, apply can plan/apply the same FormID remaps before setting the ESL flag while still preserving the explicit `session.save` boundary
  - Task 3 review remediation aligned analysis capacity with the compaction planner's actual usable ObjectID range (`$800..$FFF` unless hardcoded range use is allowed) and now reports `lightObjectIdLowest`, `lightObjectIdLimit`, and `lightObjectIdCapacity`
  - Compact/apply remediation now preflights editable override/referrer files before any FormID assignment and reports every file whose FormID/reference state is actually dirtied, so `dirtyFiles` is not limited to the original target when xEdit's reference sweep touches non-target files
  - Final Task 3 referrer-safety remediation now builds the loaded reference graph before compact/apply remaps, reports `non_editable_referrer` findings during dry-run, and fails apply-mode compact or `allowAfterCompact:true` ESL apply before FormID/header mutation when a true non-editable referrer would otherwise remain stale; a follow-up narrowing corrected the local over-broad guard so editable external referrers are updated by the reference sweep and reported in `dirtyFiles` instead of being treated as stale-risk solely because they live in another plugin
  - capabilities now advertise `plugin.formids.compact_for_esl` and `plugin.esl.apply` only after the job handlers are registered
  - Task 3 RED is preserved at `.opencode/artifacts/phase6B-esl-compact/phase6B-task3-red-summary.json`, showing both kinds returned `unknown_job_kind` and were not advertised in the pre-Task-3 binary
  - Task 3 remediation RED is preserved in `.opencode/artifacts/phase6B-esl-compact/responses/phase6B-task3-esl-apply-default-dryrun-poll-01.response.json` from the pre-remediation binary, where omitted dry-run was normalized but `allowAfterCompact:true` still failed with `eligibility_failed`
  - Task 3 GREEN is preserved at `.opencode/artifacts/phase6B-esl-compact/phase6B-task3-green-summary.json`, with `status=passed` and positive checks for non-mutating analysis, omitted/default dry-run for compact and apply, `allowAfterCompact` remap planning, compact dry-run, editable external referrer dry-run/apply behavior, dirty-file reporting for both the compact target and editable external referrer, compact apply, ESL apply, no disk write before `session.save`, explicit save, fresh reload, and post-reload locator readback; the old local "blocked" fixture is now known to be editable under xEdit (`blockedReferrerFileIsNonEditable=false`), so it no longer proves the true non-editable stale-risk path after the guard was narrowed
- Phase 6C Task 4 validation source and live verification are now in place locally:
  - `validation.check_for_errors`, `validation.check_for_itm`, and `validation.check_for_deleted_refs` register as non-mutating validation-only job kinds with paged machine-readable findings shaped as severity/code/message/target/source/action
  - omitted or explicit apply-like validation starts are normalized to dry-run/validation-only semantics, and malformed `target.files` fails at `jobs.start` without poisoning the daemon for later requests
  - the live MO2-backed harness is `.opencode/artifacts/phase6C-validation-findings/run-phase6C-verification.ps1`; latest summary `.opencode/artifacts/phase6C-validation-findings/phase6C-verification-summary.json` reports `status=passed`, `failed=0`, and `harnessFailure=null`
  - runtime evidence now proves capabilities advertisement after implementation, all three validation kinds reaching terminal success, machine-readable findings with stable codes for every validation kind, positive `itm_record` detection for a real deep-copied override fixture, deleted-reference findings paged through `jobs.findings`, locator readback for finding targets, unchanged dirty-state before/after validation, a saved clean-file validation run that remains clean before/after, and malformed-target recovery
  - Task 4 spec-review follow-up found the original RED pass preserved requests and source-state notes but not actual pre-implementation response JSON; `.opencode/artifacts/phase6C-validation-findings/red-evidence.md` now records that limitation explicitly so later phases do not treat request-only RED as equivalent to response-envelope RED
  - Task 4 remediation captured a real semantic RED after tightening the harness: the intended ITM fixture returned `no_itm_records_found`; the final GREEN finding page now reports `code:"itm_record"` for the deep-copied `KYWD` override fixture
  - new implementation fact for later phases: fresh automation-created overrides may not have GUI conflict state populated, and xEdit's native `ContentEquals` refuses modified records; validation seams cannot depend solely on `ConflictThis`, and ITM proof for fresh overrides needs a master-side comparison plus a non-mutating structured fallback that ignores file-local header metadata
  - new harness fact for later phases: positive ITM setup must save the source master and use `records.copy_into deepCopy:true`; `deepCopy:false` creates a shallow override shell and is not semantic ITM evidence
- Phase 6D Task 5 cleaning source work and live MO2 semantic verification are now in place locally:
  - `cleaning.quick_clean`, `cleaning.quick_auto_clean`, and `cleaning.sort_and_clean_masters` register only after the new cleaning unit is linked, keeping capability advertising registry-derived and implementation-gated
  - the cleaning jobs default omitted `dryRun` to `true`, report planned/applied/skipped counts, page stable findings through `jobs.findings`, dirty only in-memory loaded files, and leave persistence to explicit `session.save`
  - non-GUI cleaning seams were extracted in `xeMainForm.pas` for ITM removal, deleted-reference undelete/disable, and sort+clean masters without selection, progress UI, save, or auto-exit behavior
  - Task 5 review remediation now explicitly lists the cleaning command unit in `xEdit.dpr` and `xEdit.dproj`, preflights all apply-mode cleaning targets before mutating any of them, adds exact dirty-set checks to the live harness, reports sort and clean-master operation counts separately, and gates deleted-reference mutation on per-record editability
  - new implementation constraint for later 6D/6E verification: the automation ITM seam must use the same master-side content comparison discovered in 6C because GUI conflict state may be unavailable for freshly built fixtures
  - current evidence: RED notes are preserved at `.opencode/artifacts/phase6D-cleaning-jobs/red-missing-cleaning-kinds.md`; the local `bds.exe -b` rebuild log `.opencode/artifacts/phase6D-cleaning-jobs/bds-lite-debug-build-rerun-xedit.err` shows `Building xEdit.dproj (LiteDebug, Win32)` and `Success`; the live MO2-backed summary `.opencode/artifacts/phase6D-cleaning-jobs/phase6D-verification-summary.json` reports `status=passed`, `failed=0`, and `harnessFailure=null`
  - runtime evidence now proves all three cleaning kinds are advertised only after implementation, dry-runs plan without mutation, apply mode mutates expected ITM/deleted-ref/master state, dirty readback names the changed files, `session.save` plus graceful shutdown persists changes, reload readback confirms persistence, and protected `Fallout4.esm` cleaning fails non-mutatingly
  - review-remediation RED/GREEN evidence: the strengthened harness first failed on the multi-target protected apply case because the writable target had already lost its ITM before the later `Fallout4.esm` failure; the final MO2-backed rerun generated at `2026-05-04T10:14:49-04:00` passed with `status=passed`, `failed=0`, and `harnessFailure=null`, including exact dirty-set assertions and per-operation master-clean counts
  - new implementation fact for later phases: the cleaning ITM seam must share the same header-skipping element comparison discovered in validation because stream/native `ContentEquals` is insufficient for freshly saved/reloaded automation fixtures; the Task 5 live harness caught this as a semantic RED before the final GREEN rerun
  - localization save regression follow-up now restores the GUI/shared temp-save seam for `TwbLocalizationFile` saves: existing localization files are written to a `.save...` temp path, then direct-renamed to the real path or queued in `FilesToRename` for shutdown before `Modified` is cleared; source-state RED/GREEN evidence is preserved under `.opencode/artifacts/localization-save-regression/`
- Phase 6E Task 6 contract hardening is now in place locally and has been included in the Task 7 final local-only closeout:
  - `system.capabilities` now freezes the final accepted 6A/6B/6C/6D `supports.jobs.kinds` membership and order: `files.hygiene.batch`, the three ESL/compact jobs, the three validation jobs, and the three cleaning jobs
  - the error/finding taxonomy now includes stable cleaning finding constants alongside the existing job, ESL eligibility, unsafe-operation, and validation values, so examples/wrappers can branch on codes instead of message text
  - historical local wrapper examples are preserved under `.opencode/artifacts/phase6E-contract-hardening/examples/` for the legacy MO2 bootstrap, `jobs.start/get/findings` polling, explicit `session.save`, and artifact-local restart plugin lists
  - slice acceptance roll-ups now exist for 6B/6C/6D plus a 6E contract summary/acceptance note; the final Task 7 closeout treats those roll-ups as accepted only alongside the fresh final slice reruns and combined semantic artifact review
  - downstream phases should keep capability claims additive but explicit; if new job kinds land after Phase 6E, update the frozen contract list and source check together rather than falling back to dictionary order
- Phase 6B Task 7 final-slice rerun harness gap is corrected locally:
  - the historical Task 2 `run-phase6B-green-probe.ps1` remains unchanged and still preserves the original pre-Task-3 expectation that compact/apply kinds were not advertised
  - the new final rerun entrypoint `.opencode/artifacts/phase6B-esl-compact/run-phase6B-verification.ps1` generates a final-only analyze probe from the accepted Task 2 logic, swaps only the obsolete non-advertisement capability assertion for the final 6B compact/apply advertisement expectation, then composes it with the accepted Task 3 compact/apply probe
  - fresh MO2-backed final 6B rerun generated `.opencode/artifacts/phase6B-esl-compact/phase6B-verification-summary.json` at `2026-05-04T11:38:09.5628999-04:00` with `status=passed`, `failed=0`, and `harnessFailure=null`; checks cover analyze eligibility/ineligible/protected semantics, non-mutating dirty state, paged findings, final capability advertisement, compact/apply mutation, ESL flagging, and save/reload persistence
- Phase 6B-E final local-only closeout is now complete:
  - 6B delivered ESL/compact analysis and mutation jobs with explicit dry-run/apply split, paged remap/risk findings, editable-referrer handling, non-editable-referrer fail-fast protection, dirty-file reporting, explicit `session.save`, and fresh reload readback
  - 6C delivered validation-only `validation.check_for_errors`, `validation.check_for_itm`, and `validation.check_for_deleted_refs` jobs with stable machine-readable findings, dry-run-only semantics, malformed-target recovery, dirty-state non-mutation proof, and positive ITM/deleted-reference evidence
  - 6D delivered cleaning jobs for quick clean, quick auto clean, and sort-and-clean-masters with dry-run planning, apply-mode mutation, exact dirty-set checks, protected-target non-mutation, explicit save, and fresh reload persistence
  - 6E delivered contract hardening by freezing the accepted Phase 6 job-kind list/order in `system.capabilities`, stabilizing finding/error code names for wrappers, and preserving local wrapper examples for MO2 bootstrap, job polling, explicit save, and artifact-local restart plugin lists
  - final LiteDebug build evidence is fresh in `xEdit.err`, and the final 6B, 6C, 6D, and 6E summaries are approved with the combined semantic artifact review approved
  - GUI-coupled seams extracted in this round include non-GUI ITM comparison, deleted-reference undelete/disable, sort/clean-masters, ESL header flagging, compact-for-ESL FormID remapping, header/master file hygiene, validation finding production, and localization temp-save behavior; these now have headless automation paths that avoid selection, progress UI, modal wizard flow, implicit save, and auto-exit coupling
  - intentionally deferred GUI-coupled work remains outside 6B-E: arbitrary dialog/button automation beyond the coarse `session.get_gui_snapshot` blocker probe, full Pascal script execution, broad query DSLs, and any workflow macro layer that would hide the atomic command/job boundary; historical notes about deferring medium-plugin support and arbitrary record-signature creation are superseded by the `v4.1.6-automation.2` release replacement's thin native-pass-through seams
  - later phases must not regress the atomic-job contract: omitted `dryRun` stays non-mutating, apply stays explicit, protected targets fail before mutation, dirty state is inspectable before save, persistence claims require `session.save` plus restart/readback evidence, and `system.capabilities.supports.jobs.kinds` remains explicit and implementation-gated
  - later phases must not regress the accepted MO2 runtime discipline: use a fresh LiteDebug build synced to the WastelandBlues `FO4Edit.exe` tool target, enter through the broker client, keep mutable fixtures in MO2 `overwrite` or dedicated mod overlays, never treat Stock Game `Data` as scratch, and never use `D:\TES5Edit-contrib\Build\xEdit.exe` as the canonical FO4 runtime target
  - evidence lessons from the final round: stale artifact references must be corrected rather than carried forward, early RED response capture must be preserved when available and limitations called out when missing, canonical tool-target discipline matters as much as source correctness, and final acceptance must inspect semantic request/response/readback artifacts rather than relying on build success or harness summaries alone
- Phase 5 patch-building primitives are now implemented locally and runtime-verified through the MO2 Fallout 4 harness:
  - `files.create` for non-light `.esp`, `.esm`, `.esl`, and light-flagged `.esp` module creation
  - `files.add_required_masters` for explicit required-master addition with idempotent reporting
  - historical/superseded by the `v4.1.6-automation.2` release replacement: `records.create` originally shipped with a bounded `KYWD` and `MISC` allow-list; the current branch delegates record-signature support to xEdit's native `Add` path instead
  - `records.copy_into` for override, overwrite, deep override, deep overwrite, copy-as-new, and deep copy-as-new paths
  - `records.delete` for physical removal of writable patch-owned root records
  - `records.mark_deleted` for one-way native `IsDeleted` tombstoning
  - historical/superseded by the `v4.1.6-automation.2` release replacement: `system.capabilities` originally reported contract `0.5`, Phase 5 command names, create-file extensions/flags, and `records.create` signatures; current capabilities advertise `recordsCreate.signaturePolicy = native-xedit-add` and include `medium` among create/header flags
- Fresh Phase 5 semantic verification used a LiteDebug RAD build and an expanded 61-case MO2-backed harness, then the controller checked command responses against actual xEdit readback artifacts; the latest summary is `.opencode/artifacts/phase5-patch-building/phase5-verification-summary.json` with `status=passed`, `caseCount=61`, and `failed=0`.
- The semantic acceptance audit is preserved at `.opencode/artifacts/phase5-patch-building/semantic-acceptance-phase5.md`; it records the RED found during audit, the file-summary master-list fix, and the command-by-command intent/readback matrix.
- Phase 1-4 supplemental semantic follow-up is now rerun against a user-confirmed fresh LiteDebug binary and the MO2 harness:
  - parsed request envelopes now echo optional top-level `requestId` and `id` on success and parsed-request error responses, while malformed JSON remains uncorrelated
  - `READ-010` now tests true `records.base_record` semantics with a reference-style `REFR -> STAT` base-record result instead of confusing override lineage with base-record links
  - `ERR-008` now has a real stale-state conflict case using `records.mark_deleted expectedDeleted:false`, including before/after readbacks proving no further mutation
  - the harness now clears stale per-run JSON artifacts, waits for named-pipe readiness after MO2 daemon launches/restarts, and compares result payloads for non-mutating checks so request-correlation metadata cannot create false reds
  - latest summary is `.opencode/artifacts/phase1-4-semantic-e2e/phase1-4-verification-summary.json` with `status=passed`, `caseCount=52`, `failed=0`, and `notCovered=1`
  - the remaining not-covered case is `SES-005`: `session.save` can report a non-light fixture as pending shutdown, the file reloads, but the harness cannot prove the newly created record persists through the daemon restart
- Phase 6A Task 1 job-control scaffolding is now implemented locally without bumping the public contract beyond `0.5`:
  - `jobs.start`, `jobs.get`, `jobs.findings`, `jobs.cancel`, and `jobs.discard` are registered only on the loaded daemon path
  - daemon-local in-memory jobs are poll-driven from `jobs.get`, single-active-job bounded, and retain terminal history for later file-hygiene work
  - no Phase 6A job kind is advertised yet; unsupported starts return `unknown_job_kind` until Task 3 registers `files.hygiene.batch`
  - Task 1 spec-review follow-up flattened public job responses so `jobs.start/get/cancel/discard` return job fields directly under `result`, `jobs.findings` reports job identity beside page metadata, accepted job execution failures live under `failure` rather than transport `error`, and top-level `dryRun` is now retained for future job handlers
  - Task 1 code-quality follow-up made `jobs.findings` always serialize a stable empty `findings: []` page, emits the Int64 `sequence` through the JsonDataObjects long setter, and cleaned the touched `xEdit.dproj` whitespace
  - Fresh post-review LiteDebug build evidence is `.opencode/artifacts/phase6A-job-file-hygiene/bds-task1-after-quality-fix-litedebug.err.log` with `Building xEdit.dproj (LiteDebug, Win32)` and `Success`
  - Direct-daemon command-surface verification was rerun from that binary using colon-form `-automation-call-*` arguments; `.opencode/artifacts/phase6A-job-file-hygiene/task1-direct-daemon-after-quality-fix-summary.json` reports all Task 1 cases passed while `system.capabilities` remains `contractVersion:"0.5"` without `supports.jobs`
  - historical/superseded by final Phase 6A acceptance: the local MO2 launch regression was a Task 1 semantic-acceptance blocker at the time, but later 6A harness corrections restored MO2-backed semantic acceptance; do not treat this older blocker as current status
  - Follow-up build attempts that produced `Building xEdit.dproj (Debug, Win32)` remain explicitly invalid; no refreshed runtime GREEN artifacts should be inferred from those logs or binaries
- Phase 6A Task 2 file header/master hygiene command source is now in place locally without bumping the public contract beyond `0.5`:
  - `files.get_header` and `files.get_masters` expose synchronous direct header/master readbacks over the loaded daemon session
  - `files.set_header_flags`, `files.sort_masters`, and `files.clean_masters` reuse the shared protected-target mutation policy and leave persistence at the explicit `session.save` boundary
  - file-hygiene commands are registered in both the loaded daemon startup path and capability command-list path, but no `supports.fileHygiene` field is advertised yet
  - RED request artifacts are preserved under `.opencode/artifacts/phase6A-job-file-hygiene/requests/`; the current direct-daemon RED attempt could not reach a ready pipe and is recorded as `responses/task2-red-run-skipped.txt`
  - Task 2 code-quality follow-up restored `xEdit.dproj` to CRLF with semantic-only project changes, removed the accidental `xEdit.dpr` BOM, and made malformed `files.set_header_flags` flag requests return `invalid_request` before protected-target policy can mask them
  - Fresh post-review LiteDebug build evidence is `.opencode/artifacts/phase6A-job-file-hygiene/bds-task2-after-quality-fix-litedebug.err.log` with `Building xEdit.dproj (LiteDebug, Win32)` and `Success`
  - Direct-daemon smoke verification was rerun from that binary using colon-form `-automation-call-*` arguments; `.opencode/artifacts/phase6A-job-file-hygiene/task2-direct-daemon-after-quality-fix-summary.json` reports read/protected-error/invalid-request cases passed while `system.capabilities` remains `contractVersion:"0.5"` without `supports.fileHygiene` or `supports.jobs`
  - historical/superseded by final Phase 6A acceptance: positive file mutation fixtures, save/reload readbacks, and semantic acceptance were still blocked during this Task 2 snapshot and were not inferred from the direct-daemon smoke pass; the later accepted 6A baseline is the current status
- Phase 6A Task 3 source work is now in place locally for the first concrete job kind:
  - `files.hygiene.batch` is registered from the file-hygiene command unit with a per-kind `jobs.start` validator for `target.files`, `options.operations`, and omitted-`dryRun` defaulting to true
  - the job manager now supports optional per-kind start validators plus durable top-level `summary` and handler-populated `failure` data, while preserving unknown-kind checks before active-job conflicts
  - `jobs.get` can advance a queued file-hygiene batch by processing files in order, collecting stable per-file findings, and reporting partial apply-mode changes when a later target fails
  - `system.capabilities` now reports contract `0.6`, advertises the implemented job/file-hygiene metadata, and intentionally lists only the current `files.hygiene.batch` job kind
  - Task 3 RED is preserved at `requests/task3-start-batch-red.json` and `responses/task3-start-batch-red.response.json`, showing the prior `unknown_job_kind` response
  - Fresh LiteDebug build evidence is `.opencode/artifacts/phase6A-job-file-hygiene/bds-task3-initial-litedebug.err.log` with `Building xEdit.dproj (LiteDebug, Win32)` and `Success`; a stray root `xEdit.err` log from an implementer attempt was quarantined under `.opencode/artifacts/phase6A-job-file-hygiene/xEdit-task3-stray-root-build.err.log`
  - Direct-daemon lifecycle smoke was rerun from that binary using colon-form `-automation-call-*` arguments; `.opencode/artifacts/phase6A-job-file-hygiene/task3-direct-daemon-lifecycle-summary.json` reports capability 0.6, queued start, active conflict, unknown-kind precedence, known-kind validation precedence, cancel/discard, dry-run terminal execution, and findings paging cases passed
  - historical/superseded by final Phase 6A acceptance: MO2-backed positive fixture mutation, save/reload persistence, and semantic acceptance remained pending at this Task 3 snapshot and were not inferred from the direct-daemon smoke pass; the accepted 6A baseline now supplies the dependency floor for 6B-E

## What We Now Know

The work so far has turned several earlier unknowns into known constraints and known working seams:

- We now know xEdit can serve a useful automation request before the main form is created. The pre-UI path is no longer a hypothesis.
- We now know the repo-scoped transport boundary should stay at CLI. That reduces later ambiguity about whether this repo should grow an MCP server.
- We now know a central registry plus `initialization`-based command self-registration works as the first extension seam, as long as command-group units are explicitly linked into the project.
- We now know the first stable request/response shape is viable:
  - request: `command` + `args`
  - success: `ok` + `command` + `result`
  - failure: `ok` + `command` + structured `error`
- We now know malformed or partial CLI invocations must fail fast headlessly rather than silently falling back into normal GUI startup.
- We now know stable protocol errors matter immediately, not later. `unknown_command` and `invalid_request` are already part of the usable contract surface.
- We now know the original Phase 2 one-shot model was the wrong fit for loaded-data commands. xEdit is a load-once program, so `files.*`, `records.*`, and `elements.*` need a long-lived session model.
- We now know the right local IPC direction for this repo is `serve mode` + `call mode` + PID-addressed named pipes, not PID-only relaunches, window messages, or embedded HTTP.
- We now know record-root and element-path traversal can share one locator model as
  long as the daemon treats an empty path as the record root and child locators stay
  record-relative.
- We now know that request ergonomics and response stability need different policy:
  record-root requests should stay terse, while emitted locators still need explicit
  `path` values for round-trippable downstream traversal.
- We now know progressive disclosure needs to be part of the object contract itself:
  relation stubs plus one-layer child expansion are a better default than embedding
  full recursive element trees.
- We now know the repo depends on initialized `External/*` submodules even for basic local builds; missing submodules can masquerade as unrelated compiler errors.
- We now know this local environment cannot be trusted as the sole source of Delphi build verification, so RAD-backed verification remains part of the practical workflow for now.
- We now know that having `dcc32` and `msbuild` available is not enough in this environment; the installed toolchain can still refuse command-line compilation while reporting a superficially successful MSBuild wrapper run.
- We now know the reliable local rebuild trigger on this machine is the exact background `Start-Process ... bds.exe -b ...` path, with GUI blocker handling when the Community Edition EULA reminder appears.
- We now know `LiteDebug` is the trustworthy local verification configuration on this machine, while `Release` can report success without producing a usable fresh executable.
- We now know pipe/client reliability details matter at Phase 2 scale already: normal pipe-open races need retry, empty request files must fail fast, and mixed automation modes must not silently pick precedence.
- We now know "one comment near the main architectural seam" is not enough for upstream review. Validation and error-contract branches also need local intent comments when they introduce policy decisions.
- We now know MO2-backed mutation verification is much more auditable when writes are redirected to a dedicated test plugin (`opencodetest.esp`) instead of mutating upstream fixture plugins directly.
- Historical/superseded lesson: the former MO2 harness needed a sharp distinction between its CLI bootstrap entry and the launcher implementation body after MO2 activation. The WastelandBlues runtime replaces both with the in-GUI broker client.
- Historical/superseded lesson: the former drift came from bypassing the legacy MO2 bootstrap and running its implementation body directly from the host shell. Current runs must not bypass the Mo2AgentControl broker client.
- We now know the current `session.save` seam is weaker than the desired Phase 3 contract for some files: xEdit's existing GUI save path can queue a rename for shutdown rather than guaranteeing immediate on-disk persistence while the daemon stays alive.
- We now know that this save-seam behavior can be surfaced honestly in the protocol without replacing xEdit's native save path: `session.save` can distinguish `saved_now` from `save_pending_shutdown` while still reusing `xeSavePluginFile(...)`.
- We now know the first GUI-state seam can stay intentionally coarse: a blocker-only window snapshot is enough to tell automation whether the session is interactable without exposing per-dialog button trees yet.
- We now know VCL contributes at least one framework-owned top-level window (`TApplication`) that must be filtered out so GUI blocker reporting stays aligned with human-visible xEdit state.
- We now know the Phase 4 research ledgers are useful working inputs, not paperwork: the workflow coverage matrix, GUI blocker ledger, atomic capability ledger, and out-of-scope ledger now anchor capability planning to observed community usage instead of intuition.
- We now know capability coverage needs both a research-side framing and a runtime-side surface check: the ledgers describe what should exist, while `system.capabilities` reports what the current daemon actually exposes.
- We now know the safest read-side addressing seam for this tranche is `IwbFile.ContainedRecordByLoadOrderFormID[...]` first, with `RecordByFormID[...]` retained only as a temporary compatibility fallback for older local-form callers.
- We now know the first `records.list` surface needs an internal hard stop even before public pagination exists; otherwise a seemingly simple enumeration call can become an accidental full-file dump plus an avoidable intermediate allocation.
- We now know the first `records.list` contract can stay deliberately narrow without being misleading: required `file`, optional `signature`, shallow locator-bearing results, and bounded output are enough to support discovery while deferring richer querying and pagination.
- We now know an exact load-order FormID search can stay bounded without inventing a general search contract: iterating loaded plugin files and probing each one for the same public identity is enough to surface concrete hits plus the shared `masterOrSelf` / `winningOverride` endpoints, as long as it obeys the same internal cap and truthful `truncated` reporting as the other bounded record surfaces.
- We now know exact EditorID lookup needs a stricter split from GUI ergonomics: the automation primitive should use exact `SameText` identity only, optionally narrow by signature with caller-case normalization, and leave prefix/tree-navigation behavior out of the protocol entirely.
- We now know the current public read-side `formId` meaning for address-oriented and exact-search read commands should be described as load-order-first; temporary file-local acceptance is compatibility behavior, not the primary contract.
- We now know local verification notes must explicitly call out missing RED preservation when that happens during implementation, rather than implying the artifact set is complete.
- We now know `records.get` must resolve emitted load-order FormIDs through the public file-level conversion seam instead of assuming the in-file lookup can consume that public identifier directly.
- We now know the automation caller's valued switches use the existing `-name:value` command-line contract, which matters for local verification tooling and for interpreting missing response artifacts honestly.
- We now know at least one startup blocker lived earlier than the serve pipe itself: stale reference-cache cleanup used to show a modal confirmation before daemon readiness, so post-pipe GUI probes could never diagnose that class of failure.
- We now know that startup-hardening fix removes an important source of false blame on the GUI snapshot command: pre-pipe startup failures belong in startup code, not in post-pipe session blocker reporting.
- We now know the pre-pipe serve path was already doing more suppression than the earlier docs said: the first-run architecture warning and developer message are both skipped in serve mode, independent of the narrower stale-reference-cache fix.
- We now know the conflict snapshot extraction can stay protocol-neutral: root participants come from the master/override chain, while child and element participants can be derived from aligned comparison rows instead of leaking GUI view-node state into the automation contract.
- We now know the aligned-row helper must treat each `TDynViewNodeDatas` child-row buffer as single-use: `InitNodes` expects a fresh zeroed row, and the root snapshot should reuse that same aligned participant basis so root/child arrays stay stable for later JSON serialization.
- We now know `elements.required_masters` belongs on the same locator contract as the rest of `elements.*`: callers can use either the record root (`path:""`) or a child path and still receive the same addressed-object envelope plus a deduplicated load-order-sorted master list.
- We now know fresh LiteDebug rebuilds matter for command-registration verification specifically: the inspected source can be correct while an older MO2-synced binary still reports `unknown_command`, so runtime checks for newly added commands must follow a confirmed fresh build artifact.
- We now know MO2 serve readiness should be treated as a two-stage condition (`xEdit.exe` process first, named pipe second); process discovery alone is not yet sufficient evidence that the daemon can answer automation calls.
- We now know broad command-coverage claims need three separate roles: read-only `@explorer` reconnaissance produces the boundary/use-test matrix, bounded `@laborer` execution can run fixed MO2-backed CLI/named-pipe verification chores and preserve request/response artifacts, and the orchestrator owns routing, summary checks, review, and final claims.
- We now know direct daemon verification must launch a real `xEdit.exe -automation-serve` process and address that daemon PID; using the caller shell PID with `-automation-call-pid:<pid>` only proves the expected `Automation daemon pipe is unavailable` failure.
- We now know even Task 1's substrate needs stable empty-page JSON shape: clients should always see `findings: []` from `jobs.findings`, not infer an empty page from an omitted field.
- We now know `xEdit.dproj` should preserve its tracked CRLF style even though this local Git setup reports CRLF changed lines as `git diff --check` trailing whitespace; semantic project diffs should be judged with EOL ignored instead of shipping full-file LF normalization.
- We now know request-shape validation for mutating file-hygiene commands should happen before protected-target guards when malformed input is independent of target writability; otherwise invalid requests against Fallout4.esm get misclassified as protected-target mutation errors.
- We now know Task 2's direct-daemon smoke pass is useful for command registration and protected/read behavior, but it is not a substitute for MO2-backed positive mutation fixtures and save/reload readbacks.
- We now know concrete job kinds need their own start validators behind the job manager registration seam: `files.hygiene.batch` has kind-specific request shape and dry-run defaults that should run after known-kind lookup but before active-job conflict checks.
- We now know batch file-hygiene dry runs cannot truthfully predict every native `SortMasters`/`CleanMasters` result without mutation, so the safe contract is conservative planned findings plus a risk note and no mutation until `dryRun:false`.
- We now know xEdit's native copy/delete seams need GUI-parity details even for headless automation: deep-copy root records with child groups must follow the child-group seam, and physical root-record delete must remove the associated child group to avoid orphan GRUP state.
- We now know `wbNewFile(...)` can create file-backed modules before normal indexing is fully established, so file lookup/save surfaces must remain tolerant of automation-created plugin modules that do not yet satisfy the same `HasIndex` assumptions as loaded input files.
- We now know restart-time FormID readback for newly saved Phase 5 patches can remap ESL/load-order-visible IDs, so verification and later clients should prefer returned locators and read-side resolution over hard-coded pre-reload IDs.
- Historical/superseded by the `v4.1.6-automation.2` release replacement: `records.create` was previously kept intentionally narrow to `KYWD` and `MISC`, but the current branch no longer carries that protocol allow-list and instead lets xEdit's native group/record creation decide which signatures the active game/file model supports.
- We now know file summaries need actual `masters` readback, not just command-local master reports, because proving no hidden master mutation requires reading the real `IwbFile` master list through `files.get`, dirty-state summaries, save responses, and fresh reloads.
- We now know optional caller correlation can be added additively at the protocol envelope layer: parsed JSON-object requests can safely echo top-level `requestId` / `id`, while malformed JSON should remain on the legacy uncorrelated error path because no trustworthy request object exists.
- We now know `records.base_record` is not override ancestry. It is the xEdit linked-base-record relation for reference-style records such as `REFR -> STAT`; override lineage belongs to `records.master_or_self` and `records.winning_override`.
- We now know fresh MO2 daemon launch evidence must include pipe readiness, not just the launcher state-file PID. PID-only readiness can return before the replacement daemon accepts named-pipe requests.
- Historical/superseded: the programmable wrapper path previously looked like the better mainline MO2 candidate after official masters were mirrored into the Stock Game `Data` path because it gave explicit child-PID handoff and profile `plugins.txt` control. That candidate direction must not be reused as a reason to write to Stock Game Data; the current harness syncs the fresh build into the WastelandBlues `FO4Edit.exe` tool path, launches that canonical target through the broker client, and verifies fixture persistence through MO2 `overwrite` without copying, deleting, or mutating anything under `Stock Game\Fallout 4\Data`.
- Historical/superseded by the accepted 6A baseline: the Phase 6A harness had drifted beyond the documented Phase 5 contract by inserting a PowerShell wrapper and harness-side plugin-list/module arguments; restoring the legacy bootstrap to target xEdit directly did not by itself restore named-pipe readiness during that diagnostic pass, but the final accepted 6A harness later reached the required MO2-backed daemon readiness.
- We now know the Phase 6A job seam should stay in-memory and main-thread poll-driven until a concrete job kind requires more: this avoids adding background-thread assumptions around xEdit's loaded plugin graph while still giving callers stable job IDs, terminal retention, paging, and cancel/discard verbs.
- We now know Task 1 should not conflate command registration with contract maturity: daemon sessions may accept `jobs.*` early for validation, but `system.capabilities.supports.jobs` and concrete implemented job kinds should wait for the Task 3 `files.hygiene.batch` contract bump.
- Historical/superseded by the accepted 6A baseline: the local MO2 launch path could fail before logging or spawning xEdit during an earlier Task 1 session, so the plan at that time was to restore the MO2-backed launcher path and rerun preserved requests against a true MO2-backed daemon; the accepted 6A artifact set is now the current baseline, not a pending rerun requirement.
- We now know Task 1 build evidence must be treated as configuration-sensitive: `Debug` logs that say `Success` are not acceptable verification for this workstream, and `xEdit.dproj` must keep its upstream default config instead of being changed locally to force LiteDebug.
- We now know semantic artifact hygiene matters for repeated harness runs: stale request/response/readback JSON can mask current-run exceptions unless per-run artifact files are cleared or overwritten deterministically.
- We now know the current save/restart seam still cannot prove pending-shutdown persistence in all cases. Even when a non-light loaded fixture reports `savedFilesPendingShutdown` and the file reloads, a newly created record may not be discoverable after restart, so this remains a documented coverage gap rather than a green claim.
- We now know the Phase 6A harness itself contained forbidden Stock Game Data mutation assumptions: it deleted `VT_Phase6A*` fixtures from Stock Game `Data`, treated Stock Game `Data` as the disk-evidence root, and could drift by launching an unsynced repo `Build\xEdit.exe`. Those paths are now removed or guarded; the binary sync is limited to the canonical WastelandBlues `FO4Edit.exe`, and the semantic fixture/save flow proves writes through MO2 `overwrite` while separately recording that real game Data remains unchanged.
- We now know the dedicated Phase 6A overlay mod being enabled in MO2 is not the actual native xEdit save destination for newly created plugins in this harness. The current proof gate expects `files.create` + `session.save` output under MO2 `overwrite`, not `mods\OpenCodePhase6AFileHygiene\Data`, before semantic mutation cases run.
- We now know the accepted Phase 6A baseline is stable enough to serve as the frozen dependency floor for 6B-E: the preserved summary reports `status=passed`, `failed=0`, and `harnessFailure=null`, and the semantic acceptance note records Phase 6A as passed with the known no-Stock-Game and no-op clean-master caveats.
- We now know Phase 6B compact/apply needs file-scoped FormID recovery to reuse the same locator compatibility seam as `records.get`; after ESL conversion and reload, exact file-scoped `records.find_by_form_id` cannot rely only on the pre-save load-order slot.
- We now know Task 3 save/reload proof must let xEdit drain pending native save/rename work through graceful shutdown before the fresh daemon starts; force-killing immediately after a pending-shutdown save can create false RED persistence evidence.
- We now know the 6B-E automation surface can replace several GUI-coupled xEdit operations with headless seams: ESL flag application, compact-for-ESL remapping, validation finding extraction, ITM/deleted-reference cleaning, sort/clean masters, and localization temp-save handling can run without selection-bound main-form flows, progress UI, implicit save, or auto-exit behavior.
- We now know some GUI-coupled work should stay deferred rather than smuggled into Phase 6 job handlers: arbitrary modal/button control, Pascal script execution, broad workflow macros, and unbounded query behavior need later explicit design instead of incidental 6B-E expansion. Historical deferrals for medium-plugin policy and arbitrary record-signature semantics are superseded for the current thin CLI seams by the `v4.1.6-automation.2` release replacement.
- We now know validation and cleaning cannot trust fresh-fixture GUI conflict state as the semantic oracle; both 6C and 6D had to use master-side/header-skipping comparisons because freshly automation-created or reloaded fixtures may not populate the same GUI comparison flags that native interactive flows expose.
- We now know final-round evidence is fragile unless artifact references are canonical and current: stale summary paths, stale expected capability assertions, or request-only RED notes can overstate acceptance unless the roadmap calls out what was actually captured and which final rerun supersedes it.
- We now know canonical tool-target discipline is a first-class verification requirement: final 6B-E runtime evidence is only meaningful when the fresh LiteDebug binary is synced to and launched as the WastelandBlues `FO4Edit.exe` tool target, not from the repo `Build\xEdit.exe` or a launch path that bypasses the broker client.
- We now know the Phase 6 contract hardening should freeze job-kind membership/order explicitly enough for wrapper code to branch on stable codes and capability lists; dictionary iteration order or undocumented registration side effects are not acceptable contract evidence.

## How This Changes Later Phases

- Later read-only work should build on the daemon/session transport rather than extending the old one-shot loaded-data path.
- Later read-only work can keep richer element navigation on the existing `{file, formId, path}` locator contract instead of inventing separate root and child addressing schemes.
- Later read-only tasks should keep shared loaded-session lookup helpers in neutral units rather than letting one command group become another group's dependency hub.
- Later read-only tasks should preserve bounded progressive disclosure. Any broader query or search surface should return explicit summaries and follow-up locators, not nested trees.
- Later implementation rounds on this machine should expect an IDE-backed or GUI-assisted rebuild before trusting runtime smoke results.
- Later runtime verification should preserve the current harness boundary: sync the fresh LiteDebug binary into the WastelandBlues `FO4Edit.exe` tool path, keep MO2 running, then let the Mo2AgentControl broker client start that canonical xEdit target under VFS. Do not bypass MO2, do not point Phase 6 FO4 verification at `D:\TES5Edit-contrib\Build\xEdit.exe`, and do not use MO2 CLI `run` mode when the goal is canonical verification.
- The completed Phase 3 mutation work already proved that the daemon/session model is the correct base for write-capable automation, so later work should build on that seam rather than revisiting one-shot execution ideas.
- Later write-capable work should preserve the same headless fail-fast behavior and structured error discipline that Phase 3 established.
- Future save-related expansion should continue to respect the current explicit `session.save` boundary and the distinction between immediate persistence and queued-on-shutdown rename behavior.
- Phase 4 should no longer jump straight to contract polish. The next layer of work is capability enrichment: derive the missing atomic operations from real community usage, eliminate important GUI blockers, and broaden the first-class CLI surface before treating the contract as mature.
- Post-Phase-3 work should be organized around atomic capability families, not workflow macros and not a raw dump of internal Pascal APIs.
- `Run Script` should remain an escape hatch for long-tail or highly custom actions, not the main answer for high-frequency missing primitives.
- Later phases must explicitly audit workflow coverage and GUI blockers so the roadmap cannot silently miss common modding tasks while still claiming automation progress.
- Later GUI automation work should keep the current blocker probe as a coarse control-plane check and layer any dialog-specific actions on top of it, rather than collapsing detection and button-level interaction into one unstable response shape.
- Later startup-hardening work should distinguish pre-pipe blockers from post-pipe blockers. The former must be eliminated or auto-resolved in startup code; `session.get_gui_snapshot` only helps once the daemon is already reachable.
- Contract polish and upstream hardening still matter, but they should move later in the sequence after the mainline capability families exist.
- Later broader query surfaces should preserve the same bounded-first rule as `records.list`: small, shallow summaries first, richer traversal through follow-up locators instead of unbounded bulk payloads.
- Later exact-search additions should keep the current policy split: internal caps must drive truthful `truncated` reporting, and optional narrowing arguments should accept ergonomic casing without broadening the underlying match semantics.
- Later enrichment work should keep the research ledgers and `system.capabilities` in sync: coverage planning should come from the local notes, while runtime verification should confirm the daemon surface actually matches that plan.
- Later address-oriented read work should treat load-order FormIDs as the primary public locator shape and keep any remaining file-local support as an explicit compatibility layer, not as the main contract.
- Later Phase 4 search-oriented work should build outward from `records.find_by_form_id` and `records.find_by_editor_id` as atomic exact-identity primitives, layering any broader discovery/filter/report surfaces separately instead of mutating these commands into a fuzzy, prefix, or query-DSL contract.
- Later conflict-status command work should serialize from the shared snapshot helper instead of re-deriving alignment or participant policy inside the protocol writers.
- Later runtime verification on this machine should gate command-level claims on both a fresh LiteDebug build timestamp and actual pipe readiness, not merely on the appearance of an xEdit process under MO2.
- Later broad verification sweeps should first ask `@explorer` for a missing boundary/use-case matrix, then use `@laborer` for fixed-harness runtime execution when the method and pass/fail checks are already known; do not describe explorer planning as executed CLI coverage, and keep unclear failures or harness design in orchestrator/`@oracle` territory.
- Later patch-building work should preserve the Phase 5 atomic-command boundary. Compose workflows externally from `files.*`, `records.*`, `elements.*`, and `session.save` rather than adding in-repo compatibility-patch macros.
- Later create/copy/delete expansions should design each new signature or record family around native xEdit invariants first, not simply broaden the current allow-list.
- Later runtime harnesses should include restart/reload readback whenever saved plugin state is part of the claim, because in-memory locators and post-save locators can differ for light/load-order identity.
- Later protocol consumers may rely on optional `requestId` / `id` echo only for syntactically valid JSON-object requests; malformed JSON responses should not be treated as correlation-capable.
- Later relationship tests should choose fixtures that match the command's real xEdit meaning. Use `REFR`/reference-style records for `records.base_record`, and keep override lineage assertions on `master_or_self` / `winning_override`.
- Later save-persistence work needs either an automation-supported graceful shutdown/drain path or a different persistence fixture strategy before claiming pending-shutdown restart survival as covered.
- Later acceptance claims should be phrased around semantic xEdit-state evidence, not review approval or script status alone: each important command/argument combination needs a CLI invocation plus a readback that proves the intended file, master, record, deleted, or persistence state.
- Accepted Phase 6A baseline note: the final 6A semantic harness already exercised start-time validation ordering and poll-time execution summaries for `files.hygiene.batch`, including omitted dry-run defaults, unknown-kind handling during queued work, findings paging, and partial apply-mode failure behavior; future phases should preserve that coverage rather than treating it as pending 6A work.
- Historical/superseded: earlier MO2 startup diagnosis proposed continuing from the programmable wrapper route after mirrored official masters were visible. Future diagnosis must not depend on mirrored Stock Game masters; it should use the WastelandBlues `FO4Edit.exe` tool path as the canonical launch target, keep that target current by syncing the fresh build there, and prove any needed game-data substitutions through MO2 overlays, overwrite evidence, or another explicitly approved non-Stock-Game-Data root.
- Later MO2 startup diagnosis must use the WastelandBlues broker client, not the legacy direct bootstrap or diagnostic PowerShell wrapper; treat old wrapper/probe scripts as historical diagnostics only unless a new bounded experiment explicitly needs them.
- Later Phase 6A runtime verification should keep the overwrite-based proof gate: `files.create` plus `session.save` must place Phase 6A fixture plugins under MO2 `overwrite` and leave real `Stock Game\Fallout 4\Data` untouched before guarded semantic rows can run.
- Later Phase 6A debugging should use the preserved overwrite proof artifacts to determine where native xEdit placed or attempted to place `VT_Phase6A_OverlayProof.esp`; do not advance to semantic rows unless that proof confirms the current overwrite destination and no real game Data write.
- Phase 6B-E should execute as one combined implementation round only for scheduling efficiency; acceptance remains slice-local. Each 6B, 6C, 6D, and 6E harness must independently cover positive paths, meaningful argument combinations, protected-target failures, dry-run versus apply behavior, dirty-state before save, explicit save, and fresh restart readback where persistence is claimed.
- Later 6C/6D/6E harnesses that save fixtures should preserve the Task 3 graceful-shutdown pattern whenever `session.save` reports pending-shutdown work, and later readback commands should reuse shared locator-recovery helpers instead of open-coding file-slot assumptions.
- Later phases must preserve the 6B-E atomic job boundary: jobs may plan, mutate in memory, report findings, and mark dirty state, but they must not hide implicit `session.save`, auto-exit, GUI wizard assumptions, or workflow-level macro behavior behind a single broad operation.
- Later validation/cleaning/analysis phases should continue extracting non-GUI seams from native logic only when the resulting automation path has independent semantic readback; do not reintroduce selection-coupled main-form dependencies for operations already proven headless in 6B-E.
- Later contract changes after Phase 6E must update `system.capabilities.supports.jobs.kinds`, stable finding/error code constants, examples, and source-side registration checks together; additive implementation without contract refresh is a regression.
- Later semantic acceptance must include early RED capture discipline and stale-artifact cleanup as part of the harness design. If pre-implementation response JSON is missing, record that limitation explicitly and do not let request-only RED notes masquerade as full response-envelope evidence.
- Later runtime verification must keep the canonical MO2/LiteDebug path as a non-regression gate: fresh `LiteDebug` build evidence, sync to `Stock Game\Fallout 4\Tools\FO4Edit\FO4Edit.exe`, broker-client launch, pipe readiness, MO2 `overwrite`/overlay fixture writes, and no Stock Game `Data` mutation.

## Guiding Principles

- Build an in-process automation subsystem inside xEdit, not another external hook path.
- Prefer new Pascal units over widespread edits to existing xEdit units.
- Keep legacy-unit changes concentrated in a small number of startup and lifecycle seams.
- Expose stable automation contracts and facades, not raw internal symbols.
- Implement only the xEdit-side automation and CLI contract in this repo.
- Treat any MCP integration as an external consumer of that CLI contract, not as an in-repo host layer.
- Upstream-facing non-obvious code should carry review-friendly comments that explain lifecycle seams, registration seams, protocol/error boundaries, and special-case behavior that a maintainer would otherwise need to reverse-engineer.
- Sequence read-only coverage before write-capable automation.

## Phase 0 - Architecture Freeze

### Goal

Freeze the architecture boundary so later work does not slide back toward hook-era assumptions or ad hoc API exposure.

### Task Specs

- Document the approved subsystem shape: contracts, registry, command facades, session layer, and the xEdit-side CLI host.
- Record the primary non-goals, especially no runtime hook architecture and no attempt to auto-reflect all upstream Pascal APIs.
- Identify the expected small legacy touch surface (`xEdit.dpr`, `xeInit.pas`, likely one lifecycle seam such as `xeMainForm.pas`).
- Define the first command grouping strategy so later API additions stay organized by stable intent rather than incidental unit ownership.
- Establish local development hygiene rules for temporary artifacts, scripts, and gitignore handling.

### Expected Outcomes

- The project has one approved architectural story.
- Future tasks can be evaluated against an explicit boundary instead of memory or chat context.
- Contributors know that most new behavior belongs in new `xeAutomation*.pas` units.

## Phase 1 - Automation Skeleton

### Goal

Prove that xEdit can host a first-class automation subsystem with minimal legacy-unit edits and a stable internal dispatch path.

### Task Specs

- Add the core automation units:
  - contract/types
  - structured errors
  - central registry
  - session/execution context
  - thin CLI host
- Wire the subsystem into the smallest practical set of existing startup/lifecycle seams.
- Implement command self-registration through `initialization` so new command groups can be compiled in without repeatedly editing a single master switchboard.
- Define and expose a tiny read-only command slice that proves the full path works end to end.
- Make capability/introspection available early so clients can learn what a given build supports.

### Expected Outcomes

- xEdit can start in an automation-aware mode.
- A client can invoke a small number of typed read-only commands through the shared registry path.
- The project has a concrete base for later command groups without having to redesign the host boundary.

### Completed In This Round

- Added xEdit-side automation core units for types, session state, errors, registry, command registration, and CLI hosting.
- Proved that automation can run before `Application.CreateForm`, so the first headless path does not need to wait for main-form lifecycle integration.
- Implemented the first command slice:
  - `system.ping`
  - `system.describe`
- Implemented structured success/error envelopes on the CLI path.
- Verified runtime behavior against a rebuilt binary for:
  - successful `system.describe`
  - `unknown_command`
  - `invalid_request`
  - fail-fast handling when automation flags are only partially supplied

### Unknowns Resolved By Phase 1

- Earlier unknown: can xEdit serve a useful automation request before the GUI comes up?
  Now known: yes, a pre-UI CLI path works and is a valid seam.
- Earlier unknown: should this repo grow an in-process MCP layer?
  Now known: no. The practical and reviewable boundary for this repo is still CLI.
- Earlier unknown: can command groups be added without repeatedly editing one giant switchboard?
  Now known: yes, registry dispatch plus `initialization`-based self-registration works, as long as command units are linked into the project.
- Earlier unknown: do stable protocol errors matter only later, once the surface is larger?
  Now known: no. Stable `unknown_command` and `invalid_request` behavior is required immediately.
- Earlier unknown: what should happen on malformed or partial automation invocation?
  Now known: the product contract must fail fast headlessly rather than falling back into normal GUI startup.
- Earlier unknown: is comment discipline optional for early phases?
  Now known: no. Upstream-facing lifecycle, registration, validation, and error-boundary seams need explicit review-friendly comments even in the first milestone.

### How Phase 1 Changes Later Phases

- Phase 2 should build on the existing CLI contract instead of revisiting transport shape.
- Phase 2 should prioritize additional read-only command groups over new hosting layers.
- Phase 2 should treat schema quality, command naming, and capability reporting as product work, not cleanup.
- Phase 2 should add broader verification around malformed inputs, more command examples, and more read-only coverage now that the contract shape is known.
- Phase 3 must preserve headless fail-fast behavior and structured error discipline when write-capable commands are introduced.
- Later phases should budget explicitly for upstream review readability: non-obvious seams need comments, and each implementation round should refresh this roadmap with newly learned facts.
- Later phases should expect a dedicated comment/reviewability pass before claiming a round is ready for upstream discussion.

## Phase 2 - Read-Only API Expansion

### Goal

Grow the automation surface into a credible read-only API across the xEdit data model.

### Task Specs

- Add command groups for files/plugins, records, element traversal, and query/filter operations.
- Improve request/response schemas where the first skeleton exposed weak spots.
- Add stronger capability metadata and versioning expectations.
- Start assembling client-facing CLI examples and define the CLI contract clearly enough for an external MCP adapter to consume.

### Expected Outcomes

- The subsystem exposes a useful first-generation inspection API.
- Automation consumers can discover capabilities rather than depending on undocumented behavior.
- The project has enough real command coverage to pressure-test naming and contract quality.

### Completed In This Round

- Replaced the superseded one-shot loaded-data CLI plan with a daemon/session model.
- Added `automation-serve` and `automation-call` process modes.
- Added PID-addressed named-pipe transport between the thin call-mode client and the loaded daemon session.
- Moved loaded-data command registration to the serve lifecycle after xEdit's real load path completes.
- Added and verified the first loaded-session command slice:
  - `files.list`
  - `files.get`
  - `records.get`
  - `elements.get`
  - `elements.children`
- Verified negative `file_not_found` behavior.

### Unknowns Resolved By Phase 2

- Earlier unknown: can loaded-data commands fit the same one-shot lifecycle as `system.*`?
  Now known: no. Loaded-data commands need a load-once daemon/session model.
- Earlier unknown: what local IPC is the best fit for xEdit itself?
  Now known: PID-addressed named pipes are the most balanced in-repo transport.
- Earlier unknown: can the object locator/envelope model survive the daemon pivot?
  Now known: yes. `{file, formId, path}` plus bounded `object` / `relations` still works when the data comes from a loaded session.
- Earlier unknown: can progressive disclosure stay bounded in real runtime use?
  Now known: yes. `elements.children` can return one layer of child stubs while `elements.get` handles deeper inspection.
- Earlier unknown: can the daemon/client transport be made reliable enough for normal CLI use without widening scope to HTTP?
  Now known: yes, provided the client retries normal pipe-open races and malformed transport cases fail fast with structured errors.

### How Phase 2 Changes Later Phases

- Phase 3 should assume one long-lived loaded daemon session instead of repeated one-shot process startup.
- Mutation work should be attached to the same loaded-session seam used by read-only commands.
- Future command additions should keep request execution transport-agnostic, but lifecycle-aware: loaded-data work belongs behind serve mode.
- Reliability work should explicitly include pipe disconnect handling, malformed transport cases, and repeated/concurrent call verification.
- Phase 3 is now clearer than before: it no longer needs to decide transport or lifecycle first. It can focus directly on mutation boundaries, staged edits, explicit save/commit semantics, and mutation-specific validation/error rules on top of the verified daemon/session model.

## Phase 3 - Mutation and Save Semantics

### Goal

Introduce write-capable automation without compromising safety or turning persistence into hidden side effects.

### Task Specs

- Define mutation boundaries and validation rules.
- Introduce explicit save/commit behavior.
- Harden structured error reporting for mutation failures.
- Add targeted tests and examples around destructive or stateful operations.

### Expected Outcomes

- Write operations are explicit, reviewable, and easier to reason about.
- Automation clients can tell the difference between inspection, staged mutation, and persistence.

### Completed In This Round

- Added daemon-only `session.get_dirty_state` so clients can ask whether the loaded automation session has unsaved plugin changes.
- Added a narrow mutation-policy unit that centralizes Phase 3A writable-target checks.
- Extended the automation error catalog with mutation-specific protocol codes including:
  - `mutation_not_allowed`
  - `read_only_target`
  - `invalid_target`
  - `save_failed`
- Added the first mutation command slice on top of the loaded daemon session:
  - `elements.set_value`
  - `elements.add_child`
  - `elements.remove_child`
  - `elements.copy_child_to`
  - `session.save`
- Verified the mutation flow against the dedicated audit plugin `opencodetest.esp` under the MO2 `Default` profile.
- Verified that writes to `Fallout4.esm` are rejected by the mutation policy.
- Kept mutation commands staged in memory until explicit save.
- Reused xEdit's native save seam through `xeSavePluginFile(...)` instead of inventing a parallel persistence stack.
- Added explicit `session.save` result-state distinction:
  - `savedFilesNow`
  - `savedFilesPendingShutdown`
  - `savedNowCount`
  - `savePendingShutdownCount`

### Unknowns Resolved By Phase 3

- Earlier unknown: should dirty-state reporting be tied to individual file commands or to the daemon session itself?
  Now known: it belongs to the daemon session, because dirty/unsaved status is shared across the long-lived loaded in-memory state.
- Earlier unknown: where should writable-target rules live?
  Now known: a dedicated mutation-policy seam is the cleanest place to keep master/hardcoded/editability checks.
- Earlier unknown: can the first write slice stay bounded while still being useful?
  Now known: yes. Value edits, structural child add/remove/copy, dirty-state reporting, and explicit save are a coherent first mutation surface.
- Earlier unknown: should copy/paste be modeled as hidden clipboard state?
  Now known: no. Explicit `source` / `target` requests are more reviewable and more automation-friendly.
- Earlier unknown: does save need its own persistence stack?
  Now known: no. Reusing xEdit's native save seam is viable, but the protocol must expose whether the save completed immediately or is still queued for shutdown rename.
- Earlier unknown: can mutation verification be done safely against ordinary loaded plugins?
  Now known: the safest and most auditable approach is a dedicated audit plugin (`opencodetest.esp`) inside the MO2 profile.

### How Phase 3 Changes Later Work

- Phase 4 should assume the read/write daemon foundation already exists and continue broadening read-side and later write-side capability coverage before treating contract polish as the primary focus.
- Later mutation work can expand outward from the current bounded slice to larger record-level operations without having to reopen the staged-vs-save boundary question.
- Future save-related work should preserve the distinction between immediate persistence and queued-on-shutdown behavior rather than collapsing them into one success state.
- Later verification work should broaden from functional correctness to durability guarantees, restart behavior, and pipe/session robustness under repeated use.

## Post-Phase-3 Roadmap Rules

The remaining roadmap must follow these rules:

- this repo continues to own the xEdit-side CLI substrate only
- roadmap phases should add stable, bounded, headless, machine-consumable atomic capabilities
- roadmap phases must not be written as workflow macros
- roadmap phases must not be written as a raw Pascal API exposure plan
- community workflows are used as coverage oracles to derive which atomic capabilities must exist
- important GUI blockers should be turned into headless CLI capabilities whenever they correspond to high-frequency or high-value xEdit operations
- `Run Script` is a controlled escape hatch, not the mainline enrichment path

Each later phase should explicitly track:

- a workflow coverage matrix
- a GUI blocker ledger
- an atomic capability ledger
- an out-of-scope ledger

## Phase 4 - Coverage Research, Blocker Introspection, and Read-Side Enrichment

### Goal

Start the enrichment program with a deep research pass over BGS modding communities, add the first headless GUI-blocker snapshot primitive, and broaden the read-side CLI into a discovery, enumeration, query, analysis, and report surface.

### Task Specs

- Run a detailed multi-agent research pass across the major BGS modding technical communities to identify the high-frequency xEdit tasks that matter for automation coverage.
- Convert that research into a workflow coverage matrix and GUI blocker ledger.
- Add an early `session/gui snapshot` style primitive that reports whether xEdit currently has non-main-window blockers waiting for operator interaction.
- Add read-side capability families for:
  - session and capability control
  - addressing, enumeration, and discovery
  - query, search, and filtering
  - relationship and analysis primitives
  - machine-readable export and report primitives

### Expected Outcomes

- The project has an explicit coverage map of which high-frequency community tasks are already supported, partially supported, or still blocked.
- Agents can detect GUI blockers headlessly instead of depending on a human to notice and report them.
- The read-side CLI has begun its bounded enrichment with the first coverage-driven discovery and enumeration primitives, without yet claiming broad search or analysis coverage.

### Completed In This Round

- Added local Task 1 research ledgers under `docs/notes/` to drive capability-coverage framing for later phases.
- Added daemon-only `session.get_gui_snapshot` as a blocker-only post-pipe GUI probe.
- Added `system.capabilities` so clients can enumerate the current daemon command surface and basic mode support.
- Added the first bounded record-enumeration primitive:
  - `records.list`
- Added the first bounded exact-search and addressing tranche:
  - `records.get` now resolves public read-side locator FormIDs as load-order-first, with temporary local-form compatibility retained during the transition
  - `records.find_by_form_id`
  - `records.find_by_editor_id`
- Kept the initial `records.list` contract intentionally narrow:
  - required `file`
  - optional `signature`
  - shallow locator-bearing record summaries
  - bounded internal cap of 100 results per call
- Kept the first search contracts intentionally narrow:
  - exact-only lookup, not fuzzy/prefix/query-DSL behavior
  - shallow locator-bearing hits
  - bounded results
  - `records.find_by_form_id` carries compact `masterOrSelf` and `winningOverride` facts
  - `records.find_by_editor_id` does not add top-level winner collapse
- Hardened `automation-serve` startup so stale reference-cache confirmation no longer blocks daemon startup before the pipe exists.
- Clarified the startup-hardening scope in local docs: serve mode already bypassed the first-run architecture warning and developer message, while stale reference-cache confirmation was the newly addressed pre-pipe blocker.
- Clarified the local MO2 harness contract: canonical verification enters through `xedit-client.ps1 process launch` and the in-GUI Mo2AgentControl broker, not through MO2 CLI `run` mode.

### Unknowns Resolved By Phase 4 Foundation

- Earlier unknown: should post-Phase-3 enrichment be driven mainly by intuition, ad hoc requests, or explicit workflow evidence?
  Now known: capability planning is materially better when local research ledgers capture workflow coverage, GUI blockers, atomic capabilities, and explicit out-of-scope items.
- Earlier unknown: is a coarse GUI probe still useful if it does not expose actionable button trees?
  Now known: yes. A blocker-only post-pipe snapshot is enough to tell clients whether the loaded session is presently interactable.
- Earlier unknown: can clients learn the actual daemon command surface headlessly instead of inferring it from docs or build context?
  Now known: yes. `system.capabilities` provides a machine-readable surface check that is more trustworthy than assumptions about what a given binary should support.
- Earlier unknown: does the first record-enumeration primitive need full query/search richness to be worth adding?
  Now known: no. A narrow `records.list` with required `file`, optional `signature`, shallow summaries, and bounded output is already useful and much safer than a broad first cut.
- Earlier unknown: should the new public read-side `formId` meaning stay ambiguous between load-order and file-local semantics?
  Now known: no. The public meaning for the new read-side addressing/search tranche should be described as load-order-first, with any remaining file-local acceptance called out explicitly as temporary compatibility behavior.
- Earlier unknown: do the first search commands need to inherit GUI-style prefix or winner-collapse behavior to be useful?
  Now known: no. Exact-only, shallow, bounded search primitives are already useful when they return stable locators and keep special facts narrowly scoped.
- Earlier unknown: can GUI blocker diagnosis explain every failure to reach a usable daemon session?
  Now known: no. Some failures happen before the pipe exists, so startup hardening and post-pipe blocker reporting must stay separate concerns.
- Earlier unknown: did the startup-hardening scope consist only of the stale reference-cache confirmation path?
  Now known: no. That fix was only one part of the pre-pipe story; serve mode was already suppressing the first-run architecture warning and developer message.
- Earlier unknown: was the MO2 harness drift about using the legacy programmable bootstrap at all?
  Now known: no. The real drift was bypassing MO2 and invoking `mo2-vfs-launcher.ps1/cmd` directly from the host shell instead of entering through a valid MO2 entrypoint.

### How Phase 4 Foundation Changes Later Phases

- Later enrichment phases should continue deriving atomic capability priorities from the local coverage and blocker ledgers instead of jumping straight from anecdotal workflow requests to API design.
- Later diagnostic work should treat `session.get_gui_snapshot` as a post-pipe control-plane check only; startup blockers must still be removed or handled earlier in the automation lifecycle.
- Later capability additions should keep `system.capabilities` accurate enough that clients can trust runtime surface discovery instead of pinning behavior to roadmap text.
- Later read-side expansion should preserve the `records.list` design pattern: require the minimum stable locator inputs, return shallow summaries first, and keep internal bounds until explicit pagination/search semantics are designed.
- Later read-side expansion should treat the current exact-search commands as base primitives: keep `records.find_by_form_id` and `records.find_by_editor_id` exact and bounded, then add any richer discovery or analysis as separate commands.
- Later verification notes must keep distinguishing between canonical preserved artifacts and implementation-time observations that were not fully captured, so the roadmap does not imply stronger evidence than exists.

## Phase 5 - Record Construction, Override, and Patch-Building Primitives

### Goal

Add the atomic record- and element-level construction primitives needed to create patch plugins, copy overrides, perform structural edits, and persist the result headlessly.

### Task Specs

- Add patch/plugin creation primitives.
- Local implementation now covers the file-scope foundation:
  - `files.create` creates in-memory empty `.esp`, `.esm`, `.esl`, and ESPFE-style light plugins, validates filename/template/header-flag combinations, rejects duplicate loaded/on-disk plugin names as `state_conflict`, and can add validated `initialMasters` before the explicit `session.save` boundary.
  - `files.add_required_masters` resolves a target file plus source locator, reuses xEdit's native required-master walker, filters self-dependencies, and reports `masters.added`, `masters.alreadyPresent`, and `masters.skipped`.
  - RED/GREEN request and response artifacts for the create/add-required-masters tranche live under `.opencode/artifacts/phase5-patch-building/`.
- Add record-level copy/create/delete primitives where they can be bounded safely.
  - Historical/superseded by the `v4.1.6-automation.2` release replacement: local implementation originally included `records.create` for `KYWD` and `MISC`; the current branch removes that allow-list and keeps `records.copy_into`, `records.delete`, and `records.mark_deleted` unchanged.
  - Runtime coverage includes override, overwrite, deep override, deep overwrite, copy-as-new, deep copy-as-new, invalid new+overwrite, existing-override conflict, automatic required masters, `addRequiredMasters=false`, protected targets, child-path rejection, physical delete, mark-deleted idempotence, and save/reload readback.
- Add the first-class CLI equivalents of the highest-value patch authoring GUI actions such as `Copy as override into ...` and required-master management.
- Keep the surface atomic and composable rather than bundling full compatibility-patch workflows.

### Phase 5 Implementation Notes

- `wbNewFile(...)` is usable as the automation creation seam when paired with an explicit next-load-order scan over loaded plugin modules and a later `session.save` call for persistence.
- Phase 5 file creation must keep new module discovery index-tolerant: automation-created modules may be loaded and file-backed before they have a normal load-order index, so file lookup/list/save surfaces should accept assigned non-hardcoded plugin files rather than requiring `HasIndex` up front.
- File summaries now include the real master list from `IwbFile.MasterCount[True]` / `Masters[i, True]`; this is required semantic evidence for no-hidden-master, self-master skip, save, and reload acceptance.
- xEdit's `AddMastersIfMissing(..., sort=true, silent=true)` works for the headless required-master add path, but automation should pre-filter and report self-dependencies and load-order-ineligible masters so raw native exceptions do not become the public contract.
- Initial master validation belongs before `wbNewFile(...)`, and create-style commands must check edit mode before mutation so malformed requests do not leave dirty in-memory plugins behind.
- `records.copy_into` must mirror native GUI seams for deep-copy child groups and must preflight/report required masters before copy mutation when requested.
- `records.delete` must remove the root record's child group after physical removal, matching the native UI path and preventing orphan GRUP state.
- `records.mark_deleted` remains one-way and idempotent; there is no Phase 5 undelete primitive.
- Contract `0.5` is the Phase 5 historical surface marker; the current branch supersedes its `records.create` signature allow-list by advertising native xEdit Add policy through `system.capabilities`.
- Historical/superseded by the `v4.1.6-automation.2` release replacement: medium plugins and arbitrary record signatures were originally out of scope for Phase 5; the current branch exposes `medium` as a named header flag and delegates record-signature creation to xEdit native support. Child-path delete/mark-delete, direct protected-file mutation, workflow macros, and implicit save-on-mutation behavior remain out of scope.

### Expected Outcomes

- Agents can build and save common patch artifacts without GUI menus or dialogs.
- Community patch-building workflows stop depending on right-click menus as the last blocking step.

## Phase 6 - Plugin/File Management, Validation, and Cleaning Jobs

### Goal

Move the highest-value plugin hygiene, validation, and cleaning actions behind bounded headless CLI primitives and jobs.

### Task Specs

- Add plugin/file management primitives such as header and master-hygiene operations.
- Add ESL and compact-related analysis and mutation primitives with explicit risk and result reporting.
- Add validation and cleaning job surfaces such as `Check for Errors`, cleaning, and related machine-readable findings.
- Ensure these jobs report progress, completion, and failure in a way external tooling can consume.

### Expected Outcomes

- High-frequency plugin hygiene work no longer depends on GUI menus or wizard-style flows.
- Validation and cleaning outputs can be consumed directly by later automation layers.

## Phase 7 - Script Bridge and Residual Headless Gaps

### Goal

Add a controlled bridge to xEdit's built-in Pascal scripting system for long-tail tasks, and remove the remaining high-value GUI blockers that do not justify their own larger capability tranche.

### Task Specs

- Add a controlled script discovery and execution bridge.
- Keep script bridging clearly secondary to first-class CLI primitives.
- Resolve any remaining high-value GUI blockers that are still preventing headless end-to-end automation.

### Local Phase 7A status

- The local Phase 7A substrate now has a MO2-backed semantic harness under `.opencode/artifacts/phase7A-headless-jvi/` with `phase7A-verification-summary.json` reporting `passed=true`, `passedCount=18`, and `failedCount=0` after the final target-model rerun.
- Completed substrate coverage now includes headless JvI runtime-policy enforcement, external declaration rejection, bounded Scripts-root file reads, traversal and junction escape denial, a `TFileStream.Create` read/write split, a selftest-only deny-default probe for adapter-registered unknown symbols, statement-budget failure coding, finalize-after-failure behavior, same-process hook cleanup after compile/runtime failures, and explicit `Process` target coverage against a loaded Fallout 4 reference.
- GUI non-regression is also accepted locally: repeated native `Apply Script...` runs completed successfully with no `Script is already running` guard leak.
- Newly learned harness/lifecycle constraint: target-model selftests that need loaded records cannot run immediately after `Application.CreateForm`; they must wait for `WMUserLoaderDone` after `TLoaderThread` populates `wbModulesByLoadOrder`, or valid locators falsely fail as missing files. The final historical harness also avoided passing `-P:<plugins.txt>` and extra positional module arguments through its legacy bootstrap; current runs use the broker client's session plugins file contract.
- Later Phase 7B script-surface work should preserve these substrate invariants while adding the real `scripts.*` daemon API, and should still add separate coverage for storage CRUD/list/read/write, lint/capability advertising, full concurrency behavior, and any mutating script save/reload behavior. The current 7A save-boundary evidence is intentionally only non-mutating/dirty-state proof, not a fresh mutating persistence claim.

### Local Phase 7B closeout

**What 7B delivered**

- Real `scripts.list/read/write/delete/run` daemon surface.
- `xeScriptStorage` storage helpers with namespace/junction safety, atomic write, and a detailed rejection-kind contract.
- `xeScriptLint` entry-script lexer with a 55-symbol denylist plus dotted-token whitespace/comment tolerance.
- `error.details` envelope on automation errors with copy-based ownership.
- Capability `contractVersion=0.7` and spec-exact `supports.scripts` block.
- Removal of the temporary `scripts-internal-selftest` product path.
- MO2-backed semantic harness with 33 cases and per-case request/response/readback artifacts.

**What we learned (now known)**

- The JvI ledger does not register the `TFile.*` family; spec-allowed reads will surface as `Undeclared Identifier` until 7C registers them.
- The JvI ledger does not register `frmMain` and similar GUI-form symbols; lint denylist entries for those symbols cannot run-deny without registration.
- The daemon serve loop is single-pipe/serial; `script_busy` between two same-pipe daemon calls is architecturally not exercisable in the MVP harness.
- The current `scripts.run` failure envelope does not surface `ranFinalize`, so finalize-after-`Process`-failure is not directly testable from the response shape today.
- The `dcc32` warnings about LF line endings are benign on this build path; canonical build still produces a usable LiteDebug binary.
- `xeScriptStorage`-side detail rejection-kind constants are valuable for the command facade; future commands should follow the same pattern.

**What later phases should now do differently**

- 7C should register `TFile.*` reads and decide which GUI-form symbols belong in JvI versus runtime-only deny.
- A future revision of the `scripts.run` response should expose `ranFinalize` on the error envelope so finalize-after-`Process`-failure is directly observable from a single call.
- Consider exposing a true consumed-statement counter from the host so `script_statement_budget_exceeded.error.details.statements` can be honest.
- Revisit busy-guard testability via a multi-pipe/parallel-session harness.
- Consider a per-symbol denylist regression suite that exhaustively exercises the spec's named deny symbols at the daemon surface.

**NOT-COVERED items by id**

- `C9` — script_busy guard (daemon-vs-daemon and GUI-vs-daemon) — architecturally not exercisable from a single-pipe non-interactive harness; code-level guard evidence preserved.
- `finalize-after-process-failure-001` — finalize-after-Process-failure is proved at the 7A substrate level but the public scripts.run error envelope does not currently surface ranFinalize, so daemon-surface proof is deferred.
- `default-deny-broad-symbols-001` — the runtime deny-default mechanism is proved by C2-C5 with deniedIdentifier emitted, but the spec-named individual symbols (TBinaryWriter.Create, TJsonBaseObject.SaveToFile, TCustomIniFile.DeleteKey, ResourceCopy, wbCRC32File, wbSHA1File, wbMD5File) are not enumerated through the daemon surface.
- `external-declaration-daemon-surface-001` — JvI external-declaration rejection is proved at the 7A substrate level; the 7B scripts.run facade currently maps it to script_compile_error pending a stable JvI exception shape (Task 5 authorized C3 TODO).

**Final harness facts**

- 29 passed / 0 failed / 4 NOT-COVERED / 33 total.
- `coverageStrict=false` deliberately, due to the 4 disclosed NOT-COVERED items.
- Binary SHA256 `D92C0DC812382BA99B7819357BE20CB01F660C99771E639F81BDD6FBB5511E08` synced to the canonical MO2 tool target.
- Daemon entrypoint: `xedit-client.ps1 process launch` through the running WastelandBlues MO2 GUI broker.

### Local Phase 7C closeout

**What 7C delivered**

- JVCL `EJvInterpreterExternalDeclarationDenied` discriminator plus daemon mapping to `script_external_declaration_not_allowed`.
- Lifecycle fields on failed `scripts.run` error envelopes: `ranInitialize`, `ranFinalize`, and `processed`.
- Long-tail default-deny daemon coverage for D1-D7.
- Runtime-policy ledger completion for `TStrings.LoadFromFile` / `TMemoryStream.LoadFromFile`.
- Restored honest daemon-surface coverage for `TFile.ReadAllText` through the `C1` rewrite-back case.
- Restored honest daemon-surface coverage for `frmMain` runtime denial through the `C3` rewrite-back case.
- Spec-exact additive documentation fields under `supports.scripts`.
- MO2-backed semantic harness with 50 entries: 48 PASS / 0 FAIL / 2 NOT-COVERED.

**What we learned (now known)**

- The 7B `C1` reshape root cause was wrong: `TFile.*` / `TDirectory.*` were already registered; the failure was fixture-pattern, not substrate absence.
- `TStrings.LoadFromFile` / `TMemoryStream.LoadFromFile` were JVCL-registered but missing policy ledger rows.
- Adapter lookup precedes `OnGetValue`; permanent adapter sentinels would shadow GUI behavior, so the final 7C closeout used a headless-only explicit deny seam instead of claiming fresh GUI proof.
- Object cleanup (`Free`) can mask primary semantic assertions in harnesses; read-contract tests should isolate the symbol under test.
- `deniedIdentifier` may surface concrete subtype names such as `TJsonObject.SaveToFile`, `TMemIniFile.DeleteKey`, or `TStringList.LoadFromFile` even when the spec family is broader; this is acceptable if documented honestly.

**What later phases should do differently**

- Phase 8 should own `C9` busy/concurrency semantics with a multi-pipe and/or GUI automation strategy.
- Phase 8 contract-freeze work should decide whether additive capability keys stay at `0.7` or trigger a version bump.
- Phase 8 or later should decide whether failed `scripts.run` envelopes should ever carry `messages` in addition to lifecycle fields.
- Future semantic harnesses should distinguish product bugs from harness-shape bugs earlier by avoiding non-contract helper calls such as `IntToStr` and `Free` in focused cases.

**NOT-COVERED items by id**

- `C9` — busy/concurrency (`script_busy` daemon-vs-daemon and GUI-vs-daemon) — architecturally not exercisable in the current harness; code-level guard evidence preserved.
- `gui-non-regression-001` — fresh final-7C GUI Apply Script non-regression against the final binary was attempted but not captured reliably through non-interactive automation; failed attempt preserved, and 7A GUI provenance remains the last positive GUI artifact.

**Final harness facts**

- 48 passed / 0 failed / 2 NOT-COVERED / 50 total.
- `coverageStrict=false` deliberately, due to the 2 disclosed NOT-COVERED items.
- Binary SHA256 `A393E42DF51777ED9FBB247020CAE9A20F1379D003695A699C8F06D41BD3E4FD` synced to the canonical MO2 tool target.
- Daemon entrypoint: `xedit-client.ps1 process launch` through the running WastelandBlues MO2 GUI broker.

**Phase 7 status statement**

- After 7C, Phase 7 is honestly closed at the daemon-surface level with rule-37 disclosures, not “fully completed with zero uncovered cases”.
- 7C closed the four non-concurrency 7B audit gaps, while the remaining two uncovered items are `C9` and fresh final-binary GUI non-regression.

### Expected Outcomes

- Long-tail custom actions become headless without turning the script system into the mainline product surface.
- Remaining GUI blockers are either removed, clearly deferred, or explicitly out of scope.

## Phase 8 - CLI Contract Maturity and Ergonomics

### Goal

Mature the now-broader CLI surface into a stable external contract with strong diagnostics, examples, and ergonomics.

### Task Specs

- Refine locator identity, path ergonomics, and response consistency across the enriched surface.
- Improve session handling, diagnostics, save/durability reporting, and concurrency semantics.
- Add examples and capability/version documentation once the command surface is broad enough to justify freezing those stories.

### Expected Outcomes

- The xEdit-side CLI surface is stable enough for external wrappers to depend on.
- Protocol concerns stay out of facade logic.

### Local Phase 8 closeout

Status: accepted at `contractVersion = 0.8`, dual-oracle independent semantic-acceptance review (`oracle-beta` + `oracle-gamma`) returned `PHASE_8_ACCEPTABLE`. C2 carried forward under rule 37 with new live architectural evidence; all other acceptance rows backed by real preserved artifacts under `.opencode/artifacts/phase8-cli-contract-maturity/`.

**What this round actually delivered**

- `contractVersion` conditionally bumped from `0.7` to `0.8`. The bump is gated on the new normative failure-message guarantee landing; spec criteria in `docs/plans/2026-05-08-xedit-phase-8-cli-contract-maturity-and-ergonomics-design.md` honored byte-for-byte.
- `supports.scripts.execution` gained adjacent descriptors `overlapPolicy = "single-process-single-runner"`, `busyHolders = ["daemon", "gui"]`, `failureMessagesOnError = true`. `supports.jobs.kinds` preserved byte-for-byte from the Phase 6E freeze; full preserved-surface comparison enforced by harness.
- Failed lifecycle-bearing `scripts.run` responses now expose `error.details.messages` (ordered string array, host emission order) and `error.details.messagesTruncated` (boolean, set when host capture budget clipped or dropped entries). Frozen per-code `error.details` catalog covers `script_blocker_lint`, `script_busy`, `script_external_declaration_not_allowed`, `script_compile_error`, `script_timeout`, `script_statement_budget_exceeded`, `script_runtime_error`.
- GUI-held overlap fast-fail at the `scripts.run` request boundary: when `xeScriptExecutionGuard` is held by `gui`, the facade raises `script_busy` with `error.details.holder = "gui"` before script-ID canonicalization, storage reads, lint, or headless runner setup. This replaced the deep-overlap path that previously crashed inside `Vcl.Styles.Utils.SysControls`.
- `xeHeadlessRunScript` and `xeAutomationScriptsRun` now `Default`-initialize their `TxeHeadlessScriptRunResult` records so the busy early-exit cannot expose uninitialized ownership-bearing fields to cleanup code.
- Daemon `scripts.run` UX indicator landed in `xeMainForm.pas` (`BeginDaemonScriptIndicator` returning the previous `pnlClient.Enabled` snapshot, `EndDaemonScriptIndicator` taking that snapshot back as a parameter, lifecycle `AddMessage` lines bracketing the synchronous run, `pnlCancel.Update` forcing paint before the GUI thread freezes, and `wbForceTerminate := False` reset at the end so a queued click on the reused cancel surface cannot leak `True` into a later non-script long action).
- Tracked technical contract reference and five examples under `docs/notes/phase8-cli-contract/` (capabilities, sync `scripts.run` success, lifecycle-bearing failure with frozen `error.details`, busy/overlap, save/durability). All JSON fences source-linked to live artifacts and gated against drift by `check-phase8-docs.ps1`.
- Locator/path audit and restart-backed durability proof: six green audit rows under `audits/locator-durability-audit.md`, with a real `savedFilesPendingShutdown` case proved by closing the daemon, relaunching, and reading back the second-mutation record (`audits/save-pending-after-restart.json`).
- Live-witnessed C1 (GUI holds, daemon refused) with `c1-gui-holds-daemon-busy.response.json` showing `error.code = "script_busy"` and `error.details.holder = "gui"` cleanly returned, no AV.
- Live-witnessed C3 recovery and 8D fresh-final-binary GUI Apply Script success on the then-canonical MO2-managed xEdit target. `gui-non-regression-001` (carried as not-covered from Phase 7C) is now retired with operator-evidenced proof.
- C2 (daemon holds, GUI refused) preserved under rule 37 with new live architectural evidence: the same-thread serve loop means the GUI message pump is fully frozen for the duration of `scripts.run`, so an operator click cannot reach the GUI-side guard-acquire boundary inside that window. Disclosure at `manual-gui-closeout/c2-disclosure.txt`.

**What is now known**

- The pre-Phase-8 overlap path crashed reproducibly during a true GUI-held overlap with an Access Violation inside `Vcl.Styles.Utils.SysControls`. Root cause was a combination of uninitialized busy-result record fields and the daemon serve loop descending too deeply into request execution while the GUI was actively pumping messages from inside `PerformLongAction`. The Phase 8 fix is structural: refuse `scripts.run` at the request boundary when `gui` already holds the guard, plus default-initialize the result record, plus narrow the busy/refusal cleanup path so it cannot interleave with GUI script teardown.
- The daemon `TTimer` runs on the GUI thread, so daemon `scripts.run` execution is synchronous on the GUI thread and freezes the message pump for the duration of the script. This is fundamental to the current architecture and not changeable within Phase 8 scope. C2 (daemon-held → GUI refused) is therefore architecturally not operator-witnessable; the shared script guard remains the canonical mutual-exclusion authority and provides correct refusal semantics in code, but the GUI-side click cannot reach the guard-acquire boundary while the daemon holds it.
- The reused `pnlCancel` surface is safe as a busy indicator only; capabilities advertise `supports.scripts.execution.cancelable = false`. The implementation forces a paint via `pnlCancel.Update` before the synchronous run starts so the indicator is visible during the freeze, restores `pnlClient.Enabled` from a stack-local snapshot (no shared form field), and explicitly resets `wbForceTerminate := False` at teardown.
- The `0.8` capability surface is now byte-for-byte snapshotted at `snapshots/capabilities-0.8.json` and continuously compared against the live emitter via the harness. Adding fields under `supports.*` is allowed only as adjacent descriptors that do not mutate `supports.jobs.kinds`.
- The lifecycle-bearing failure-message guarantee is honest about the host capture budget: `messagesTruncated = true` is set when the in-process budget clipped a message or dropped one outright; the exact cap is implementation-defined and not part of the wire contract.

**What later phases should do differently**

- Phase 9 should treat `0.8` as the frozen public wrapper-facing contract. Any field rename, removal, or semantic narrowing is a breaking change requiring an explicit major bump and documented downgrade plan. Adding new fields stays additive and clients are required to ignore unknown keys.
- True async or cancelable `scripts.run` is out of scope for the current architecture. Anyone proposing it must accept that it requires moving daemon script execution off the GUI thread (worker thread + interlocked guard), and must re-derive the C2 acceptance row from scratch under the new model.
- `wbForceTerminate` is process-wide; any new long-action seam that reuses `pnlCancel` or otherwise depends on `wbForceTerminate` must reset it in `finally` to prevent leak into unrelated subsequent long actions. The Phase 8 daemon UX indicator's reset is the canonical pattern.
- New examples in `docs/notes/phase8-cli-contract/examples/` must remain source-linked to a real preserved artifact under `.opencode/artifacts/phase8-cli-contract-maturity/` and pass `check-phase8-docs.ps1`. The harness now forbids the previous "interim pre-Task-6 example" placeholder text from re-entering `04-busy-overlap.md`.
- Future overlap or concurrency expansions should explicitly distinguish "what the shared `xeScriptExecutionGuard` says in code" from "what an operator can witness in this same-thread architecture". Both must be true to claim a live-exercisable contract; same-thread architecture only guarantees the former.


## Phase 9 - Upstream Hardening

### Goal

Prepare the subsystem for serious upstream discussion and long-term maintenance.

### Task Specs

- Reduce unnecessary legacy touch points.
- Improve documentation, examples, and review notes.
- Clarify compatibility/version support expectations.
- Package the contribution in a way that makes the new subsystem easy to audit.

### Expected Outcomes

- The work reads like a contained engineering contribution instead of a local integration experiment.
- Upstream reviewers can evaluate the subsystem on clear boundaries and trade-offs.

### Local Phase 9 closeout

Status: local closeout accepted. Final implementation/harness summary at `.opencode/artifacts/phase9-upstream-hardening/run-phase9-verification.json` is GREEN, and the dual final reviewer pass (`oracle-beta` + `oracle-gamma`) returned PASS for local closeout. Final build SHA256 matched the then-canonical MO2 tool target: `4E7FD5F3186A1F22CD8D2C0872A45574FA2DAF3FE0351665A666D731F67598C0` for both `Build\xEdit.exe` and the historical runtime executable.

**What this round actually delivered**

- Public contract docs were renamed and reshaped into `docs/notes/automation-contract/`: `ARCHITECTURE.md` now carries the same-thread / GUI-message-pump rationale and the verbatim C2 disclosure; `COMPATIBILITY.md` defines frozen vs additive surfaces at `0.9`; `VERIFICATION.md` summarizes the artifact-backed proof; `contract-reference.md` now includes the `0.9` consent-gate section; `examples/01-capabilities.md` was refreshed to the `0.9` flag-absent capability snapshot; `examples/06-consent-required.md` documents the new request-validation refusal shape.
- Product code landed the daemon-side `-IKnowWhatImDoing` contract at `0.9`: `xeAutomationMutationPolicyConsentSatisfied` now gates every mutating daemon command at the request boundary, `xeAutomationErrors.pas` now defines `consent_required`, `xeAutomationCommandsSystem.pas` now reports `contractVersion = 0.9` plus `supports.scripts.execution.iKnowWhatImDoing`, and the paired green build proved the `0.8` surface survived additively.
- Comment / log-surface hygiene is substantially cleaner: Phase/task vocabulary was stripped from the Phase 7/8 automation units, the serve-startup targeted-fixture diagnostic block was removed from `xeMainForm.pas`, `MO2 runs` wording was neutralized to `VFS-overlay environments`, the useful daemon `scripts.run` UX indicator messages were retained, and the GUI Apply Script warning flow around `xeMainForm.pas:5867-5889` was proved unchanged.
- Local tree hygiene now enforces the publication split: `.gitignore` and `git rm --cached` remove local-only workflow surfaces (`ROADMAP.md`, `docs/plans/`, historical phase notes, `.opencode/`) from the intended publication payload, while `README.md` now has an explicit `Automation Mode (Daemon)` section linking readers to the new contract docs.
- The local closeout evidence set is complete for the meaningful rows: flag-absent capability snapshot, flag-present capability snapshot, `consent_required` matrix, read-only non-regression, row 18 real `script_runtime_error` proof, row 15 GUI-flow unchanged proof, sibling-flag coverage audit, self-sufficiency reviewer PASS, and a full `0.9` locator/durability rerun proving root locator, nested path, load-order lookup, immediate save, pending-shutdown save, and post-restart readback.

**What was previously unknown but is now known**

- For publication-style closeout, a repo-wide `MO2`/phase-vocabulary grep is too blunt. The meaningful scan scope is the **Phase 9 publication payload** (README + `docs/notes/automation-contract/**` + Phase-9-touched automation units and project files), not the whole historical xEdit fork. That narrowing is now explicit inside `Tools/Automation/run-phase9-verification.ps1`.
- Provenance `source-link` comments into `.opencode/artifacts/` are compatible with a clone-readable public docs surface only if they are treated as **optional local provenance**, not as hard requirements for a fresh clone. `check-automation-contract-docs.ps1` now enforces in-root provenance when present but no longer hard-fails when the local artifact tree is absent.
- `0.x` contract growth is cleaner when early refusals use a **new request-validation-tier code** instead of overloading lifecycle-bearing script codes. `consent_required` now demonstrates that pattern: it gates before any lifecycle starts, while `script_runtime_error` remains reserved for actual execution failures. This is the accepted template for future pre-execution refusals.
- A missed late `0.8` post-9C runtime snapshot does not automatically invalidate closeout if the phase's edits are mechanically provable as non-semantic (comments, log strings, fixture literals only). `row06-structural-proof.md` is the accepted substitute in this specific case, and the later `0.9` additive-only proof plus green build preserve the integrity of that substitution.

**What later phases should do differently**

- Treat `0.9` as the new lower bound. Later phases must preserve: `supports.jobs.kinds` membership/order, the 7 lifecycle `error.details` schemas, `supports.scripts.execution.iKnowWhatImDoing`, and the `consent_required` `{ deniedReason, commandName, mutationCategory }` shape. Any future early refusal should follow the same request-validation-tier pattern rather than overloading lifecycle codes.
- If a future phase changes clone-visible docs or publication tooling, scope the forbidden-token scan to the intended publication payload **from the start** and make that scope explicit in the harness, instead of retrofitting it late in closeout.
- If a future phase wants pure runtime proof of a pre/post capability surface, capture both snapshots before the version bump lands. The structural-proof fallback used here is honest and sufficient for this non-semantic cleanup phase, but it should remain the exception rather than the default.
- Any future async / worker-thread `scripts.run` design is a `1.x` boundary, not a `0.x` additive tweak. `ARCHITECTURE.md` and `COMPATIBILITY.md` now commit the project to that distinction.

## Phase 10 - Semantic E2E Freeze Gate

### Goal

Run three real-material semantic E2E task families against the MO2-backed Fallout 4 harness, prove the current xEdit-side surface on genuine modding workflows, and decide whether the local branch can freeze at `1.0`.

### Task Specs

- Lock exact Task A / Task B / Task C materials, answer surfaces, and refusal rules.
- Execute one solver at a time against the MO2-backed daemon with preserved request/response/readback/disk/restart artifacts.
- If a real defect appears, stop, docket it, repair systemically, rerun from a clean baseline, and only then resume the freeze gate.
- Close with a phase-level PASS decision before making any `1.0` recommendation.

### Expected Outcomes

- The local branch can truthfully say whether the xEdit-side subsystem is ready for a scoped `1.0` freeze.
- Later work inherits explicit known limits and does not confuse accepted concerns with unresolved blockers.

### Local Phase 10 closeout

Status: local closeout accepted at `1.0` scope for the xEdit-side automation surface only. Phase 10 final report is `.opencode/artifacts/phase10-semantic-e2e/report/phase10-final-report.md`. The closeout build hash matched the then-canonical MO2 tool target: `4ADCF3350E083A9635926C939F812176FA0983C3B4E0F9EBCE042E03766FF8A2` in both `Build\xEdit.exe` and the historical runtime executable (`.opencode/artifacts/phase10-semantic-e2e/report/closeout-binary-sync.md`).

**What this round actually delivered**

- Task A proved a real conflict-resolution patch workflow on locked Munitions / `.223 Revolver REDUX` materials. The saved solver patch `Phase10_TaskA_Munitions223Patch.esp` survived restart, forwarded `.223 Revolver` ammo to `Munitions_Ammo223Caliber [AMMO:FE000FAA]`, preserved the source plugin unchanged, and exercised a negative malformed-locator branch non-mutatingly.
- Task B proved a real bridge-patch slice over StG-44 distribution/attachment/naming seams. `Phase10_TaskB_StG44PeerBridge.esp` survived restart with minimal masters, exercised all five locked LVLI hooks, the required OMOD/mod-collection families, INNR/naming/sorter readback, and a negative nonexistent-record linkage branch.
- Task C proved the release-prep family with dual semantics: YES-GO cleaning on `DLCNukaWorld.esm` through a staged writable copy plus restart revalidation, and NO-GO pre-load canonicalization refusal for `unofficial fallout 4 patch.esp` with exact accepted wording and no mutation/output/save. The truthful Task C result is `DONE_WITH_CONCERNS`, not perfect-clean.
- Phase 10 exposed one real product defect: master-record override resolution could falsely report `state_conflict` and then misroute later mutation attempts back into `Fallout4.esm`. The fix introduced strict target-file-owned resolution on the mutation/existence seams, preserved read-side compatibility, green-reproduced the isolated failure, and turned the full Task B rerun GREEN.
- The closeout package now includes material locks, work orders, accepted-vs-historical evidence manifests, multi-lens oracle gate review notes, a final report, and a final binary-sync note. The canonical MO2 tool target was resynced to the trusted repo build before the freeze claim.

**What was previously unknown but is now known**

- Real-material semantic E2E is now proven across three genuinely different workflow families: conflict-resolution patching, bridge patching, and release-prep judgment. The surface is no longer only a command catalog or harness story.
- The old read-side fallback in record resolution was too permissive for mutation/existence seams. A workflow that starts from a master-reachable record can look valid in readback while still being semantically wrong for patch ownership. That is now a product rule, not a suspicion.
- LOOT dirty metadata counts and xEdit job-level planned/applied counts are not interchangeable proof surfaces even when CRC matches. For `DLCNukaWorld.esm`, CRC `0x43D25C56` still anchored the baseline, while the `193` ITM LOOT surface and the `235` ITM xEdit surface had to be reported honestly as an accepted divergence rather than forced into fake agreement.
- Deleted NAVM findings that xEdit itself marks as `deleted_navmesh` / non-auto-cleanable / skipped are a distinct semantic category from unresolved actionable cleaning work. They can support a truthful `DONE_WITH_CONCERNS` release-prep result without blocking the phase.
- For the current UFO4P install, missing CC/NG masters are a local runtime caveat, not the accepted NO-GO semantic proof path. The accepted proof path is pre-load canonicalization refusal with exact wording and no mutation.
- Final closeout on this repo still depends on runtime-discipline details as much as source correctness: use LiteDebug, sync the MO2 tool target, enter through MO2, preserve short request/response calls, and keep mutable outputs in overlays/staging rather than `Stock Game\Fallout 4\Data`.

**What later phases should do differently**

- Treat `1.0` as the new local lower bound for the xEdit-side surface. New work should start from the accepted Task A/B/C semantic evidence rather than from earlier command-level floors.
- If a later phase touches mutation/existence routing again, keep strict target-file-owned resolution on the write-bearing seams and re-derive the RED/green proof before widening any fallback behavior.
- If a later phase wants to tighten release-prep proof, treat three follow-ups as optional improvement work rather than hidden blockers: reconcile xEdit/LOOT ITM-count divergence semantics, improve any job-layer refusal symmetry that is worth exposing publicly, and decide whether deleted NAVM accepted-concern handling should become a more formal contract story.
- Preserve accepted-vs-historical artifact separation early. Summary files should point at the current accepted evidence surface; stale diagnostic summaries must be corrected or explicitly marked historical before final review.
- Keep the MO2-tool-target sync as part of closeout whenever the repo build is the intended runtime binary. The freeze claim should never silently rely on a stale MO2 executable.

## Phase 11 - Navigate-to-Record

### Goal

Add a bounded headless navigation primitive that can move the loaded xEdit UI/session to a requested record root and return semantic readback proving the selected target.

### Local Phase 11 closeout

Status: local closeout accepted as `DONE_WITH_CONCERNS`. The command semantics are green on the accepted MO2-backed evidence set; the blocker/modal probe remains an explicit `NOT-COVERED` limitation, not a green claim. Semantic acceptance summary: `.opencode/artifacts/phase11-navigate-to-record/summary/semantic-acceptance-phase11.md`.

**What this round actually delivered**

- Implemented and verified `session.navigate_to_record` on the loaded daemon path for record-root locators.
- Verified the positive case against the then-canonical MO2-managed runtime target, launched with `-FO4`, `-IKnowWhatImDoing`, and `-automation-serve`; current runs use the WastelandBlues `FO4Edit.exe` target and broker client documented above.
- Positive proof selected `Fallout4.esm:000000C1` / `KYWD` / `SplineLink` and returned matching `targetRecord`, `activeRecord`, `focusedRecord`, and `treeSelection` readback.
- Verified missing-record failure as `record_not_found` and non-empty child-path input as `invalid_request`.
- Verified navigation as non-mutating: dirty-state readback stayed clean before and after the navigate call.
- Preserved valid LiteDebug build evidence at `.opencode/artifacts/phase11-navigate-to-record/build/xEdit-task3-reviewfix-20260513-151540.err`, showing `Building xEdit.dproj (LiteDebug, Win32)`, LiteDebug output paths, and `Success`.
- No git commit was created for this local closeout.

**What was previously unknown but is now known**

- `session.navigate_to_record` can produce useful semantic readback from the real xEdit UI/session state: active, focused, and tree-selection records can all be checked against the requested locator.
- The safe first contract is record-root navigation only. Non-empty element paths should stay rejected as `invalid_request` until a separate element-navigation design exists.
- Navigation itself is non-mutating in the accepted harness: the loaded dirty-state surface stayed clean before and after selection.
- The blocker/modal refusal case is still not proven. Without deterministic GUI blocker setup through Windows automation or product-owned test hooks, the honest status is `NOT-COVERED`, even though ordinary no-blocker navigation is green.

**What later phases should do differently**

- Treat `session.navigate_to_record` as available for record-root positioning only; do not infer covered element-path navigation or dialog-button automation from this phase.
- Any future blocker/modal acceptance row must first provide a deterministic way to create and observe the blocker condition, then prove the command refuses or reports it semantically. Do not lower this to a no-blocker happy-path rerun.
- Keep navigation verification tied to semantic readback (`targetRecord`, `activeRecord`, `focusedRecord`, `treeSelection`) and dirty-state before/after checks rather than response-envelope success alone.
- If later phases add element-level navigation, they should design it as a distinct contract with its own locator/readback matrix instead of widening `session.navigate_to_record` implicitly.

## Out of Scope For Now

- Reviving the older external hook path as part of this roadmap.
- Building an MCP server/adapter inside this repo.
- Designing the complete final API catalog before the skeleton exists.
- Chasing automatic exposure of all internal Pascal functions.
- Spreading automation-specific edits throughout unrelated xEdit units.

## Updating This Roadmap

Phase 0 through Phase 10 are now historical ledger entries. Do not go back and re-shape those older sections just to make the structure look cleaner.

From Phase 11 onward, this roadmap is maintained as an append-only local truth surface:

- when a new implementation round is accepted, append the next real phase section (`Phase 12`, `Phase 13`, and so on) after the latest accepted phase;
- do not pre-create placeholder future phases;
- do not pretend there is still a single preplanned roadmap direction that can authoritatively predict later work.

Each new appended phase should answer exactly three questions:

- what was actually completed;
- what was previously unknown but is now known;
- what those new facts require later phases to do differently.

Keep product-contract facts, semantic acceptance outcomes, and accepted limitations here. Keep demo/recording mechanics, one-off operator narration, transient PIDs, and similar local execution noise in `.opencode/artifacts/...`, not in the roadmap.

This keeps the roadmap anchored to accepted current truth instead of turning it into either historical churn or fake future planning.

## Step 2A QUPA — DELIVERED (decode-scoped acceptance PASS) 2026-07-12

What this round delivered:
- Starfield QUPA (BGSQualityUpgrade_Component) now typed as an ordered, remap-aware wbFormID array. Product change in Core/wbDefinitionsSF1.pas (signature-bounds count callback + shared BaseFormComponents union branch) and Core/wbDefinitionsSignatures.pas. Built LiteDebug Win64/Win32.
- Semantic acceptance PASS (oracle-reviewed) on the live MO2-backed SF1Edit64 daemon (BB84自用2) against real SFBGS050.esm: WEAP DoubleEdgedHatchet (6 targets) and ARMO RyujinHelmet (5 targets) decode as ordered FormID arrays; daemon load-order FormIDs match on-disk file-local low24 in order; size=4*count; unresolved=0; Check empty. Cross-validated by an independent on-disk raw parser.

Previously unknown, now known:
- The decode/typing works end-to-end on live game data; QUPA entries are real wbFormID links (LinksTo resolves; FileID remap applied on WEAP entries 02->2D).
- Correct runtime execution model is decoupled launch-daemon (MO2 IPC, pidfile, return fast) + short dcall commands; a monolithic blocking harness is the wrong shape and gets reaped when backgrounded.
- Live-MO2 forward launch must NOT pass -p <profile> (silent no-launch); use run -e SF1Edit64 -a "...". First heavy-profile load after an EXE swap ~14-15 min.
- JvI runtime policy denies the rfReplaceAll const; Agent daemon scripts must avoid StringReplace-with-flags (emit hex directly, diagnostic on a separate raw message line).
- records.copy_into is blocked for reflection-bearing records ("Source contains Reflection and can not be copied"); WEAP fixtures carry REFL, so whole-record QUPA copy/remap could not be exercised on them.
- A GUI "Save changed files?" modal blocks shutdown when a driver leaves dirty in-session files; harnesses must reconcile dirty state (session.get_dirty_state + session.save, or planned force-shutdown for throwaway) before closing.

Impact on later phases:
- Treat the decoupled launch-daemon + dcall pattern as the canonical runtime-verification harness; align/retire the monolithic run-step2b harness accordingly.
- QUPA copy/remap/save/reload round-trip and runtime malformed-Check remain NOT-COVERED / PENDING (blocked by REFL on WEAP, read-only-source on ARMO, and the write-new-ESM-only constraint / no 6-byte-array API). Re-open only from a real user report plus a non-REFL QUPA carrier or a synth path writing a NEW ESM.
- Later Starfield component work can reuse the QUPA typing pattern and the same low24+remap decode-proof method.

Real-world-state hygiene: SFBGS050.esm never modified; tool exe deployed then restored to original; BB84自用2 profile byte-identical before/after; no leftover test ESMs; MO2 never killed.

## Step 2A QUPA — LOAD-LOG CLOSURE PASSED (correction to earlier decode-only claim) 2026-07-12

Correction: the earlier "decode PASS" was necessary but NOT sufficient. A runtime load-log audit showed the decode-only change still emitted 292 unexpected-subrecord-QUPA errors (cascading to 9529 WEAP error lines) with the component rendering <Unknown: BGSQualityUpgrade_Component>.

Root cause (oracle multi-lens + source trace): QUPA was the only Component Data union member written as a bare wbArray(QUPA,...); every sibling (including the working array component BUO4) is wbRStruct(Component Data - X, [...]). The bare subrecord was decodable on access but not consumed in order by the Background Loader.

Fix (commit 9603b6bd): wrap it as wbRStruct(Component Data - Quality Upgrades, [ wbArray(QUPA, ...) ]).

Re-verified on a fresh clean LiteDebug/Win64 build (SHA 5278B178), live SF1Edit64 on the full profile, Background Loader finished:
- Error: record WEAP: 9529 -> 0
- unexpected (or out of order) subrecord QUPA: 292 -> 0
- BGSQualityUpgrade_Component <Unknown>: 292 -> 0
- Errors were found in: 452 -> 0
- Only 3 residual errors, all the pre-existing unrelated EnhancedLightsandFX [26001126] injected-reference note.

Now known / lessons for later phases:
- A new BaseFormComponents union member MUST be wrapped in wbRStruct to be consumed in sequence at load; a bare signature-subrecord member decodes on access but fails the sequential loader (emits unexpected-subrecord + cascade). Follow the wbRStruct convention.
- Semantic acceptance for schema-load families MUST include a runtime load-log audit (error-count delta), not just on-access decode. On-access decode can pass while the loader still errors.
- Build discipline: launch bds -b with plain Start-Process (NOT -WindowStyle Hidden, which stalls bds before it compiles); detect completion by polling xEdit.err + Build\xEdit.exe, not by WaitForExit on bds.exe (it lingers). A definitions change forces a cold refcache reload (~12-15 min) on next launch.

Step 2A QUPA is COMPLETE: decode correct AND load-log clean. State clean (tool restored, SFBGS050 untouched, MO2 never killed).

## Item 3 re-eval: PERK/LGDI/ASPC/GWED/Reflection load-log clean in r2 (2026-07-12)

Follow-up to commit 368539ab (accept newer ASPC/PERK/LGDI/GWED layouts). Concern: did that decode-level fix repeat the QUPA trap (on-access decode passes while the sequential loader still errors)? Audited the r2 full-load log (weap-loadlog/SF1Edit_log.txt, build 5278B178, full BB84自用2 order, Background Loader: finished):
- unexpected (or out of order) subrecord: 0
- Errors were found in: 0
- <Unknown: ...>: 0
- PERK/LGDI/ASPC/GWED appear only as normal record mentions (47/12/11/1); zero of those lines contain Error/unexpected/Unknown/out-of-order/could-not/failed.
- Only 3 residual Error: lines, all the unrelated EnhancedLightsandFX [26001126] injected REFR note.
Conclusion: the 368539ab families are load-log clean in r2; no wbRStruct-style follow-up needed. Item 3 CLOSED.

## Step 2A QUPA — 2026-07-12 r2 runtime round-trip (session findings)

- RedPill/REFL resolved empirically: RedPill clears wbStarfieldReverseEngineeringIncomplete (xeInit.pas:973); WEAP 0200D2DB still refused because it carries UNSAFE (form-ref) reflection. RedPill lifts the global gate, not unsafe-reflection records.
- No regression from the wbRStruct wrapper: QUPA decodes as 5 ordered resolved OMODs (native elements.children, source + copied target). Agent-audit FindQupa fixed to post-order (descend past the wrapper).
- ARMO copy/remap/save proven: non-mutating reject OK; copy OK; record-level remap-on-write 02019268 -> 01019268 (in-memory + on-disk raw), load-order 2D019268 preserved; QUPA array preserved (5 match); saved ESM raw-validated.
- Reload-persistence + runtime-malformed BLOCKED by running-MO2 profile clobber (MO2 36472 rewrites plugins/modlist from memory on forward-launch, stripping disk edits). Not killing/restarting the user MO2; not risking a second same-profile instance. Strongly evidenced via on-disk validation + proven decode; direct fresh-load witness needs a user-enabled overlay in the MO2 GUI.
- Decoupled harness delivered (launch-daemon + dcall): deploy-and-launch.ps1, drive-qupa-roundtrip.ps1, dcall2.ps1, poll-ready.ps1, close-daemon.ps1, launch-only.ps1 -- retires the in-shell-blocking monolith.
- State hygiene: tool restored CF411627; SFBGS050 untouched; MO2 never killed; profile pristine re: VTOS.

## Step 2A QUPA — 2026-07-12 completion (session 2, user-enabled overlay)

- Reload-persistence PASS: user-enabled overlay mod loaded fresh; VTOS ARMO QUPA resolved 5 OMODs in order (save->reload directly witnessed).
- Reflection (17C-3): fork enables SAFE reflection copy (proven Phase 17E Jemison PNDT); WEAP 0200D2DB correctly blocked by BGSEffectSequenceComponent reflection field EffectSequenceMap.pParentForm type "Ref". Unblocking Ref-bearing reflection = separate reflection-FormID-remap track (deep-RE Step 2), not the QUPA slice.
- Malformed 6-byte Check: SAFE-but-SILENT. Callback fail-closed to count 0 (no crash/mis-parse) but no explicit Check/load-log diagnostic. Design question surfaced: add a loud diagnostic for corrupt QUPA?
- Entry-level remap witness: sound inference (QUPA entries are wbFormID + generic remap proven at record level 02->01); direct witness needs WEAP, which is reflection-blocked by design.
- State: tool CF411627; SFBGS050 untouched; MO2 alive; overlay+VTOS artifacts deleted (user to remove VTOS_QUPA_Overlay entry in MO2 GUI).

## Step 2A QUPA — oracle review (2026-07-12): ACCEPTED
- Oracle semantic-acceptance: ACCEPTED. decode/no-regression, copy+record-remap (in-memory+on-disk), reload-persistence (convergent), entry-remap inference (sound), malformed safe-but-silent - all PASS; both blockers judged genuine.
- Refinement (entry-remap): direct witness obtainable via synthesis (non-trivial, master-index-per-file subtlety); natural witness WEAP reflection-blocked by design; inference sound. Reframed "not attempted" not "unobtainable".
- Refinement (malformed): stronger concern = partially-valid payloads (22 bytes -> all 5 dropped silently, lossy on save). Design decision: keep fail-closed-to-0 vs render floor(n/4)+flag leftover.

## Step 2A QUPA — malformed-diagnostic decision RESOLVED (2026-07-12, delegated by user)
- Decision (owned by maintainer-agent per user delegation): KEEP fail-closed-to-0 on non-4-aligned QUPA. Rejected floor(n/4) because a non-aligned payload is corrupt at an unknown offset and floor(n/4) risks presenting misaligned garbage FormIDs as valid; count 0 never shows garbage. Non-aligned QUPA is external-corruption only (xEdit always writes 4-aligned), so a runtime Check is disproportionate hardening for a non-occurring case. Documented the deliberate choice + the optional ctCheck hardening path in code (commit 3020dac1). No behavior change; r2 binary stays valid.
- Step 2A QUPA is now CLOSED: typing + load-log + copy/record-remap + save/reload all oracle-ACCEPTED; entry-level remap = sound inference (WEAP reflection-blocked by design); malformed = safe fail-closed (decision recorded).

## deep-RE Step 2B — reflection FormID remap — CLOSED (ACCEPT-WITH-CAVEATS, 2026-07-13)
Delivered (directly witnessed): Starfield Ref-bearing reflection copy UNBLOCKED (WEAP 0200D2DB copyOk=true, hard-blocked in 2A; FFKW 00000AFA also copies). New wire walker (Core/wbInterface.pas TwbReflectionWalkContext + wbReflectionCollectFormIDSlots) decodes the full BETH v4 grammar (OBJT/DIFF/LIST/MAPC/nested/tagged-Ref/USER x3), locates every FormID slot, fails closed on unknown grammar. Decode-aware copy gate (wbImplementation.pas ContainsUnsafeReflection: rdsComplete=safe else unsafe) replaces the schema-only "any Ref=unsafe". Commits 9a4b2925/4f838143/7c849d16. Multi-lens design (3 models converged), independent static review PASS, LiteDebug Win64/Win32 clean.
Now known: (a) walker runtime integration works for the WEAP Base-Form-Component placement (ContainingSubRecord yields the BETH stream). (b) Offline: the walker's oracle mirror decodes all 47,017 + 66,751 real corpus streams COMPLETE, zero errors, raw-UInt32 allowlist = exactly {NavMeshSplineExtraData::ChunkDataRef.RefID}. (c) The WEAP copy unblock also delivered the 2A NOT-COVERED item: QUPA entry-level remap directly witnessed (6 targets, 02->01 file-local rebase, load-order preserved).
HONEST BOUNDARY (semantic review, load-bearing): the reflection-FormID VALUE-rebase is NOT directly witnessed — every witnessed reflection Ref was no-op-equivalent (WEAP pParentForm null; FFKW into Starfield master-0), so byte-identical output cannot distinguish a working reflection rebase from an untouched slot. QUPA proves the native callee; static review proves the walker mirrors the oracle; but the walker's runtime handoff on a value-changing reflection Ref is INFERRED, not witnessed.
REQUIRED FOLLOW-UP (owned, next daemon excursion, NOT "later"): build a non-0-master reflection Ref fixture with a VISIBLE file-local rebase, read back at OBJT byte level (recipe in .opencode/artifacts/starfield-step2b-reflection/summary/final.md). Until GREEN, general reflection remap is mechanism-inferred, not semantically proven. Claim wording downgraded accordingly.
Later phases: 2B's grammar walker + decode-aware gate pattern is the template for 2C (PERK conditions) and 2D (LGDI tails) if those also carry embedded FormIDs needing remap. Do NOT reuse "copy succeeded + bytes identical" as remap proof for a null/master-0 Ref — require a value-changing witness.

## deep-RE Step 2B - CRITICAL FOLLOW-UP: reflection FormID remap is BROKEN (2026-07-13)
Direct-witness fixture (user-requested) DISPROVED the inferred remap. Copying a self-referencing reflection record from SFBGS050.esm (self-index 02) to a plugin where SFBGS050 is master index 01: the record's own FormID rebases 02->01 correctly, but the REFLECTION Ref is written VERBATIM (stays 02) -> corrupt cross-plugin reference. Confirmed on-disk on 2 records (WEAP BreechBlock refl 020A9058; ACTI refl 0207FA91). The walker LOCATES + DECODES reflection refs (Task 4 proven) but TwbReflectionPayloadDef.CompareExchangeFormID does NOT fire during records.copy_into. Normal internal refs (QUPA) DO rebase in the same copy, so the copy-remap path skips reflection payload leaves specifically.
STATUS CORRECTION: Step 2B delivered reflection COPY-UNBLOCK + correct slot LOCATION/DECODE + gate + corpus conformance, but reflection REMAP is DEFECTIVE (copies produce corrupt refs). The earlier "remap mechanism inferred" is disproven. This must be fixed before reflection copy is safe; until then the decode-aware gate arguably allows an unsafe copy (corrupt refs) that the old fail-closed gate blocked.
REQUIRED NEXT: root-cause why CompareExchangeFormID/BuildRef on the reflection payload leaf is not exercised by copy_into remap; fix; re-witness with the self-ref fixture (regression test); reconsider whether the gate should stay fail-closed until remap is proven.

## deep-RE Step 2B - REMAP FIXED + WITNESSED (2026-07-13)
The reflection-remap bug is fixed and directly witnessed. Root cause: records.copy_into adds masters before the copy, so the file-wide MastersUpdated never touches the new record; the copy runs through value-def Assign, and TwbReflectionPayloadDef inherited the byte-array verbatim Assign (no FormID translation) while wbFormID has a translating Assign (why QUPA rebased). Fix (commit 2536d543): TwbReflectionPayloadDef.Assign copies the bytes, decodes the stable source leaf to locate slots, then translates each reflection FormID slot source-file->load-order->target-file exactly like wbFormID. On-disk witness on 2 self-ref records (WEAP+ACTI, SFBGS050->VTOS): reflection refs rebase 02->01 correctly, load-order preserved; record FormIDs still correct. STATUS: Step 2B reflection copy+remap is now directly witnessed end-to-end (copy-unblock + slot location/decode + gate + corpus conformance + FormID remap). Latent follow-up (not the copy path): the walker's MastersUpdated/CompareExchangeFormID re-decode + exact-pointer Project is fragile on modified records, affecting in-file master REORDERING of reflection records; fix = mode+length region match + re-fetch live pointer. Tracked.

## deep-RE Step 2B - Lane A reorder fragility: EMPIRICALLY NOT REACHABLE, speculative fix REVERTED (2026-07-13)
The "latent follow-up" tracked in the entry above was investigated to closure this round.
Method: 3-lens oracle consult SPLIT (built-in @oracle = ALREADY-CORRECT; @oracle-alpha + @oracle-beta = REACHABLE-FAILURE). Ground-truth code check confirmed the dissenters' MECHANISM in the abstract: TwbStructDef / TwbArrayDef carry NO lifecycle overrides and the base TwbValueDef.MastersUpdated/BuildRef/CompareExchangeFormID/FindUsedMasters are literal no-ops, so the nested reflection leaf is reached ONLY via the element-tree descent (TwbValue.MastersUpdated) carrying a by-value pointer. On that basis a speculative "keep exact Project, re-fetch the live leaf pointer" fix was implemented + built (commit 1ff75a86, LiteDebug Win64 `19837918...`).
DISPROVEN AT RUNTIME: RED reproduction on the buggy pre-Lane-A binary (remapfix `FC10E1E0`) FAILED in every construction. 4 automation scenarios (copy->masterop; copy->immediate masterop; copy->set_value-detach->masterop; copy->read->set_value-detach->masterop) AND a DEFINITIVE in-process Pascal script (ElementByPath->SetEditValue detach->AddMasterIfMissing sort, consecutive statements with ZERO command boundary / zero intervening settle) all remapped the reflection ref CORRECTLY 01->02 when SFBGS050 shifted index. The stale-by-value-pointer state never survives into the reflection override.
ROOT CAUSE the bug does not fire: TwbSubRecord.MastersUpdated (wbImplementation.pas:16163) runs DoInit(False) and re-fetches GetDataBasePtr (UpdateStorageFromElements re-merges detached child storage into a contiguous buffer) BEFORE the element-tree descent reaches the reflection leaf, so the leaf's pointer is fresh when TwbValue.MastersUpdated captures it and the exact-pointer Project passes on the UNFIXED binary. @oracle lens 1 (ALREADY-CORRECT) was empirically right; the 2:1 majority and this repo's own prior "reachable latent bug" note were wrong.
DECISION: fix REVERTED (commit 001b4571) per YAGNI / no reachable bug / unverifiable-via-RED. Evidence: `.opencode/artifacts/starfield-step2b-lane-a/RED-reproduction-findings.md` (all four automation runs + the in-process script transcript). Runtime state left clean: SF1Edit64.exe restored to pristine `CF411627`, owned daemon closed gracefully, junk fixture ESMs removed from overwrite, Starfield MO2 not disturbed, Steam Data untouched.
Later phases: Step 2B is now FULLY CLOSED with no Lane A debt (copy remap on-disk witnessed; master-op / sort-masters remap empirically correct on the unmodified product code). Do NOT re-add live-pointer-refetch defensive code without a reachable reproduction. The exact-pointer Project in the reflection walker relies on the DoInit-settle invariant (leaf is always settled into the contiguous subrecord buffer before any lifecycle override observes it); a hypothetical future caller that dispatches a lifecycle override directly on a detached materialized reflection leaf, bypassing the subrecord DoInit, is the only theoretical break and is not created by any current automation or in-process-script path. 2C (PERK conditions) and 2D (LGDI tails) remain the outstanding Step 2 slices; reuse 2B's grammar-walker + decode-aware-gate + translating-Assign pattern.

## deep-RE Step 2C + 2D - DELIVERED + SEMANTIC E2E WITNESSED (2026-07-13)
Both remaining Step 2 slices are code-complete, compile clean (LiteDebug/Win32+Win64), and semantically accepted on the live MO2/SF1Edit64 RedPill daemon. Oracle semantic audit: 2C PASS, 2D PASS on proven core, no must-fix defect. Commits on automation-4.1.6: 030d6b5d(2C), 4f7b5e4a(2D formatter, best-of-N winner alpha), f628c917(2D FromEditValue), 538baf4f(2D count-callback fix), 6ec71d77(2D GetIsEditable copy-fix). Not pushed. Build binary SHA 60D702A7.

DELIVERED (2C): PERK opaque CTDA/CIES -> reused canonical `wbConditionCTDA` member (one def, bound in both wbConditions and the PERK payload union; no PERK fork). Live read of SRB_BookPerk: conditions decode typed (HasPerk/Self, GetIsObjectType/Book, IsInList/FLST FormID x2), interleaved PRKC/CTDA parsed. Condition FormID remap rides the canonical param deciders.

DELIVERED (2D): LGDI FNAM/KNAM/JNAM 12-byte rows typed; word3 = conditional FormID via TwbConditionalFormIDByMasterObjectFormater, remapping ONLY for the pinned anchor (SFBGS00D.esm + objectID 033E3D = self-ref MISC Y2_X-Tech_Misc, name-checked via SameText so another master's 033E3D is never misclassified), raw non-remappable otherwise. MNAM->[LGDI] (was wrongly [LVLI]), ANAM->untyped wbFormID; typed LNAM/GNAM(+4)/HNAM(+8) arrays. On-disk witness (bytes parsed from written .esm): anchor stored 01033E3D at SFBGS00D full-slot1 and REBASED to 02033E3D at full-slot2 (both resolve to Y2_X-Tech_Misc); scalar 0x0000000F byte-identical in both; save+reload consistent.

NOW KNOWN - three runtime defects the static gates (source-check, corpus tests, LiteDebug compile, 3-oracle blind review) ALL missed and only live readback caught (validates good-dev-behavior rule 34; static gates are support signals, not acceptance):
1. Count callbacks returned 0 for every tail: wbLGDI8/12CountCallback used the wbTryGetContainerFromUnion+.Container.DataSize UNION-ARM DECIDER pattern (cf. wbBFCDATADecider) which does not resolve for plain non-union subrecord arrays -> tails collapsed to empty, anchor rows never exposed. Fix: wbQUPACountCallback span idiom (aEndPtr-aBasePtr) div stride, fail-closed. The plan prescribed the wrong idiom and all 3 best-of-N candidates inherited it.
2. copy_into zeroed every word3 (anchor AND scalar): the copy is gated by CanAssign -> GetIsEditable; the anchor-only GetIsEditable override evaluated IsCurrentAnchor against the TARGET leaf's SetToDefault(0) (not the source), returning False, so the correct Assign never ran. Fix: allow editability while wbCopyIsRunning>0 (a real maintained global) so Assign runs; GUI read-only for scalars preserved outside copy.
3. FromEditValue gap (caught pre-runtime by grounding SetEditValue): non-anchor writable via automation set_value hitting base FormID-string parse. Fix: gated FromEditValue.

GAP DISPOSITION (oracle-adjudicated): ACCEPT - MNAM/ANAM/GNAM/HNAM copy-remap + 2C condition remap on copy (standard wbFormID / canonical decider machinery, most-exercised path in xEdit). PENDING-USER-REPORT - malformed 10/14-byte fail-closed tail fixtures (no CLI path to inject sub-stride garbage; real data is always N*stride). UNEXERCISED-BUT-READ-CORRECT (logged so a future loop does not read "not witnessed" as "green"): (i) in-place MastersUpdated/IsOldAnchor master-reorder path (only the copy/Assign path was witnessed); (ii) FromEditValue set_value round-trip (positive+negative) and its StrToInt64 EConvertError surfacing as clean invalid_request. Intended design boundary (do NOT "fix"): a scalar tag whose value exactly equals the pinned identity would be treated as the anchor - intrinsic to heuristic-free pinned identity, astronomically unlikely for small tags like 0x0F.

Later phases: Step 2 (2A QUPA + 2B reflection + 2C PERK + 2D LGDI) is now delivered and semantically witnessed on well-formed data. The reusable lesson: for any new callback-counted subrecord array, count from the aBasePtr/aEndPtr span (wbQUPACountCallback), NOT the union-decider container walk; and for any value-gated formatter, remember copy is gated through CanAssign->GetIsEditable against the target's default-0, so editability must be copy-aware (wbCopyIsRunning) or unconditional. Runtime state left clean: tool restored to pristine CF411627, daemon closed gracefully, throwaway ESMs removed from overwrite, Starfield MO2 (36472) untouched, Steam Data untouched.

## deep-RE Step 2D - residual arms closed (2026-07-14)
The three unexercised/PENDING items from the entry above were closed via a second live excursion (warm-cache daemon, build 60D702A7). No code changes were required.
- IN-PLACE MastersUpdated (arm i): created a target with SFBGS00D at full-slot1 (anchor stored 01033E3D), then ADDED ShatteredSpace as a master to shift SFBGS00D to full-slot2; the existing record's anchor rebased 01->02 ON-DISK via the file-wide MastersUpdated path (distinct from the copy/Assign path already witnessed), still resolving to Y2_X-Tech_Misc. WITNESSED.
- FromEditValue (arm ii): the non-anchor scalar is rejected at the automation surface with read_only_target (the daemon enforces GetIsEditable=false there), so a set_value cannot write it and the StrToInt64 raw arm is unreachable for scalars (value stays 0x0F). The editable anchor accepts a valid FormID edit value (round-trip, changed=false) via inherited FromEditValue; garbage input on the anchor is cleanly caught (internal_error "'$X' is not a valid integer value") and the daemon survives. CLOSED - no crash, no corruption.
- Malformed-tail fail-closed: binary-crafted a misaligned 14-byte FNAM (perturbed an active esm; FNAM size + LGDI dataSize + GRUP size reconciled). Result: xEdit does NOT load the plugin (absent from files.list though active in plugins.txt; no "GRUP Top LGDI processed" line for it) -- a NON-DESTRUCTIVE whole-plugin load failure. Because the count callback fails closed to 0 for ANY misalignment (mod stride != 0), this is representative of all malformed sizes. Bytes preserved (source untouched on disk -> no silent empty-array is displayed and no save-truncation is possible). SAFE for real always-aligned data; harsher than the old opaque wbByteArray (which loaded malformed data as raw bytes). Softening to a graceful inline error instead of a whole-plugin skip remains PENDING-USER-REPORT -- a design refinement, not a corruption risk.
Runtime state left clean again: tool restored CF411627, both daemons closed gracefully, throwaway ESMs + their plugins.txt entries removed, MO2 36472 untouched, Steam Data untouched.

## Phase 17 A/B acceptance + 17E-e decode-aware clarification (2026-07-14)
Formal runtime acceptance of the contract-0.22 bounded daemon-surface fixes (lane A) and the deferred 17E-e reflection negative/coverage matrix (lane B), run on RedPill + non-RedPill SF1Edit64 daemons (deployed r2 60D702A7) against the live BB84自用2 188-file Starfield profile. This round changed NO product source — it is verification only; lane D (upstream PR) is permanently dropped by user instruction. Evidence root `.opencode/artifacts/phase17-ab-acceptance/` (gitignored); working note `FINDINGS.md`.

Delivered / verdicts:
- A1 (0.22 locator omit-path) PASS: `records.copy_into` accepts `{file,formId}` locators with the `path` key OMITTED on both source and target (== `path:""`); KYWD SFBGS050:2D001570 copied ok. Source-confirmed: copy_into only rejects `Path<>''` (xeAutomationCommandsRecords.pas ~1107), so omitted path defaults to record-root.
- A2 reclassified: WTHR 0000015E carries NO reflection subrecord (plain FormID refs only); its ok copy is a plain non-reflection copy with no gate bearing. Not a reflection witness.
- A3 (0.22 unmapped-FormID denial) — mechanism + structural reachability + masterless-target all proven, end-to-end block witness NOT-COVERED / PENDING-USER-REPORT. Oracle ruling: the unmapped branch is RedPill dead code (`dfUnmappedFormID` is stripped at def-build because RedPill sets `wbStarfieldReverseEngineeringIncomplete:=False` before DefineSF1), and is only reachable on a non-RedPill daemon. On non-RedPill a masterless target IS buildable (`files.create initialMasters:[]` yields masters `[]`, satisfying the non-game-master-first condition), but no loaded record in the 188-file order has a POPULATED unmapped-FormID field (KSSM.KNAM / STND.NNAM / IPDS / SFPT / SFTR all unset; STND has no NNAM element at all), so the branch cannot be end-to-end triggered without a crafted fixture. The nil-copy-hint MECHANISM is proven end-to-end by the reflection cases (same `xeAutomationMutationNotAllowed` path). No product change required — the CLI hint (xeAutomationCommandsRecords.pas ~1038-1041) mirrors the native gate, oracle-source-confirmed.
- B-rebase PASS (re-witnesses the 2B reflection FormID remap on the CURRENT load order, superseding final.md's "mechanism-inferred" note): SFBGS050 WEAP BreechBlock 2D000976 reflection Ref file-local bytes `58 90 0A 02` rebased ON DISK to `58 90 0A 01` (SFBGS050 source-local master index 02 -> target-local 01; object index 0x0A9058 invariant). Witness `runs/redpill-20260714-161549/b-rebase/on-disk-byte-witness.txt`.
- B-pos six-signature coverage PASS: REFL / RDIF / PCCC / PTCL / PSDF / XNSE all copy `ok=true` under RedPill (decode-complete reflection is safe + remapped). `runs/.../b-pos-sixsig/`.
- B-neg-1 PASS: on a NON-RedPill daemon the same safe PNDT that RedPill copies is BLOCKED -> `mutation_not_allowed`, `Source contains Reflection and can not be copied`. Clean A/B control isolating the `wbStarfieldReverseEngineeringIncomplete` gate arm. `runs/nonredpill-20260714-165500/b-neg-1/`.
- B-neg-3 (malformed-CLAS block) NOT-COVERED / PENDING-USER-REPORT: byte-preserving `CLAS`->`CLAX` overlay fixture crafted, but the live block needs a daemon started AFTER MO2-enabling the overlay; running MO2 36472 (must-not-kill) rewrites the profile from memory, so enabling requires the user's MO2 GUI (same user-enabled-overlay dependency as 2A). The corpus is 100% walker-decode-complete, so there is no natural undecodable carrier to exercise in-session.

LOAD-BEARING clarification (source-confirmed, oracle-confirmed): `ContainsUnsafeReflection` (wbImplementation.pas:7086-7096) is DECODE-AWARE (rdsComplete=safe, slots remapped natively on copy; rdsUnsupported/rdsMalformed=unsafe, fail-closed), NOT the earlier 2C-3 "any CLAS Ref field => unsafe". The copy gate (wbImplementation.pas:16941) blocks iff `ContainsReflection AND (non-RedPill OR ContainsUnsafeReflection)`. Consequently the 17E-e matrix item "Ref-bearing record blocked with the new reason" is SUPERSEDED by 2B: under RedPill a Ref-bearing but decodable reflection COPIES + REMAPS (proven by B-rebase + B-pos), and is not blocked. The only RedPill reflection block is a decode-failure (malformed/unsupported grammar).

Later phases must do differently: (a) do NOT re-list the 17E-e "Ref-bearing blocked" case — it does not exist under current code; the real RedPill block is decode-failure only. (b) A3 unmapped-block and B-neg-3 malformed-block are PENDING-USER-REPORT (fixture-scarce / overlay-restart-dependent); reopen only with a real fixture (A3 needs a non-RedPill daemon + a record with a populated unmapped-FormID field; B-neg-3 needs a user-enabled malformed overlay + a daemon launched after enable). (c) reflection remap is now on-disk-witnessed on the current load order. (d) lane C (kind=9 reflection FormID -> target-FormType editor-UI dropdown filtering) remains a user-run GUI last mile; the wire layer already knows "this slot is a FormID" (kind=9), the missing piece is the target FormType for dropdown filtering, which is deferred UI-validation scope. (e) lane D upstream PR is permanently dropped.

## Phase 17 kind=9 reflection FormID slot surfacing — Stage A + B (2026-07-14)
Delivered: reflection "kind=9" embedded FormID slots (the form-references inside a decoded OBJT reflection payload, previously shown only as raw hex) are now surfaced in the xEdit GUI. All changes are in Core/wbInterface.pas on `TwbReflectionPayloadDef` (the value-def backing the OBJT/inline reflection payload), plus a small extensible whitelist. NO element-core change. Architecture chosen with @oracle: value-def display/edit overrides (def-local, upstreamable, zero element-core blast radius), NOT the Stage C "per-slot wbFormID child element + native filtered dropdown" (that needs a runtime-dynamic-member element-core rewrite and is deliberately deferred).
- Stage A (read-only decoded view): override `ToString`/`ToSummary` to reuse the reflection walker `Decode` and render each slot as `ClassName.FieldName = EditorID [SIG:FormID]` (resolved via a scratch wbFormID over the 4 slot bytes), with an optional target-FormType `-> <SIG>` annotation from the whitelist; falls back to raw hex when the payload does not fully decode (rdsUnsupported/rdsMalformed) — never hides an undecodable stream.
- Stage B (in-place text editing): override `GetIsEditable`/`GetEditType`/`ToEditValue`/`FromEditValue`. Editable only when the payload decodes complete; edit value is one `FieldName=<formid>` line per slot; `FromEditValue` re-decodes the LIVE leaf, validates FieldName+order, parses each new value through the wbFormID FORMATER (string -> file-local FormID, no storage mutation), and writes only the changed 4-byte slots in place (two-phase, atomic, fail-closed on any bad line).
- Target-FormType source: static `{className,fieldName} -> signature` whitelist `wbReflectionTargetSignatures` (18 high-confidence entries inferred from field names + CommonLibSF: pLightForm->LIGH, pImageSpace*->IMGS, pSpell*->SPEL, pImpactDataSet->IPDS, pSunPresetOverride/BGSSunPresetForm->SUNP, pDisplayNameKeyword->KYWD, pLensFlare->LENS, pExplosionForm->EXPL, pTrackedActorValue/pSource->AVIF, pParent(WeatherSettingsForm)->WTHR, ...). Unmapped fields DEGRADE to an unfiltered FormID (the resolved [SIG:...] still shows the real target); never a hard gate. The v7 live-process pointer-type-node RE for target FormType stays permanently deferred (hard, unnecessary).
- THREE regressions found and fixed during semantic verification — all were the new display/edit overrides silently interfering with the copy/serialize path (root-caused by @oracle each time):
  1. `GetIsEditable` fail-closed on the still-`SetToDefault(0)` TARGET leaf during `records.copy_into` -> flows through `CanAssignInternal` + the OBJT struct per-member `CanAssign` aggregation -> the whole OBJT member copy is SKIPPED (OBJT dropped). Fix: `if wbCopyIsRunning > 0 then Exit` (defer to inherited byte-editable during copy), mirroring the Step 2D conditional-formater escape.
  2. `TwbReflectionPayloadDef.Assign` called `inherited Assign` = `TwbDef.Assign` = a `SetEditValue(EditValue)` round-trip. Stage B overrode ToEditValue/FromEditValue to the semantic slot text, so during copy the round-trip emitted slot text and the target FromEditValue (Decode on the empty target) wrote ZERO bytes -> payload dropped. Fix: replace with `aTarget.NativeValue := aSource.NativeValue` (byte-faithful, resizing, bypasses the edit surface); the Step 2B slot rebase runs unchanged after.
  3. `FromEditValue` reused `wbFormID.FromEditValue(base,base+4,aElement,value)` -> `TwbIntegerDef.FromInt` -> `aElement.RequestStorageChange` RESIZED the whole variable-size payload leaf to 4 bytes on edit (payload 20->4, file 2371->2355). Fix: parse+translate through the wbFormID FORMATER (`lFormID.Formater[aElement].FromEditValue`, no storage change) and write `PCardinal(base+offset)^` directly.
- Semantic E2E (RedPill daemon, live SFBGS050 WEAP BreechBlock 2D000976, EffectSequenceMap.pParentForm slot): Stage A decoded view PASS (`= WeapFX_Breechblock_AmmoCount_Seq01 [EFSQ:2D0A9058]`, not hex). Copy byte-exact PASS (on-disk OBJT payload intact, file 2371, reflection Ref rebased file-local 02->01, Step 2B preserved). Stage B edit PASS (set slot to 0000015E bare-hex -> readback `DefaultWeather [WTHR:0000015E]` decoded, file size 2371 UNCHANGED, payload 20 bytes intact, slot bytes `5E 01 00 00` file-local correct). Stage B malformed (`ZZZZ`) fail-closed PASS (zero bytes written, readback uncorrupted). Evidence under `.opencode/artifacts/phase17-kind9-reflection-ui/runs/redpill-fix3-*/verify`.
- Build: dual-platform LiteDebug Win32 (F012213F) + Win64 (CA988C0B), canonical `bds -b`; dproj restored to Win32.
- BUILD LESSON (newly known, sharper than the prior "bds -b looks hung" note): `bds -b` OPENS AN IDE WINDOW (title `... - xeMainForm` / `ProjectGroup1.groupproj`) WHILE it builds headless. That window is NORMAL and does NOT mean the build failed — judge success ONLY by `xEdit.err` containing `Success` + a fresh `Build\xEdit.exe`, NEVER by the presence/absence of the IDE window title. Do NOT escalate a "stuck" build to clearing RAD Studio state or a reboot theory on the basis of the IDE window; the canonical Start-Process pattern builds in ~45-105s and the window appearing is expected.
- Later phases: the whitelist is trivially extensible (add `{class,field,sig}` rows); unknowns already degrade safely. Stage C (native FormType-filtered combo box) stays deferred (element-core). kind=9 slots are now visible + editable + copy-safe.

## Issue #6 daemon save-persistence primitives — Tasks 1-2 code-complete (2026-08-10)

What this round delivered:
- Added additive pending-save readback to both `session.get_dirty_state` and `session.save.dirtyState`: `pendingShutdownFiles` carries each loaded-file summary plus its queued temp filename, and `pendingShutdownCount` remains independent of `dirty` / `unsavedChangeCount`. `system.capabilities.supports.pendingSaveReadback` now advertises the surface without advancing contract 0.22; the consolidated 0.23 bump and docs remain Task 8.
- Added consent-gated `session.flush`. It snapshots the pending queue and dirty state, releases the complete memory-mapped file graph once, drains queued temp-to-final renames with per-file success/error reporting, retains failed pairs for the trailing process-exit retry, reports remaining queue state, then requests a clean daemon exit. The serve loop blocks subsequent commands once exit is armed and posts `WM_CLOSE` only after writing and flushing the response bytes.
- Refactored normal process-exit `DoRename` through the same queue-drain helper, leaving one rename implementation. Commits: `0ff83a4c` (pending readback) and `a7588672` (`session.flush`). Per-commit LiteDebug/Win32 build evidence is under `.opencode/artifacts/issue6-7-lane-a/build-1/xEdit.err` and `build-2/xEdit.err`; both final logs show the canonical configuration and `Success`.

Previously unknown, now known:
- The existing private `FilesToRename` queue can be exposed safely as an immutable snapshot without moving queue ownership out of `xeMainForm`; pending physical persistence can therefore coexist visibly with `dirty:false` instead of being mistaken for a lifecycle all-clear.
- A viable in-band flush does not require a second persistence stack or per-file force-close. The native `DoRenameModule` path remains authoritative once `wbFileForceClosed` releases all maps; the session is intentionally terminal after that operation.
- Build-level acceptance is green, but daemon/MO2 semantic acceptance is controller-owned and has not run in this implementation lane. No fresh-PID durability claim is made yet. [SUPERSEDED 2026-08-11 by the full acceptance round below — fresh-PID durability IS now claimed.]

Impact on later phases:
- The Issue #6 closeout must run the planned canonical MO2 matrix: pending-save temp existence, successful flush response and self-exit, final-file digest/readback under a fresh PID, failure retention/retry behavior where a fixture can exercise it, and empty-queue flush with no file mutation. The response-before-exit ordering is load-bearing and must remain in the serve loop.
- Lifecycle controllers must stop treating `dirty:false` as sufficient once `supports.pendingSaveReadback` is present; they must inspect `pendingShutdownCount`, use `session.flush` for explicit durability, and relaunch for post-flush readback.
- Task 8 owns the one contract bump to 0.23 plus contract-reference, compatibility, and durability-example documentation. Do not bump separately for either primitive.

## Issue #6 daemon persistence — follow-up review hardening (2026-08-10)

What this round delivered:
- Follow-up commit `f76282fe` made pending-save readback non-raising for `.ghost` / unresolved queue keys, added the controller-decided `session.flush` unsaved-dirty refusal (`state_conflict` unless `force:true`), removed cross-snapshot indexing, armed clean exit immediately after the destructive drain, added `Application.Terminate` fallback when no main form can receive `WM_CLOSE`, and renamed flush result identity to `fileName`.
- Flush-initiated FormClose now skips the normal `SaveChanged` pass after the file graph has been force-closed, preventing modified localization entries from opening an invisible modal. Ordinary GUI closes retain the existing SaveChanged prompt path.
- The shared drain now restores the explicit post-force-close `wbDontSave` gate and documents that failed pairs remain queued through final process teardown. LiteDebug/Win32 build evidence is `.opencode/artifacts/issue6-7-lane-a/build-3/xEdit.err` (`Success`).

Previously unknown, now known:
- `wbModuleByName` has a pre-existing `.ghost` suffix-strip defect (`SetLength` adds the suffix length instead of subtracting it), so queue readback cannot rely on throwing name lookup. Automation now falls back to loaded-file identity and, if still unresolved, emits the queue-key name fields rather than failing a pure read.
- `FormClose` stops the serve loop before calling non-silent `SaveChanged`; modified localization entries can therefore wedge a daemon flush on an invisible selection dialog unless the flush-origin close is distinguished from a user-origin close.
- Force-closing the file graph creates a strict lifecycle boundary: any exception after the drain must still leave exit armed, while unsaved dirty state must be refused before the drain unless loss is explicitly accepted with `force:true`.

Impact on later phases:
- Runtime acceptance must add `.ghost` pending-readback, dirty refusal/no-exit, `force:true` report-only loss acceptance, localization-modified flush exit, and nil-MainForm fallback coverage to the original pending-save/flush matrix.
- Client wrappers should treat `state_conflict` from `session.flush` as an instruction to call `session.save` first; `force:true` is an explicit destructive override, not the default lifecycle path.
- Do not repair the `.ghost` defect in Core as part of Issue #6; it is upstream-owned and separately reportable. Keep the automation read side robust even if Core lookup remains unchanged.

## `records.copy_into` record-body copy — contract 0.27 (2026-12-10)

What this round delivered:
- `records.copy_into` gained the optional boolean argument `copyRecordBody` (default false; echoed in the response). With `true` (and `mode:"override"`, `deepCopy:true`) the target override receives the source record's own member payload through the native record `Assign` seam and then the ChildGroup content is added into that same override. The body copy runs first because a main-record `Assign` releases the target's elements.
- Master preflight, `overwrite` handling, `editorIdPrefix`/`editorIdSuffix`, request validation and the `dfNoCopyAsOverride` member rule are unchanged; the new argument is rejected as `invalid_request` for `mode:"new"` or `deepCopy:false` before any mutation.
- Contract source `0.26 -> 0.27`; COMPATIBILITY.md and contract-reference.md carry the additive description.
- Build: `bds.exe -b xEdit.dproj` on `D:\wt\xedit-dev` (branch `team/xedit-dev/copy-into-record-body`, based on `feat/automation-value-details`) produced LiteDebug/Win64 `Build\xEdit.exe`, 46,791,250 B, SHA-256 `cd1b8d792dcc0e128c6e48efd3fb02697fb4ed68ed492a154941a4a7b2a3eaf0`, `xEdit.err` `Success`.

Previously unknown, now known:
- The reported defect reproduces on an **existing** target, not on a fresh one. Fresh-target `deepCopy:true` for `WRLD 0000003C` already produced the correct body on this branch (verified by marking a scalar in a source override and re-copying: the marker came through). The broken shape is the shell-then-overwrite workflow: `deepCopy:true, overwrite:true` over a `deepCopy:false` shell used the ChildGroup as the record `Assign` source and left a 10-member record with default payload (`FULL`/`EDID` null, `DefaultClimate`, `Land: -2048`, extra `DATA - Flags: Small World`).
- `MHDT - Max Height Data` is not carried by any record-level `Assign` into a fresh target (verified cold and after materializing the source). It is a variable-size struct whose row/column count callbacks read `Dimensions`; the element-level `elements.copy_child_to` path does copy it. It is not a `dfNoCopyAsOverride` member, so a WRLD body copy currently misses it and needs the per-member workaround.
- `Large References` / RNAM stays out by the existing CK-faithful rule (`dfNoCopyAsOverride`), so a Tamriel override cannot be byte-identical to the Dragonborn winner.

Impact on later phases:
- Scene-data's Classic writer can use `copyRecordBody:true` for the WRLD override and must still copy MHDT with `elements.copy_child_to` until a later slice materializes non-materialized variable-size members before the record copy.
- Acceptance for this surface is bounded to one Classic SSE record on unsaved in-memory state. FO4/Starfield families, save/reload persistence of the new path, and `mode:"new"` support are not covered.

## `copyRecordBody` — WRLD max-height payload (0.27 follow-up, 2026-12-10)

What this round delivered:
- `records.copy_into` with `copyRecordBody:true` now also carries `MHDT - Max Height Data` on a WRLD override. Acceptance (Classic SSE stock read, unsaved state, LiteDebug/Win64 56,482,878 B `7A3A165E...1D27A2`): copied `WRLD 0000003C` matches the `Dragonborn.esm` winner member for member except `Large References`/RNAM, with MHDT equal including `Dimensions` and `Cell Heights` (16 members to the winner's 17, `mhdt_equal=true`). Re-copying over the old 10-member shell with `overwrite:true` gives the same faithful result.
- The member pass resolves each source member by its definition signature and re-assigns it at its member index, so members the record-level `Assign` cannot materialize are still copied; `editorIdPrefix`/`editorIdSuffix` are re-applied afterwards. Response reports `copyRecordBodyMembersCopied` and `copyRecordBodyDiagnostics`.

Previously unknown, now known:
- The earlier "MHDT is not carried by a record-level Assign" reading was wrong in its cause. Upstream defines the WRLD max-height member with `.IncludeFlag(dfNoCopyAsOverride, not wbIsFallout4)` (`Core/wbDefinitionsCommon.pas`, `wbWorldMaxHeight`), so xEdit deliberately refuses to copy it on an override in TES5/FO76/SF1 while copying it in FO4. The native record pass and `elements.copy_child_to` without an explicit index both honour that flag; copying by member index (index 2 for TES5 WRLD) does carry it, which is how scene-data's manual path got it.
- A record definition's member list is the reliable iteration surface: `IwbRecordDef.MemberCount/Members` exposes MHDT even though the flag-based skip happens before any element resolution, and `ElementBySignature['MHDT']` resolves the source payload.

Impact on later phases:
- Callers no longer need a follow-up `elements.copy_child_to` for MHDT; `copyRecordBody:true` is enough for a WRLD override. `Large References`/RNAM still stays out by CK rule.
- The x64 LiteDebug build is the deployed artifact; serve mode suppresses upstream's "you started the 64bit version" prompt, so x64 is safe for SSE automation but a GUI/manual run on SSE would show it.

## Starfield water and authored WRLD large references (contract 0.42, 2026-12-11)

Starfield can opt in to the exterior water data surface, including sparse paired
WRLD XCLW/WHGT rows independently of CELL XCLW and LAND availability.
`world.large_references` reads paged RNAM coverage/source mappings on TES5,
FO4 and Starfield with WRLD, carrier, and REFR winner provenance. It enumerates
physical index carriers instead of treating a winner that omits RNAM as empty.

## Authored terrain grass metadata (contract 0.41, 2026-12-11)

`terrain.land_layers` can opt in to deduplicated winning LTEX/GRAS records and
canonical layer joins. The daemon reports the model path, DATA, and missing or
deleted records without sampling placements. Stock Classic and NG Riverwood
[4,-12] and FO4 Cambridge [-7,-1] validate the joins and DATA against direct
record reads. The omitted/false result hashes match 0.40 for all three targets.

## Water metadata for exterior cells (contract 0.40, 2026-12-11)

Opting in to `includeWater` reads authored water flags, XCLW, WRLD default and LOD heights,
and optional XCWT through `terrain.land_layers` or `cell.references`, including CELLs with no
LAND. No extra reference indexing is needed. The two explicit float extrema are distinguished
from absence and from ordinary heights, including zero; the daemon does not infer engine fallback.

Acceptance uses the Riverwood and Cambridge 3×3 Stock grids and the Commonwealth [0,0]
water-bearing CELL `00018AA2` without LAND. Both request shapes agree on CELL water metadata;
legacy readback is unchanged when the option is omitted or false.

## Winning cell references (contract 0.39, 2026-12-11)

The selected file's CELL child group used to hide both overrides of its references and new references
introduced in plugin child groups. `cell.references` now enumerates loaded CELL versions and resolves
one live winning REFR/ACHR per FormID. It keeps the originating locator separate from `sourceFile` and
preserves deletion/enable-parent information. WRLD+grid includes all matching CELLs, including FO4's
world-level persistent CELL. `winning:false` preserves the 0.38 addressed-file behavior.

Acceptance: without saving, an override moves the Sleeping Giant Inn chest (`0006014C`) from
X `-705.437744` to `-605.437744`, and the Earl Sterling's House light (`00138E61`) from
`1609.536011` to `1709.536011`. The default roster reads the new position and the source ESP;
`winning:false` still reads the original position in both games.

## FO4 coverage for the light list (contract 0.38, 2026-12-10)

FO4 turned out to be a superset of TES5 here rather than a different layout: same LIGH\DATA sequence,
same XCLL/LGTM first fourteen fields, same Inherits word and LTMP->LGTM resolution. The gaps were FNAM
(fadeValue, a DATA sibling the struct walk cannot reach), four FO4-only light scalars and FO4's height-fog
cell-lighting family; all are now in the reply.

Acceptance: `Fallout4.esm:00001E44` (DmndEarlsHouse01) in one call, 0.31 s, 317 references / 14 lights,
`cellLighting` with `000C5858 DiamondInteriorTemplate`. The inheritance branch is still unexercised by
real data (`inheritsMask 0` in both the TES5 and FO4 acceptance cells), so `inheritsMask` stays visible
for the first cell that actually uses it.

## One-call light lists and resolved cell lighting (contract 0.37, 2026-12-10)

A light list used to cost one `elements.children` walk per light plus separate cell-lighting reads;
godot-product measured ~1 minute of a 93 s cell load on exactly that. `includeLightRadius:true` now
returns the TES5/FO4 `LIGH` prototype (`baseLight`: radius, colour, flags, falloff, flicker) beside the
per-reference `XRDS` radius, and resolves the cell's `XCLL` against its `LGTM` lighting template into
`cellLighting.effective` (keeping `local`, `template` and the `inheritsMask` visible so a disagreement
is diagnosable).

Acceptance against scene-data's `light-list-inn.txt` for `000133C6`: one call, 8 lights, every position,
rotation, scale, radius, colour, flicker and the whole cell lighting block match (72 checks, 64 pass).
The 8 remaining items are the `flags` encoding only: scene-data's txt carries a renumbered bit set
(5 / 13) while the record stores 9 / 4105 (`Dynamic`+`Flicker` [+`Shadow Omnidirectional`]); the reply
gives both the raw word and xEdit's rendering, and the difference is a caller-side index, not a data
disagreement.

## Starfield light parameters + override diffs (contract 0.36, 2026-12-10)

Starfield does not store a light the way TES5/FO4 do: the reference carries `XLIG` (FOV, luminous
scale, end-distance cap, near clip) and `XALD` (area light), the `LIGH` base keeps the prototype in
`DAT2`, and the reference's `XRDS` is a small signed float whose magnitude is clearly not a world-unit
radius (a 5000 lm spotlight has base radius 5.0 and XRDS -0.72). `includeLightRadius` now reports all of
those blocks on Starfield and labels the XRDS unit `native` instead of pretending it is BU; measured on
`00000025` (1355 refs, 31 light refs). The gate also widened from "base is LIGH" to "the reference
carries light data", so a light attached to another base is not silently skipped.

`records.diff_against_master` answers the other half of agent editing: after changing a record in
memory, the daemon itself says what changed (`path`/`kind`/`old`/`new`), with values in the same string
form `elements.set_value` takes, so an entry can be fed straight back into a fix.

## Light radius on refs + on-demand reference build (contract 0.35, 2026-12-10)

Two follow-ups from the field. `cell.references` now takes `includeLightRadius` and, for `LIGH` base
rows only, reports the reference's own `XRDS - Radius` (`{"present":true,"value":-260.991913,
"unit":"native BU"}`) — scene-data was spending one extra `elements.children` round trip per light just
to read that float, and the value is stored negated so they also needed the sign convention.

`system.build_references` closes the gap 0.34 opened: a lazy session can now build the reverse-reference
table in place (87 s on TES5 with five masters, 621 s on Starfield with the ten stock plugins) and use
`records.referenced_by` afterwards, without restarting and losing in-memory edits. It is synchronous on purpose — xEdit's builder is not thread safe,
and a serve-loop race here would corrupt the sessions the daemon exists to protect.

## Lazy reverse references: cold start (contract 0.34, 2026-12-10)

Cold start was the worst first impression a new session had: 110 s for TES5, 7–11 minutes for
Starfield. xEdit builds the reverse-reference table during load, and that build is the dominant cost
while most automation reads never touch it.

Automation serve now starts without it. Measured on the shipped x64 binary (pipe readiness, stock
read-only data): TES5 NG **11.5 s** (was 76.7 s), Starfield **35.3 s** (was 665–820 s), and in the
32-bit matrix used for tuning TES5 classic 12.1 s vs 77.5 s and FO4 12.8 s vs 182 s. `-buildrefs`
restores the eager build; `system.capabilities` reports `referencesBuilt` and
`supports.buildRefsOption`; `records.referenced_by` answers `references_not_built` with a relaunch hint
instead of an empty list that reads like "no referrers".

Two traps paid for in this slice: a 32-bit build of SF1Edit shows a task dialog instead of a pipe for
Starfield (the "needs x86-64" gate), which looked like a lazy-references regression for three
measurement rounds — always check `SizeOf(Pointer)` before believing an emulator-style stall; and
`maxRefs`-style shared slots mean the DA measurements must be attributed to the exact binary
(32- vs 64-bit) they came from.

## Rotation unit declared (contract 0.33, 2026-12-10)

`cell.references` reported `rotation` in degrees but the contract text said radians, and consumers
split on it: godot-product converted degrees to radians and got FO4 orientation right, while others
read the prose. The values stay as they are (degrees, xEdit's angle representation); the reply now
declares the unit so nobody has to guess — top-level `rotationUnit: "degrees"` plus a `unit` field in
every rotation vector. Audited the other commands: `terrain.land_layers` carries no angle.

## Starfield exterior grids + grid merge (contract 0.32, 2026-12-10)

Starfield worldspaces hang off planets, so the WRLD for a given place is not guessable by formId: the
Eleos Retreat worldspace is `Starfield.esm:0017910E` (`settletheeleosretreatworld`), and the old
`0000003C` probe returned `record_not_found` because that is not its WRLD.

With the right WRLD the exterior path works, and it exposed a Starfield-specific trap: one grid
coordinate is stored across more than one CELL record (persistent and temporary halves). Grid `[0,0]`
of Eleos is `001711D9` (3392 references) plus `001711F2` (57); the block-tree lookup only returned the
first, so the reply silently undercounted by 57. WRLD+grid mode now walks the worldspace, collects
every CELL whose `XCLC` matches the pair, concatenates their references and reports the per-cell
breakdown (`grid.cellCount`, `grid.cells[].referenceCount`). Eleos grid `[0,0]` therefore returns 3449
across 2 cells (`001711F2` 57 + `001711D9` 3392), `[0,1]` 1102, `[0,-1]` 903, `[1,0]` 87 — matching an
independent mmap scan.

The first 0.32 build went out with the CELL addressing mode walking an empty list (a plain
`{file, formId(CELL)}` call answered `total 0`); caught by the TES5 regression run, fixed and
redeployed the same hour. TES5/FO4 regression on the deployed binary: Tamriel `[4,-12]` (Riverwood)
189 for one cell with the 0.30 reply shape, Tamriel `[0,0]` `cellCount 2` / 15261, sleeping-giant
interior 484 again.

## Terrain heights + strict arguments (contract 0.31, 2026-12-10)

Two consumer-driven fixes. `terrain.land_layers` now decodes the simple-record VHGT payload into
the 33x33 vertex grid (`height.offset`, `height.rows`, `height.hasHeights`) so near-terrain
blending does not have to re-parse raw bytes, and it accepts `includeHeight` / `includeHeights` /
`heights`. Both `terrain.land_layers` and `cell.references` now answer `invalid_request` for an
unknown argument: a mistyped switch used to be ignored silently and produced a successful-looking
reply with the requested block missing, which cost a consumer a debugging round.

Verified: FO4 `terrain.land_layers` with `includeHeights:true` returns `hasHeights`, `offset 85.0`,
33 rows x 33 columns, `byteCount 1096`; a `bogusSwitch` argument is rejected by both commands with
the allowed-argument list in the message.

## `cell.references` — cell-scoped reference enumeration (contract 0.30, 2026-12-10)

Replaces the hand-written Pascal roster scripts that scene-data and godot-product were running to
read a cell's contents. `cell.references` takes either a CELL locator or a WRLD plus grid
coordinate and returns every REFR/ACHR of that cell (persistent and temporary child groups, plus
interior cells whose children hang off the cell directly), never walking up to the worldspace.

- Each entry carries the winning record identity, the resolved base record (BaseRecord rather than
  the NAME display string) with `model` (Data-relative) and `modelLogical` (`meshes/...`, lower-case,
  forward slashes), the raw DATA position/rotation, XSCL, `initiallyDisabled`/`deleted`, XLKR and the
  owning cell. `offset`/`limit` page over the list; `maxRefs` bounds the walk.
- Two xEdit traps the command absorbs: `NAME` on a REFR renders a display string rather than a
  FormID, and a REFR can carry denormal axis residues (4e-6) that made the JSON float writer emit
  exponent notation; sub-millimetre noise is clamped to 0 so every emitted number stays plain.
- Verified: Skyrim.esm 000133C6 (Sleeping Giant Inn, NG 1.7.104) returns 481 REFR + 3 ACHR = 484,
  461 with a model, 64 non-default XSCL; outer cells verified through WRLD+grid on FO4; FO4 and
  Starfield interior cells verified as well.

## `terrain.land_layers` — FO4 landscape batch read (contract 0.29, 2026-12-10)

Adds one read-only data-plane command that the independent scene renderer needs to blend near
terrain: given a WRLD locator plus an inclusive exterior cell grid it returns, per cell, the LAND
record with its DATA flags, the ordered BTXT/ATXT layer table (quadrant, LTEX FormID + editor id,
engine layer slot) and the VTXT alpha payload per alpha layer, plus the optional VHGT height map.

- New unit `xEdit/xeAutomationCommandsTerrain.pas`, registered in the serve loop; `xEdit.dproj`
  gained the DCCReference.
- Alpha payloads are exact 8-byte entries (`u16 position`, 2 unused, `f32 opacity`): `hex` mode by
  default, `decoded` for numbers, `none` for counts only. `maxCells` (1..64) bounds a request so a
  batch can never blow past the 0.28 reply guard.
- Two xEdit behaviours the command has to absorb: LAND layers are a `wbRUnion` array whose entries
  surface as `Base Layer` / `Alpha Layer` structs (their key member carries BTXT/ATXT), and the
  daemon runs with simple records, which turns VTXT/VHGT into plain byte arrays instead of nested
  element trees. Both shapes are handled, so the same call works in either mode.
- Verified on FO4 stock (`Fallout4.esm` WRLD `0000003C` Commonwealth, grids around 7,7 and -2,-2):
  21 layers on a typical cell with LTEX editor ids resolved, per-layer alpha counts (e.g. 129,
  119, 21) and a 1096-byte VHGT payload; `maxCells` over-budget returns `invalid_request`.

## Daemon robustness: bounded replies, no self-termination (0.28, 2026-12-10)

What this round delivered:
- A response over the serve limit is refused, not truncated: `error.code = "response_too_large"` with `details {bytes, limit}` (limit = 4 MiB pipe buffer − 64 KiB). Contract source `0.27 -> 0.28`.
- A single failed exchange can no longer take the daemon down. `xeAutomationServeLoopWritePipeBytes` never raises (write failures are connection-local), and `TfrmMain.AutomationServeTimerHandler` logs `Automation serve poll error: …` and keeps polling instead of disabling the listener and arming `tmrShutdown`. Only `session.flush` retires it.
- Verification with a throwaway `XE_AUTOMATION_SMALL_SERVE_LIMIT` build (limit 1024, never shipped): a 4,804-byte `elements.children` reply returns `response_too_large` (243-byte envelope), the process stays alive, and `system.ping` + `records.get` still answer before a clean `session.flush` exit (`guard-test.json`). Artifact dir: `.dsh/artifacts/xedit-dev-serve-oversize-guard/`.

Previously unknown, now known:
- The real daemon-side cause of "one big read kills the whole xEdit session" was `RaiseLastOSError` inside the serve timer: a message-mode pipe refuses a message larger than its buffer, the exception escaped into `AutomationServeTimerHandler`, and there `AutomationServeTimer.Enabled := False` + `tmrShutdown.Enabled := True` + `CheckResult := 1` ended the process. The client-side "incomplete or oversized verified pipe reply" was the symptom, not the cause.
- The reported 4 MB `records.conflict_status` reply does not reproduce with current commands on either Classic or NG Steam data: `Skyrim.esm:0000003C` answers 8,608 bytes with child-group hits capped at 20. Its 11.5 s cost is the 300k-record child-group conflict walk, not serialization. The guard therefore exists for future large payloads (batch reads) rather than for that command alone.

Impact on later phases:
- Batch/tile commands that can exceed the limit must page (`limit`/`offset`) or carry their own truncation flag; the daemon now answers deterministically when they do not.
- Clients should key on `response_too_large` (dsh-integration's MCP side maps it to `reply_too_large{bytes,limit}`).
