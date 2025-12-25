// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Script.sol";
import {MockERC20} from "../src/mocks/MockERC20.sol";

contract FundPool is Script {
    function run() external {
        address avax0Addr = vm.envAddress("AVAX0_ADDRESS");
        address poolAddr  = vm.envAddress("POOL_ADDRESS");

        vm.startBroadcast();

        // Mint 1,000,000 AVAX0 to the pool for testing
        MockERC20(avax0Addr).mint(poolAddr, 1_000_000 ether);

        vm.stopBroadcast();

        console2.log("Minted AVAX0 to pool:", poolAddr);
    }
}
