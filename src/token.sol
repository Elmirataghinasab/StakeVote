// SPDX-License-Identifier: MIT
pragma solidity ^0.8.2;

import {ERC20} from "../lib/openzeppelin-contracts/contracts/token/ERC20/ERC20.sol";



/// @title Token (VT)
/// @notice A plain ERC20 used as StakeVote's voting-power and participation-fee asset.
///         The full initial supply is minted to the deployer on creation.
contract Token is ERC20{

    /// @param initialSupply total VT to mint to the deployer, in the smallest unit (18 decimals).
    constructor(uint256 initialSupply)ERC20("VOTETOKEN", "VT") {

        _mint(msg.sender, initialSupply);

    }
    
}