# Week 1 · AI 辅助开发 · 打卡合约 Build Log

> 任务目标：用 AI 生成一个最小 Solidity 合约，读懂它、让 AI 解释结构、**人工检查 ≥3 个关键点**，并记录我做的修改与判断。
> 方向选择：**打卡合约（CheckIn）** —— 正好贴合本训练营“共学打卡”的场景。

---

## 1. 我用的 Prompt

```
你是一名 Solidity 智能合约工程师。请帮我写一个「最小」的链上打卡合约，要求：
- 每个地址每天最多打卡一次；
- 记录每个地址的累计打卡次数；
- 记录连续打卡天数（streak）；
- 打卡时触发事件，方便前端/索引；
- 代码尽量精简，用 pragma ^0.8.13，加上中文注释。
先给出合约代码，然后用中文逐段解释它的结构。
```

## 2. AI 生成的初稿（主要输出）

AI 第一版大致如下（**未采用，仅作对照**）：

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract CheckIn {
    address public owner;
    mapping(address => uint256) public lastCheckIn;   // 上次打卡时间戳
    mapping(address => uint256) public totalCheckIns;

    event CheckedIn(address user, uint256 timestamp);

    constructor() { owner = msg.sender; }

    function checkIn() public {
        require(block.timestamp - lastCheckIn[msg.sender] >= 1 days, "Already checked in today");
        lastCheckIn[msg.sender] = block.timestamp;
        totalCheckIns[msg.sender] += 1;
        emit CheckedIn(msg.sender, block.timestamp);
    }

    // 方便运营重置某个用户
    function resetUser(address user) public {
        totalCheckIns[user] = 0;
        lastCheckIn[user] = 0;
    }
}
```

## 3. AI 对结构的解释（摘要）

- `mapping` 存每个地址的状态：上次打卡时间、累计次数。
- `checkIn()`：先 `require` 距离上次打卡 ≥ 1 天，再更新状态、发事件。
- `event CheckedIn`：链下可以订阅，做打卡榜/前端提示。
- `resetUser()`：提供一个运营重置入口。

## 4. 人工检查（≥3 个关键点，这才是重点）

| # | 检查点 | 结论 | 我的判断与处理 |
|---|--------|------|----------------|
| **1** | **是否存在明显权限问题** | ❌ 有严重问题 | `resetUser(address)` **没有任何权限控制**，任何人都能把别人（甚至所有人）的打卡记录清零。这是最严重的一条。→ **直接删除该函数**。打卡数据本就应该只由本人累积，运营没有清零需求；遵循「最小权限」，合约里干脆不保留任何特权入口，连 `owner` 都不要。 |
| **2** | **函数是否符合预期 / 有没有不必要的复杂或语义歧义** | ⚠️ 语义要澄清 | 初稿用 `block.timestamp - lastCheckIn >= 1 days` 是「距上次满 24 小时」的**滚动窗口**语义，会导致每天打卡时间越拖越晚。我期望的是「每个自然日一次」。→ 改为按**天序号** `day = block.timestamp / 1 days`，用 `require(today > lastDay)` 判断，语义清晰、边界稳定。 |
| **3** | **streak（连续天数）逻辑是否正确** | ❌ 初稿根本没实现 | Prompt 要了连续天数，AI 初稿漏掉了。我自己补上：只有当「今天 == 上次 + 1 天」才 `currentStreak += 1`，否则重置为 1；并额外维护 `longestStreak` 记录历史最长。用测试覆盖了「连续 3 天」「中间断一天重置」两种情况。 |
| **4** | **是否有潜在安全风险** | ⚠️ 已评估、可接受 | (a) `block.timestamp` 可被验证者小幅操纵（±秒级），但打卡按「天」为粒度，秒级偏移无意义 → **接受**（`forge build` 的 `block-timestamp` lint 提示即此项，已确认无害）。(b) 无任何外部调用/转账 → **无重整（reentrancy）风险**。(c) 计数用 0.8.x 内建溢出检查，`+= 1` 安全。 |
| **5** | **命名与可读性** | ⚠️ 可改进 | `lastCheckIn`（存时间戳）改名为 `lastCheckInDay`（存天序号），名字直接反映含义；事件字段加 `indexed`，链下按 `user`/`day` 检索更方便；补充 NatSpec 中文注释。 |
| **6** | **是否能编译 & 通过测试** | ✅ 通过 | `forge build` 通过；新增 5 条测试 `forge test` 全绿（见下）。 |

## 5. 我对 AI 输出做的修改 / 最终判断汇总

1. **删除** `resetUser()` 与 `owner`（消除越权风险，最小权限）。
2. 打卡判定从「24h 滚动窗口」**改为「UTC 自然日」**（`timestamp / 1 days`）。
3. **补全** `currentStreak` / `longestStreak` 连续打卡逻辑（AI 漏做）。
4. 新增 `hasCheckedInToday(address) view` 便于前端查询。
5. 重命名变量、事件字段加 `indexed`、补中文 NatSpec 注释。
6. 补一套单元测试（首次打卡 / 同日重复 revert / 连续累计 / 断签重置 / 新用户查询）。

**最终判断**：AI 适合快速出初稿和讲结构，但它给的运营 `resetUser` 是典型的「看起来贴心、实则埋权限雷」的代码，而要求过的 streak 又被漏掉——**关键的权限与业务语义必须人工把关**，不能照单全收。

## 6. 最终合约与验证

- 合约源码：[`src/CheckIn.sol`](../src/CheckIn.sol)
- 测试：[`test/CheckIn.t.sol`](../test/CheckIn.t.sol)

```
$ forge test --match-contract CheckInTest -vv
[PASS] test_ConsecutiveDaysBuildStreak()
[PASS] test_FirstCheckIn()
[PASS] test_HasCheckedInTodayIsFalseForNewUser()
[PASS] test_RevertWhen_CheckInTwiceSameDay()
[PASS] test_SkippingADayResetsStreak()
Suite result: ok. 5 passed; 0 failed; 0 skipped
```
