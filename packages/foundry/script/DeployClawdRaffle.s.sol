// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import "../contracts/CLAWDRaffle.sol";

contract DeployCLAWDRaffle is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        address clawdToken = 0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07;
        uint256 ticketPrice_ = 10_000 * 1e18;  // 10K CLAWD per ticket
        address owner = 0x11ce532845cE0eAcdA41f72FDc1C88c335981442;

        CLAWDRaffle raffle = new CLAWDRaffle(clawdToken, ticketPrice_, owner);
        console.logString(string.concat("CLAWDRaffle deployed at: ", vm.toString(address(raffle))));
    }
}
