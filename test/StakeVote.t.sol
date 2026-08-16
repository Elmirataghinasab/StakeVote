// SPDX-License-Identifier: MIT
pragma solidity ^0.8.2;


import {Token} from "../src/token.sol";
import {Test} from "forge-std/Test.sol";
import {StakeVote} from "../src/StakeVote.sol";
import {StakeVoteScript} from "../script/StakeVote.s.sol";


contract StakeVoteTest is Test{
    StakeVoteScript deploy;
    Token token;
    StakeVote votedapp;


    address user1=address(2);
    address user2=address(3);
    address user3=address(4);
    address user4=address(5);
    address user5=address(6);
    address owner;
    uint256 initialSupply=100e18;
    uint256 decimal;

     function setUp()public{
        deploy= new StakeVoteScript();
        token=deploy.runToken(initialSupply);
        votedapp=deploy.runStakeVote(address(token));
        owner=votedapp.getOwner();
        decimal=votedapp.getDecimal();

    }


    function testparticipate()public{
        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 20*decimal));
        vm.stopPrank();

        vm.startPrank(user1); 
        token.approve(address(votedapp),20*decimal);          
        votedapp.participate(true);
        vm.stopPrank();

        assertEq(19,votedapp.getSupportVotes());
        assertEq(0,votedapp.getRejectionVotes());
        assertEq(votedapp.getIfUserVoted(user1),true);
    }


    function testelection()public{
        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 20*decimal));
        assertTrue(token.transfer(user2, 20*decimal));
        assertTrue(token.transfer(user3, 60*decimal));
        vm.stopPrank();

        vm.startPrank(user1); 
        token.approve(address(votedapp),20*decimal);          
        votedapp.participate(true);
        vm.stopPrank();
        vm.startPrank(user2); 
        token.approve(address(votedapp),20*decimal);          
        votedapp.participate(true);
        vm.stopPrank();
        vm.startPrank(user3); 
        token.approve(address(votedapp),60*decimal);          
        votedapp.participate(false);
        vm.stopPrank();

        vm.warp(block.timestamp + votedapp.getInitialTime() + votedapp.getDeadline());
        vm.startPrank(owner);
        bool success=votedapp.election();
        vm.stopPrank();

        assertEq(false,success);
        assertEq(votedapp.getWinner(),false);


    }
    function testParticipteReverts()public{

        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 10*decimal));
        vm.stopPrank();

        vm.startPrank(user1); 
        token.approve(address(votedapp),10*decimal);  
        vm.expectRevert();        
        votedapp.participate(true);
        vm.stopPrank();



        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 10*decimal));
        vm.stopPrank();
        vm.startPrank(user1); 
        token.approve(address(votedapp),20*decimal); 
        votedapp.participate(true); 
        vm.expectRevert();        
        votedapp.participate(true);
        vm.stopPrank();

    }

    function testElectionsRevert()public{

        vm.startPrank(owner);
        vm.expectRevert();
        votedapp.election();
        vm.stopPrank();

    }

    function testParticipateRevertsAfterDeadline()public{
        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 20*decimal));
        vm.stopPrank();

        vm.warp(block.timestamp + votedapp.getDeadline() + 1);

        vm.startPrank(user1);
        token.approve(address(votedapp),20*decimal);
        vm.expectRevert(StakeVote.StakeVote_VotingHasEnded.selector);
        votedapp.participate(true);
        vm.stopPrank();
    }

    function testElectionCannotBeFinalizedTwice()public{
        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 20*decimal));
        vm.stopPrank();

        vm.startPrank(user1);
        token.approve(address(votedapp),20*decimal);
        votedapp.participate(true);
        vm.stopPrank();

        vm.warp(block.timestamp + votedapp.getDeadline() + 1);

        vm.startPrank(owner);
        votedapp.election();
        assertTrue(votedapp.isElectionFinalized());

        vm.expectRevert(StakeVote.StakeVote_ElectionAlreadyFinalized.selector);
        votedapp.election();
        vm.stopPrank();
    }

    function testNonOwnerCannotFinalizeElection()public{
        vm.warp(block.timestamp + votedapp.getDeadline() + 1);

        vm.startPrank(user1);
        vm.expectRevert(StakeVote.StakeVote_OnlyOwnerCanCallThisFunction.selector);
        votedapp.election();
        vm.stopPrank();
    }

    function testParticipateRevertsWithExactlyTenTokens()public{
        // 10 VT is NOT enough: 1 VT is spent as the participation fee,
        // leaving 9 VT of voting power, below the 10 VT minimum.
        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 10*decimal));
        vm.stopPrank();

        vm.startPrank(user1);
        token.approve(address(votedapp),10*decimal);
        vm.expectRevert(StakeVote.StakeVote_YouShouldHoldMoreVT.selector);
        votedapp.participate(true);
        vm.stopPrank();
    }

    function testOwnerCanWithdrawFees()public{
        vm.startPrank(owner);
        assertTrue(token.transfer(user1, 20*decimal));
        assertTrue(token.transfer(user2, 20*decimal));
        vm.stopPrank();

        vm.startPrank(user1);
        token.approve(address(votedapp),20*decimal);
        votedapp.participate(true);
        vm.stopPrank();

        vm.startPrank(user2);
        token.approve(address(votedapp),20*decimal);
        votedapp.participate(false);
        vm.stopPrank();

        // 2 users each paid a 1 VT participation fee -> 2 VT sitting in the contract.
        assertEq(token.balanceOf(address(votedapp)), 2*decimal);

        address recipient = address(9999);
        vm.startPrank(owner);
        uint256 withdrawn = votedapp.withdrawFees(recipient);
        vm.stopPrank();

        assertEq(withdrawn, 2*decimal);
        assertEq(token.balanceOf(recipient), 2*decimal);
        assertEq(token.balanceOf(address(votedapp)), 0);
    }

    function testNonOwnerCannotWithdrawFees()public{
        vm.startPrank(user1);
        vm.expectRevert(StakeVote.StakeVote_OnlyOwnerCanCallThisFunction.selector);
        votedapp.withdrawFees(user1);
        vm.stopPrank();
    }

    function testWithdrawFeesRevertsWhenNothingToWithdraw()public{
        vm.startPrank(owner);
        vm.expectRevert(StakeVote.StakeVote_NothingToWithdraw.selector);
        votedapp.withdrawFees(owner);
        vm.stopPrank();
    }

}
