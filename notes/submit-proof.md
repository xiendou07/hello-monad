Week 1 · AI 辅助开发 · Onchain Todo（链上待办合约）

============================================================
1. 我使用的 Prompt
============================================================
你是一名 Solidity 智能合约工程师。请帮我写一个「最小」的链上 Todo（待办）合约，要求：
用户可新增一条待办（含文本）；可标记完成/取消完成；可修改待办文本；可查询自己的待办列表；
代码尽量精简，pragma ^0.8.13，加中文注释。先给出合约代码，再用中文逐段解释结构。

============================================================
2. AI 生成的主要输出（初稿，未采用，仅作对照）
============================================================
AI 第一版把所有人的待办放进同一个全局数组，且 toggle/delete 不校验归属，删除用 swap-and-pop：

    contract TodoList {
        struct Todo { address owner; string text; bool completed; }
        Todo[] public todos;                       // 所有人共用一个数组
        function createTodo(string memory text) public { todos.push(Todo(msg.sender, text, false)); }
        function toggle(uint256 id) public { todos[id].completed = !todos[id].completed; } // 未校验 owner
        function deleteTodo(uint256 id) public { todos[id] = todos[todos.length-1]; todos.pop(); } // swap-and-pop
    }

AI 的结构解释摘要：struct Todo 表示一条待办；全局数组 todos 存所有人的待办、下标即 id；
createTodo 追加，toggle 翻转完成状态，deleteTodo 用 swap-and-pop 删除。

============================================================
3. 最终合约源码（我修改后的版本）
============================================================
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

/// @title TodoList - 一个最小的链上待办事项合约
/// @notice 每个地址维护自己的一组待办；只有本人能新增/修改自己的待办（最小权限）。
contract TodoList {
    struct Todo {
        string text;
        bool completed;
    }

    mapping(address => Todo[]) private _todos; // 每个地址对应自己的待办列表，id 即索引

    event TodoCreated(address indexed user, uint256 indexed id, string text);
    event TodoToggled(address indexed user, uint256 indexed id, bool completed);
    event TodoTextUpdated(address indexed user, uint256 indexed id, string text);

    function createTodo(string calldata text) external returns (uint256 id) {
        require(bytes(text).length > 0, "Todo: empty text");
        id = _todos[msg.sender].length;
        _todos[msg.sender].push(Todo({text: text, completed: false}));
        emit TodoCreated(msg.sender, id, text);
    }

    function toggleTodo(uint256 id) external {
        Todo storage todo = _requireTodo(msg.sender, id);
        todo.completed = !todo.completed;
        emit TodoToggled(msg.sender, id, todo.completed);
    }

    function updateText(uint256 id, string calldata text) external {
        require(bytes(text).length > 0, "Todo: empty text");
        Todo storage todo = _requireTodo(msg.sender, id);
        todo.text = text;
        emit TodoTextUpdated(msg.sender, id, text);
    }

    function getTodo(address user, uint256 id) external view returns (string memory text, bool completed) {
        Todo storage todo = _requireTodo(user, id);
        return (todo.text, todo.completed);
    }

    function getTodos(address user) external view returns (Todo[] memory) {
        return _todos[user];
    }

    function todoCount(address user) external view returns (uint256) {
        return _todos[user].length;
    }

    function _requireTodo(address user, uint256 id) private view returns (Todo storage) {
        require(id < _todos[user].length, "Todo: invalid id");
        return _todos[user][id];
    }
}

验证：forge build 通过；forge test 中 7 条测试全部通过
（新增 / 空文本 revert / 切换完成 / 改文本 / 无效 id / 用户隔离 / 全量读取）。

============================================================
4. 我做过的人工修改与判断
============================================================
1) 全局 Todo[] 改为 mapping(address => Todo[])，从数据结构上隔离，消除越权，并删掉多余的 owner 字段。
2) 删掉 swap-and-pop 的 deleteTodo（会让最后一条的 id 漂移、坑前端）；最小版本不做删除，
   如需删除应改用「软删除标记」保持 id 稳定。
3) 增加输入校验：空文本 revert；无效 id 统一 revert 且报错清晰（集中到内部函数 _requireTodo）。
4) 补 updateText / getTodo / getTodos / todoCount 接口与三个带 indexed 的事件；
   toggle 重命名为 toggleTodo；补中文 NatSpec 注释。

============================================================
5. 至少 3 条「AI 生成代码需要人工检查的地方」
============================================================
1) 权限边界：AI 默认用全局数组、且 toggle/delete 不校验 msg.sender 归属，任何人都能改/删别人的数据——权限必须人工把关。
2) 删除/数据结构语义：swap-and-pop 删除会悄悄改变最后一条的 id，是坑前端的隐蔽 bug——删除语义要人工确认。
3) 输入校验缺失：AI 允许存空文本、越界 id 报错不友好——边界条件要人工补齐。
4) 安全评估：需人工确认无外部调用（无重整风险）、无特权入口（无越权）、0.8 溢出保护是否到位。
