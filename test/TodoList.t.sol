// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {TodoList} from "../src/TodoList.sol";

contract TodoListTest is Test {
    TodoList public todo;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);

    function setUp() public {
        todo = new TodoList();
    }

    function test_CreateTodo() public {
        vm.prank(alice);
        uint256 id = todo.createTodo("write build log");
        assertEq(id, 0);
        assertEq(todo.todoCount(alice), 1);
        (string memory text, bool completed) = todo.getTodo(alice, 0);
        assertEq(text, "write build log");
        assertFalse(completed);
    }

    function test_RevertWhen_EmptyText() public {
        vm.prank(alice);
        vm.expectRevert("Todo: empty text");
        todo.createTodo("");
    }

    function test_ToggleTodo() public {
        vm.startPrank(alice);
        todo.createTodo("task");
        todo.toggleTodo(0);
        vm.stopPrank();
        (, bool completed) = todo.getTodo(alice, 0);
        assertTrue(completed);
    }

    function test_UpdateText() public {
        vm.startPrank(alice);
        todo.createTodo("old");
        todo.updateText(0, "new");
        vm.stopPrank();
        (string memory text,) = todo.getTodo(alice, 0);
        assertEq(text, "new");
    }

    function test_RevertWhen_InvalidId() public {
        vm.prank(alice);
        vm.expectRevert("Todo: invalid id");
        todo.toggleTodo(0); // alice 还没有任何待办
    }

    function test_UsersAreIsolated() public {
        vm.prank(alice);
        todo.createTodo("alice task");

        // bob 没有待办，操作 id 0 会因 "invalid id" revert，碰不到 alice 的数据
        vm.prank(bob);
        vm.expectRevert("Todo: invalid id");
        todo.toggleTodo(0);

        // alice 的待办不受影响
        (, bool completed) = todo.getTodo(alice, 0);
        assertFalse(completed);
        assertEq(todo.todoCount(bob), 0);
    }

    function test_GetTodosReturnsAll() public {
        vm.startPrank(alice);
        todo.createTodo("a");
        todo.createTodo("b");
        vm.stopPrank();
        TodoList.Todo[] memory list = todo.getTodos(alice);
        assertEq(list.length, 2);
        assertEq(list[0].text, "a");
        assertEq(list[1].text, "b");
    }
}
