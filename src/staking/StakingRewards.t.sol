// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Test.sol";
import {MockERC20} from "../../src/mocks/MockERC20.sol";
import {StakingRewards} from "../../src/staking/StakingRewards.sol";

contract StakingRewardsTest is Test {
    MockERC20 stakeToken;   // mock WAVAX
    MockERC20 rewardToken;  // mock AVAX0
    StakingRewards staking;

    address alice = address(0xA11CE);
    address bob   = address(0xB0B);

    function setUp() public {
        // 1) Create two mock ERC-20 tokens
        stakeToken = new MockERC20("Mock WAVAX", "mWAVAX");
        rewardToken = new MockERC20("Mock AVAX0", "mAVAX0");

        // 2) Deploy staking contract:
        //    users stake stakeToken, earn rewardToken, duration = 7 days
        staking = new StakingRewards(address(stakeToken), address(rewardToken), 7 days);

        // 3) Give users some staking tokens
        stakeToken.mint(alice, 100 ether);
        stakeToken.mint(bob, 100 ether);

        // 4) Fund the staking contract with reward tokens
        //    Total reward pool = 700 tokens for 7 days => 100 tokens per day
        rewardToken.mint(address(staking), 700 ether);

        // 5) Start the reward program (owner is this test contract)
        staking.notifyRewardAmount(700 ether);
    }

    function test_singleUserEarnsAndClaims() public {
        // Alice approves + stakes 100
        vm.startPrank(alice);
        stakeToken.approve(address(staking), type(uint256).max);
        staking.stake(100 ether);

        // Move time forward 1 day
        vm.warp(block.timestamp + 1 days);

        // She should have earned ~100 reward tokens (700/7/day)
        uint256 earned = staking.earned(alice);
        assertApproxEqAbs(earned, 100 ether, 1e12);

        // Claim reward
        uint256 beforeBal = rewardToken.balanceOf(alice);
        staking.getReward();
        uint256 afterBal = rewardToken.balanceOf(alice);

        assertApproxEqAbs(afterBal - beforeBal, earned, 1e12);

        vm.stopPrank();
    }

    function test_twoUsersDifferentEntryTimes() public {
        // Alice stakes at t0
        vm.startPrank(alice);
        stakeToken.approve(address(staking), type(uint256).max);
        staking.stake(100 ether);
        vm.stopPrank();

        // 1 day passes (Alice alone gets full 100)
        vm.warp(block.timestamp + 1 days);

        // Bob stakes at t1
        vm.startPrank(bob);
        stakeToken.approve(address(staking), type(uint256).max);
        staking.stake(100 ether);
        vm.stopPrank();

        // Another day passes (now both share 100 => ~50 each)
        vm.warp(block.timestamp + 1 days);

        uint256 a = staking.earned(alice);
        uint256 b = staking.earned(bob);

        // Day1: Alice ~100
        // Day2: Alice ~50, Bob ~50
        assertApproxEqAbs(a, 150 ether, 1e12);
        assertApproxEqAbs(b, 50 ether, 1e12);
    }

    function test_withdrawDoesNotLoseEarnedRewards() public {
        vm.startPrank(alice);
        stakeToken.approve(address(staking), type(uint256).max);
        staking.stake(100 ether);

        // Let 2 days pass
        vm.warp(block.timestamp + 2 days);
        uint256 earnedBefore = staking.earned(alice);

        // Withdraw part of stake
        staking.withdraw(40 ether);

        // 1 more day passes: she should still earn (on remaining 60)
        vm.warp(block.timestamp + 1 days);
        uint256 earnedAfter = staking.earned(alice);

        assertTrue(earnedAfter > earnedBefore);
        vm.stopPrank();
    }
}
