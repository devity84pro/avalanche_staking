// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Test.sol";
import {MockERC20} from "../../src/mocks/MockERC20.sol";
import {Avax0BondingPool} from "../../src/pools/Avax0BondingPool.sol";

contract Avax0BondingPoolTest is Test {
    MockERC20 avax0;
    Avax0BondingPool pool;

    address alice = address(0xA11CE);
    address treasury = address(0xBEEF);

    function setUp() public {
        avax0 = new MockERC20("Mock AVAX0", "mAVAX0");

        // 1 AVAX -> 2 AVAX0
        uint256 rateWad = 2e18;

        pool = new Avax0BondingPool(address(avax0), rateWad, treasury);

        // Fund pool with AVAX0 so it can pay out
        avax0.mint(address(pool), 1_000_000 ether);

        // Give Alice AVAX for deposits
        vm.deal(alice, 100 ether);
    }

    function test_depositPaysImmediately() public {
        vm.prank(alice);
        pool.deposit{value: 10 ether}();

        assertEq(avax0.balanceOf(alice), 20 ether);
        assertEq(address(pool).balance, 10 ether);

        assertEq(pool.depositedAvax(alice), 10 ether);
        assertEq(pool.totalDepositedAvax(), 10 ether);
    }

    function test_ownerCanChangeRate() public {
        pool.setRateWad(3e18);

        vm.prank(alice);
        pool.deposit{value: 4 ether}();

        assertEq(avax0.balanceOf(alice), 12 ether);
    }

    function test_ownerWithdrawsAvaxToTreasury() public {
        vm.prank(alice);
        pool.deposit{value: 7 ether}();

        uint256 beforeTreasury = treasury.balance;
        pool.withdrawAvax(5 ether);

        assertEq(treasury.balance, beforeTreasury + 5 ether);
        assertEq(address(pool).balance, 2 ether);
    }

    function test_revertsIfNotEnoughAvax0() public {
        // Create a new pool with SAME AVAX0 token but do NOT fund it
        Avax0BondingPool emptyPool = new Avax0BondingPool(address(avax0), 2e18, treasury);

        vm.deal(alice, 10 ether);

        vm.prank(alice);
        vm.expectRevert(); // any revert is fine here
        emptyPool.deposit{value: 1 ether}();
    }
}
