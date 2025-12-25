// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "forge-std/Script.sol";
import {MockERC20} from "../src/mocks/MockERC20.sol";

contract DeployMockAVAX0 is Script {
    function run() external {
        // Load deployer private key from .env
        uint256 deployerKey = vm.envUint("DEPLOYER_PRIVATE_KEY");

        // Start broadcasting transactions
        vm.startBroadcast(deployerKey);

        // Deploy Mock AVAX0 token
        MockERC20 avax0 = new MockERC20("Mock AVAX0", "mAVAX0");

        vm.stopBroadcast();

        // Log deployed address
        console2.log("Mock AVAX0 deployed at:", address(avax0));
    }
}
