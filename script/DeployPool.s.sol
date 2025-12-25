// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Script.sol";
import {Avax0BondingPool} from "../src/pools/Avax0BondingPool.sol";

contract DeployPool is Script {
    function run() external {
        address avax0 = vm.envAddress("AVAX0_ADDRESS");
        address treasury = vm.envAddress("TREASURY_ADDRESS");

        // Example: 1 AVAX -> 1 AVAX0
        uint256 rateWad = 1e18;

        vm.startBroadcast(); // uses --account or --private-key from CLI
        Avax0BondingPool pool = new Avax0BondingPool(avax0, rateWad, treasury);
        vm.stopBroadcast();

        console2.log("Pool deployed at:", address(pool));
        console2.log("AVAX0:", avax0);
        console2.log("Treasury:", treasury);
        console2.log("RateWad:", rateWad);
    }
}