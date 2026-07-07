// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

/// @title CheckIn - 一个最小的链上打卡合约
/// @notice 每个地址每个 UTC 自然日最多打卡一次，记录累计次数、当前连续天数与历史最长连续天数。
/// @dev 无管理员、无特权函数：所有状态只能由地址本人通过 checkIn() 更新（最小权限原则）。
contract CheckIn {
    /// @notice 用户上一次打卡的“天序号”(UTC 天 = block.timestamp / 1 days)；0 表示从未打卡
    mapping(address => uint256) public lastCheckInDay;

    /// @notice 用户累计打卡次数
    mapping(address => uint256) public totalCheckIns;

    /// @notice 用户当前连续打卡天数
    mapping(address => uint256) public currentStreak;

    /// @notice 用户历史最长连续打卡天数
    mapping(address => uint256) public longestStreak;

    /// @notice 打卡成功时触发
    event CheckedIn(address indexed user, uint256 indexed day, uint256 totalCheckIns, uint256 currentStreak);

    /// @notice 当天打卡；同一 UTC 日重复调用会 revert
    function checkIn() external {
        uint256 today = block.timestamp / 1 days;
        uint256 lastDay = lastCheckInDay[msg.sender];
        require(today > lastDay, "CheckIn: already checked in today");

        // 连续天数：仅当上一次打卡恰好是“昨天”才 +1，否则从 1 重新计
        if (lastDay != 0 && today == lastDay + 1) {
            currentStreak[msg.sender] += 1;
        } else {
            currentStreak[msg.sender] = 1;
        }

        if (currentStreak[msg.sender] > longestStreak[msg.sender]) {
            longestStreak[msg.sender] = currentStreak[msg.sender];
        }

        lastCheckInDay[msg.sender] = today;
        totalCheckIns[msg.sender] += 1;

        emit CheckedIn(msg.sender, today, totalCheckIns[msg.sender], currentStreak[msg.sender]);
    }

    /// @notice 查询某地址今天(UTC)是否已经打卡
    function hasCheckedInToday(address user) external view returns (bool) {
        return lastCheckInDay[user] == block.timestamp / 1 days;
    }
}
