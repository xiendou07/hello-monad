// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {CheckIn} from "../src/CheckIn.sol";

contract CheckInTest is Test {
    CheckIn public checkIn;
    address alice = address(0xA11CE);

    function setUp() public {
        checkIn = new CheckIn();
        // 把时间设到第 100 天的中午，方便按“天”推进
        vm.warp(100 days + 12 hours);
    }

    function test_FirstCheckIn() public {
        vm.prank(alice);
        checkIn.checkIn();
        assertEq(checkIn.totalCheckIns(alice), 1);
        assertEq(checkIn.currentStreak(alice), 1);
        assertEq(checkIn.longestStreak(alice), 1);
        assertTrue(checkIn.hasCheckedInToday(alice));
    }

    function test_RevertWhen_CheckInTwiceSameDay() public {
        vm.startPrank(alice);
        checkIn.checkIn();
        vm.warp(block.timestamp + 1 hours); // 仍是同一 UTC 日
        vm.expectRevert("CheckIn: already checked in today");
        checkIn.checkIn();
        vm.stopPrank();
    }

    function test_ConsecutiveDaysBuildStreak() public {
        vm.startPrank(alice);
        checkIn.checkIn(); // day 100
        vm.warp(block.timestamp + 1 days);
        checkIn.checkIn(); // day 101
        vm.warp(block.timestamp + 1 days);
        checkIn.checkIn(); // day 102
        vm.stopPrank();

        assertEq(checkIn.totalCheckIns(alice), 3);
        assertEq(checkIn.currentStreak(alice), 3);
        assertEq(checkIn.longestStreak(alice), 3);
    }

    function test_SkippingADayResetsStreak() public {
        vm.startPrank(alice);
        checkIn.checkIn(); // day 100, streak 1
        vm.warp(block.timestamp + 1 days);
        checkIn.checkIn(); // day 101, streak 2
        vm.warp(block.timestamp + 2 days); // 跳过 day 102
        checkIn.checkIn(); // day 103, streak 重置为 1
        vm.stopPrank();

        assertEq(checkIn.currentStreak(alice), 1);
        assertEq(checkIn.longestStreak(alice), 2); // 历史最长仍保留
        assertEq(checkIn.totalCheckIns(alice), 3);
    }

    function test_HasCheckedInTodayIsFalseForNewUser() public view {
        assertFalse(checkIn.hasCheckedInToday(alice));
    }
}
