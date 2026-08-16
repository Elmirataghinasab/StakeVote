// SPDX-License-Identifier: MIT
pragma solidity ^0.8.2;


import {Script} from "forge-std/Script.sol";
import {Token} from "../src/token.sol";
import{StakeVote} from "../src/StakeVote.sol";

contract StakeVoteScript is Script{
    function runToken(uint256 initialSupply)external returns (Token){
        vm.startBroadcast();
        Token token = new Token(initialSupply);
        vm.stopBroadcast();

        return token;
    }

    function runStakeVote(address tokenaddress)external returns(StakeVote){
        vm.startBroadcast();
        StakeVote votedapp=new StakeVote(tokenaddress);
        vm.stopBroadcast();

        return votedapp;
    }
}