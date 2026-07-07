// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

/// @title TodoList - 一个最小的链上待办事项合约
/// @notice 每个地址维护自己的一组待办；只有本人能新增/修改自己的待办（最小权限）。
/// @dev 用 mapping(address => Todo[]) 做隔离，从数据结构上保证一个地址碰不到另一个地址的数据；
///      无管理员、无特权函数。
contract TodoList {
    struct Todo {
        string text;
        bool completed;
    }

    /// @dev 每个地址对应自己的待办列表；id 即该地址列表中的索引
    mapping(address => Todo[]) private _todos;

    event TodoCreated(address indexed user, uint256 indexed id, string text);
    event TodoToggled(address indexed user, uint256 indexed id, bool completed);
    event TodoTextUpdated(address indexed user, uint256 indexed id, string text);

    /// @notice 新建一条待办，返回它在调用者列表中的 id
    function createTodo(string calldata text) external returns (uint256 id) {
        require(bytes(text).length > 0, "Todo: empty text");
        id = _todos[msg.sender].length;
        _todos[msg.sender].push(Todo({text: text, completed: false}));
        emit TodoCreated(msg.sender, id, text);
    }

    /// @notice 切换调用者某条待办的完成状态
    function toggleTodo(uint256 id) external {
        Todo storage todo = _requireTodo(msg.sender, id);
        todo.completed = !todo.completed;
        emit TodoToggled(msg.sender, id, todo.completed);
    }

    /// @notice 修改调用者某条待办的文本
    function updateText(uint256 id, string calldata text) external {
        require(bytes(text).length > 0, "Todo: empty text");
        Todo storage todo = _requireTodo(msg.sender, id);
        todo.text = text;
        emit TodoTextUpdated(msg.sender, id, text);
    }

    /// @notice 读取某地址的某条待办
    function getTodo(address user, uint256 id) external view returns (string memory text, bool completed) {
        Todo storage todo = _requireTodo(user, id);
        return (todo.text, todo.completed);
    }

    /// @notice 读取某地址的全部待办
    function getTodos(address user) external view returns (Todo[] memory) {
        return _todos[user];
    }

    /// @notice 某地址的待办数量
    function todoCount(address user) external view returns (uint256) {
        return _todos[user].length;
    }

    /// @dev 校验 id 有效并返回对应待办的 storage 引用
    function _requireTodo(address user, uint256 id) private view returns (Todo storage) {
        require(id < _todos[user].length, "Todo: invalid id");
        return _todos[user][id];
    }
}
