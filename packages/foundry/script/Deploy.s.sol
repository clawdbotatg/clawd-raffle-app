//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import { DeployCLAWDRaffle } from "./DeployCLAWDRaffle.s.sol";

contract DeployScript is ScaffoldETHDeploy {
  function run() external {
    DeployCLAWDRaffle deployRaffle = new DeployCLAWDRaffle();
    deployRaffle.run();
  }
}
