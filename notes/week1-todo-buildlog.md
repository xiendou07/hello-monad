# Week 1 · AI 辅助开发 · Onchain Todo Build Log

> 任务目标：用 AI 生成一个最小 Solidity 合约，读懂它、让 AI 解释结构、**人工检查 ≥3 个关键点**，并记录我做的修改与判断。
> 方向选择：**Onchain Todo（链上待办）**。

---

## 1. 我用的 Prompt

```
你是一名 Solidity 智能合约工程师。请帮我写一个「最小」的链上 Todo（待办）合约，要求：
- 用户可以新增一条待办（含文本）；
- 可以把待办标记为完成 / 取消完成；
- 可以修改待办文本；
- 可以查询自己的待办列表；
- 代码尽量精简，pragma ^0.8.13，加中文注释。
先给出合约代码，然后用中文逐段解释它的结构。
```

## 2. AI 生成的初稿（主要输出）

AI 第一版大致如下（**未采用，仅作对照**）：

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract TodoList {
    struct Todo {
        address owner;
        string text;
        bool completed;
    }

    Todo[] public todos;                 // 所有人的待办放同一个数组

    function createTodo(string memory text) public {
        todos.push(Todo(msg.sender, text, false));
    }

    function toggle(uint256 id) public {
        todos[id].completed = !todos[id].completed;   // 没校验 owner！
    }

    function deleteTodo(uint256 id) public {
        todos[id] = todos[todos.length - 1];          // swap-and-pop
        todos.pop();
    }
}
```

## 3. AI 对结构的解释（摘要）

- `struct Todo`：一条待办，含创建者、文本、是否完成。
- 全局数组 `todos` 存所有人的待办，`id` 就是数组下标。
- `createTodo` push 一条；`toggle` 翻转完成状态；`deleteTodo` 用 swap-and-pop 删除。

## 4. 人工检查（≥3 个关键点，这才是重点）

| # | 检查点 | 结论 | 我的判断与处理 |
|---|--------|------|----------------|
| **1** | **是否存在明显权限问题** | ❌ 严重 | 所有人的待办塞进同一个全局数组，而 `toggle` / `deleteTodo` **完全没校验 `msg.sender == todos[id].owner`**——任何人都能改/删别人的待办。→ 从数据结构上根治：改成 `mapping(address => Todo[])`，每个地址只操作 `_todos[msg.sender]`，天然隔离，连 `owner` 字段都不需要。测试 `test_UsersAreIsolated` 专门验证 bob 碰不到 alice 的数据。 |
| **2** | **是否使用了不必要 / 危险的复杂逻辑** | ❌ 有坑 | `deleteTodo` 用 swap-and-pop：把最后一条搬到被删位置。这会让**最后一条待办的 id 突然改变**，前端/链下缓存的 id 全部失效，是个隐蔽 bug。→ 判断：最小版本**不提供删除**（完成用 `completed` 标记即可）；如确需删除，应改用「软删除标记」保持 id 稳定，而不是 swap-and-pop。避免了不必要且危险的复杂度。 |
| **3** | **函数是否符合预期 / 输入校验** | ⚠️ 缺校验 | 初稿允许 `createTodo("")` 存空待办；`toggle` 传越界 id 时报错信息不友好。→ 加 `require(bytes(text).length > 0, "Todo: empty text")`；统一用内部 `_requireTodo` 做 `require(id < length, "Todo: invalid id")`，报错清晰、逻辑集中。 |
| **4** | **是否有潜在安全风险** | ✅ 已评估 | 无任何外部调用 / 转账 → **无重整（reentrancy）风险**；无 owner / 无特权函数 → **无越权入口**；计数走 0.8.x 内建溢出保护。`getTodos` 返回整个数组，待办越多 gas 越高，但只在 `view`（链下 `eth_call`）使用，可接受。 |
| **5** | **命名与可读性** | ⚠️ 可改进 | `toggle` → `toggleTodo`；补 `updateText`、`getTodo`、`todoCount` 等符合直觉的接口；三个事件都加 `indexed user/id` 方便链下按人/按条检索；补 NatSpec 中文注释。 |
| **6** | **是否能编译 & 通过测试** | ✅ 通过 | `forge build` 通过；新增 7 条测试 `forge test` 全绿（见下）。 |

## 5. 我对 AI 输出做的修改 / 最终判断汇总

1. 全局 `Todo[]` **改为 `mapping(address => Todo[])`**，从结构上消除越权（并删掉 `owner` 字段）。
2. **删掉 swap-and-pop 的 `deleteTodo`**，避免 id 漂移；文档里说明如需删除应走软删除。
3. 加输入校验：空文本 revert、无效 id 统一 revert 且报错清晰。
4. 补 `updateText` / `getTodo` / `getTodos` / `todoCount` 与三个带 `indexed` 的事件。
5. 重命名、补中文 NatSpec，逻辑集中到 `_requireTodo`。
6. 补一套单元测试（新增 / 空文本 revert / 切换 / 改文本 / 无效 id / 用户隔离 / 全量读取）。

**最终判断**：AI 出初稿很快，但它默认的「全局数组 + 无 owner 校验」是典型越权写法，`deleteTodo` 的 swap-and-pop 又是会坑到前端的隐蔽 bug——**数据结构的权限边界和删除语义必须人工把关**，不能照单全收。

## 6. 最终合约与验证

- 合约源码：[`src/TodoList.sol`](../src/TodoList.sol)
- 测试：[`test/TodoList.t.sol`](../test/TodoList.t.sol)

```
$ forge test --match-contract TodoListTest -vv
[PASS] test_CreateTodo()
[PASS] test_GetTodosReturnsAll()
[PASS] test_RevertWhen_EmptyText()
[PASS] test_RevertWhen_InvalidId()
[PASS] test_ToggleTodo()
[PASS] test_UpdateText()
[PASS] test_UsersAreIsolated()
Suite result: ok. 7 passed; 0 failed; 0 skipped
```
