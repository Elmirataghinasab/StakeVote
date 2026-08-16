# 🗳 StakeVote

## 🌟 Overview
StakeVote is a **decentralized voting application** built on Solidity, allowing users to vote on proposals using a custom ERC20 token. The contract ensures fairness by requiring users to hold a minimum balance of the token before participating in the vote. The voting process is time-bound, ensuring transparent decision-making.

## ✨ Features
✅ **Decentralized Voting** – Users vote using a tokenized voting power system.  
✅ **Token-Based Participation** – Users must hold and transfer tokens to vote. Note: a 1 VT participation fee is deducted from your balance when you vote, so you need **11 VT** to end up with the required 10 VT of voting power afterward.  
✅ **Owner-Restricted Election Process** – Only the contract owner can finalize the election.  
✅ **Time-Limited Proposals** – Voting ends after a set deadline (**1 month**).  
✅ **Secure & Transparent** – Prevents multiple voting attempts & ensures fairness.  

---
## 📜 Smart Contract Details

### ⚠️ Errors
❌ `StakeVote_YouShouldHoldMoreVT` – User must hold more tokens to vote.  
❌ `StakeVote_YouHaveVotedBefore` – User has already voted.  
❌ `StakeVote_ParticipateFailed` – Token transfer failed.  
❌ `StakeVote_TheProposalIsStillGoingOn` – Voting period is not over.  
❌ `StakeVote_TheVotesAreEqualTryProposalAgain` – Votes are tied; proposal should be restarted.  
❌ `StakeVote_OnlyOwnerCanCallThisFunction` – Only the owner can execute specific functions.  
❌ `StakeVote_VotingHasEnded` – Voting is closed; the deadline has passed.  
❌ `StakeVote_ElectionAlreadyFinalized` – `election()` has already been called and finalized.  

### 📢 Events
📌 `userVoted(address user, bool vote)` – Logs a user’s vote.  
📌 `ProposalEnded()` – Emitted when voting concludes.  

### 📊 Contract Variables
- 📈 `SupportVotes` – Number of support votes.  
- 📉 `rejectionVotes` – Number of rejection votes.  
- 🏆 `WINNER` – Stores the election result.  
- 🔢 `DECIMALS` – Token decimal value.  
- 👑 `OWNER` – The contract owner.  
- ⏳ `DEADLINE` – Voting period (**1 month**).  
- 🕰 `INITIALTIME` – Voting start time.  

---
## ⚙️ Functions
### 🗳 **Voting Functions**
🔹 `participate(bool Vote)` – Allows users to vote by transferring tokens.  
🔹 `election()` – Ends the voting process and determines the winner (**owner-only**).  
🔹 `withdrawFees(address to)` – Withdraws the VT tokens collected as participation fees to `to` (**owner-only**).  

### 📡 **Getter Functions**
🔍 `getWinner()` – Returns the election result.  
📊 `getSupportVotes()` – Retrieves support votes count.  
📉 `getRejectionVotes()` – Retrieves rejection votes count.  
👑 `getOwner()` – Returns the contract owner.  
🔢 `getDecimal()` – Returns token decimal value.  
🕰 `getInitialTime()` – Returns the voting start time.  
⏳ `getDeadline()` – Returns the voting deadline.  
🗂 `getIfUserVoted(address user)` – Checks if a user has voted.  
🔒 `isElectionFinalized()` – Returns whether `election()` has already been called.  

---
## 🩹 Changelog / Bug Fixes
- **Voting now closes at the deadline.** `participate()` previously had no deadline check, so votes could still be cast (and change the outcome) after `election()` had already been called. It now reverts with `StakeVote_VotingHasEnded` once the deadline passes.
- **`election()` can no longer be finalized twice.** A new `electionFinalized` flag (exposed via `isElectionFinalized()`) prevents calling `election()` more than once, so the announced result can't silently change on a second call.
- **Eligibility is now checked before the token transfer**, not after — saves gas on a vote that was always going to revert, instead of paying for a transfer that then gets rolled back.
- **Tied-vote handling was tightened** from an implicit fallthrough (`if / else if / if`) to an explicit `if / else if / else`, so the intent (revert on a tie) is unambiguous.
- **Added `withdrawFees(address to)`.** The 1 VT participation fee from every voter previously had no way out of the contract. Owner-only, reverts with `StakeVote_NothingToWithdraw` if the balance is zero.
- **Cleaned up `forge lint` findings:** renamed variables/functions to `mixedCase` (`getWinner`, `getOwner`, `getDecimal`, `getIfUserVoted`, `runStakeVote`, plus internal state), removed unused imports, checked all ERC20 `transfer` return values in tests, and wrapped the `onlyOwner` modifier's logic into an internal function to reduce bytecode size.

---
## 🚀 Installation & Deployment
1. **Clone the Repository:**  
   ```sh
   git clone https://github.com/Elmirataghinasab/StakeVote.git
   cd StakeVote
   ```
2. **Install Foundry:**  
    if you want to run the tests
   ```sh
   curl -L https://foundry.paradigm.xyz | bash
   foundryup
   ```
3. **Compile the Contract:**  
   ```sh
   forge build
   ```
4. **Run Tests:**  
   ```sh
   forge test
   ```

---
## 🤝 Contributing
Contributions are welcome! Please open an **issue** or submit a **pull request**.

---
## 📜 License
This project is licensed under the **MIT License**.

---
## 📬 Contact
For inquiries, reach out via **GitHub issues** or email: [taghinasab8395@gmail.com](mailto:taghinasab8395@gmail.com).

