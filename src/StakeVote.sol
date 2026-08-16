// SPDX-License-Identifier: MIT
pragma solidity ^0.8.2;


/////imports/////

///interaces////
interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function transfer(address recipient, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
}


/// @title StakeVote
/// @notice A single-proposal, token-weighted vote. Anyone holding enough VT
///         can cast one vote (support or reject), weighted by their VT balance
///         at the time of voting. After a fixed deadline, the owner finalizes
///         the result.
/// @dev This is a single up-or-down poll, not a multi-proposal governance
///      system: there's one hardcoded proposal per deployment, and the result
///      of election() is just recorded on-chain — nothing is automatically
///      executed as a consequence of the outcome. To run a new vote, deploy a
///      fresh instance.
contract StakeVote {

    ///errors/// 
    error StakeVote_YouShouldHoldMoreVT();
    error StakeVote_YouHaveVotedBefore();
    error StakeVote_ParticipateFailed();
    error StakeVote_TheProposalIsStillGoingOn();
    error StakeVote_TheVotesAreEqualTryProposalAgain();
    error StakeVote_OnlyOwnerCanCallThisFunction();
    error StakeVote_VotingHasEnded();
    error StakeVote_ElectionAlreadyFinalized();
    error StakeVote_NothingToWithdraw();
    error StakeVote_WithdrawFailed();


    ///events/// 
    /// @notice Emitted every time someone successfully casts a vote.
    event userVoted(address indexed user,bool indexed vote);
    /// @notice Emitted once, when election() finalizes the result.
    event ProposalEnded();
    /// @notice Emitted when the owner withdraws accumulated participation fees.
    event FeesWithdrawn(address indexed to, uint256 amount);


    ///variables///
    /// @dev Total voting power (VT balance, post-fee) accumulated on the "yes" side.
    uint256 private supportVotes=0;
    /// @dev Total voting power (VT balance, post-fee) accumulated on the "no" side.
    uint256 private rejectionVotes=0;
    /// @dev Final result once election() has run: true = support won, false = reject won.
    bool  private winner;
    /// @dev Set true the first time election() succeeds; blocks re-finalizing.
    bool private electionFinalized;
    /// @dev VT uses 18 decimals, same as standard ERC20 tokens.
    uint256 constant private DECIMALS=10**18;
    /// @dev Address allowed to call election() and withdrawFees(); set at deploy time.
    address immutable OWNER;
    /// @dev Voting window length in seconds (2,592,000 = 30 days).
    uint256 constant private DEADLINE=2592000; //deadLine is 1 month
    /// @dev Timestamp voting opened; deadline = INITIALTIME + DEADLINE.
    uint256 immutable INITIALTIME;

    ///arrays///
    /// @dev Tracks whether an address has already voted, to prevent double-voting.
    mapping (address => bool) ifUserVoted;


    /// @notice The ERC20 token used both as the vote-weighting asset and the
    ///         per-vote participation fee.
    IERC20 public immutable VT;

    /// @param votetoken address of the VT ERC20 token contract used for voting power.
    constructor(address votetoken){

        OWNER=msg.sender;
        VT= IERC20(votetoken);
        INITIALTIME = block.timestamp;

    }

    /// @dev Restricts a function to the address that deployed this contract.
    modifier onlyOwner() {
        _onlyOwner();
        _;
    }

    function _onlyOwner() internal view {
        if (msg.sender != OWNER){
            revert StakeVote_OnlyOwnerCanCallThisFunction();
        }
    }

    /// @notice Cast a vote. Costs a 1 VT participation fee, pulled from the
    ///         caller via transferFrom (requires prior approve()). Voting
    ///         power is the caller's VT balance *after* the fee is paid, so
    ///         you need 11 VT total to meet the 10 VT minimum afterward.
    /// @param vote true = vote in support, false = vote to reject.
    function participate(bool vote)public{

        if(block.timestamp >= INITIALTIME+DEADLINE){
            revert StakeVote_VotingHasEnded();
        }

        if(ifUserVoted[msg.sender] == true){
            revert StakeVote_YouHaveVotedBefore();
        }

        // Check eligibility BEFORE spending gas on a token transfer that
        // would just get rolled back anyway if the user doesn't qualify.
        // Note: the 1 VT participation fee is paid out of the same balance,
        // so a user needs 11 VT to end up with >=10 VT of voting power.
        uint256 balanceBeforeFee = VT.balanceOf(msg.sender)/DECIMALS;
        if(balanceBeforeFee < 11){
            revert StakeVote_YouShouldHoldMoreVT();
        }

        // Pull the 1 VT participation fee into this contract.
        bool success=VT.transferFrom(msg.sender,address(this),1*DECIMALS);
        if(!success){
            revert StakeVote_ParticipateFailed();
        }

        // Voting power = whatever VT the caller has left after paying the fee.
        uint256 powerOfUser=VT.balanceOf(msg.sender)/DECIMALS;

        if(vote == true){
            supportVotes+=powerOfUser;
        }else if(vote ==false){
            rejectionVotes+=powerOfUser;
        }
        ifUserVoted[msg.sender]=true;

        emit userVoted(msg.sender,vote);
    }

    /// @notice Finalizes the vote after the deadline has passed. Owner-only,
    ///         and can only succeed once — a second call reverts.
    /// @return winner true if support votes outweighed reject votes, false otherwise.
    function election()public onlyOwner returns (bool){
        if (block.timestamp < INITIALTIME+DEADLINE){
                revert StakeVote_TheProposalIsStillGoingOn();
        }
        if (electionFinalized){
            revert StakeVote_ElectionAlreadyFinalized();
        }
        if ( supportVotes > rejectionVotes){
            winner=true;
        }else if(rejectionVotes > supportVotes){
            winner=false;
        }else{
            // Exact tie: there's no rule for breaking it, so this reverts
            // rather than silently picking a side. Caller should wait for
            // more votes, or redeploy the proposal.
            revert StakeVote_TheVotesAreEqualTryProposalAgain();
        }
        electionFinalized = true;
        emit ProposalEnded();
        return winner;
    }

    /// @notice Withdraws the VT tokens collected as participation fees to `to`.
    /// @dev Owner-only. Withdraws the contract's entire VT balance, which is
    ///      made up solely of the 1 VT fee paid by each voter in participate().
    function withdrawFees(address to) public onlyOwner returns (uint256 amount) {
        amount = VT.balanceOf(address(this));
        if (amount == 0) {
            revert StakeVote_NothingToWithdraw();
        }

        bool success = VT.transfer(to, amount);
        if (!success) {
            revert StakeVote_WithdrawFailed();
        }

        emit FeesWithdrawn(to, amount);
    }

    ///Getter Functions///
    /// @notice Returns the final result. Reverts if the deadline hasn't passed yet
    ///         (this does NOT check whether election() has actually been called —
    ///         see isElectionFinalized() for that).
    function getWinner()public view returns(bool){
        if(block.timestamp < INITIALTIME+DEADLINE){
            revert StakeVote_TheProposalIsStillGoingOn();
        }else{
            return winner;
        }
    }
    /// @notice Current accumulated "support" voting power.
    function getSupportVotes()public view returns(uint256){
        return supportVotes;
    }
    /// @notice Current accumulated "reject" voting power.
    function getRejectionVotes()public view returns(uint256){
        return rejectionVotes;
    } 
    /// @notice The address allowed to call election() and withdrawFees().
    function getOwner()public view returns(address){
        return OWNER;
        }
    /// @notice The decimal scaling factor used for VT (10**18).
    function getDecimal()public pure returns(uint256){
            return DECIMALS;
        }  
    /// @notice Unix timestamp when voting opened.
    function getInitialTime()public view returns(uint256){
            return INITIALTIME;
        }
    /// @notice Length of the voting window in seconds (30 days).
    function getDeadline()public pure returns(uint256){
        return DEADLINE;
    }
    /// @notice Whether `user` has already cast a vote.
    function getIfUserVoted(address user)public view returns(bool){
        return ifUserVoted[user];
    }
    /// @notice Whether election() has already been called and finalized.
    function isElectionFinalized()public view returns(bool){
        return electionFinalized;
    }
}
