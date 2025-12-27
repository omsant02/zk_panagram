// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC1155} from "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IVerifier} from "./Verifier.sol";

contract Panagram is ERC1155, Ownable {
    IVerifier public s_verifier;
    bytes32 public s_answer;
    address public s_currentRoundWinner;

    uint256 public constant MIN_DURATION = 10800;
    uint256 public s_roundStartTime;
    uint256 public s_currentRound;

    mapping (address => uint256) public s_lastCorrectGuessRound;

    //Events
    event Panagram_VerifierUpdated(IVerifier verifier);
    event Panagram_NewRoundStarted(bytes32 answer);
    event Panagram__WinnerCrowned(address indexed winner, uint256 round);
    event Panagram__RunnerUpCrowned(address indexed runnerUp, uint256 indexed round);

    //Errors
    error Panagram__MinTimeNotPassed(uint256 minDuration, uint256 timePassed);
    error Panagram_NoRoundWinner();
    error Panagram__FirstPanagramNotSet();
    error Panagram__AlreadyGuessedCorrectly(uint256 round, address user);
    error Panagram__InvalidProof();

    constructor(IVerifier _verifier) ERC1155("ipfs://QmQ5DKzMRSp7aDTZVPsZW8HHmbDAEbmJ5GJFV1r4Qxha2W/{id}.json") Ownable(msg.sender) {
        s_verifier = _verifier;
    }

    function newRound(bytes32 _answer) external onlyOwner{
        if(s_roundStartTime == 0){
            s_roundStartTime = block.timestamp;
        } else {
            if (block.timestamp < s_roundStartTime + MIN_DURATION) {
                revert Panagram__MinTimeNotPassed(MIN_DURATION, block.timestamp - s_roundStartTime);
            } 
            if (s_currentRoundWinner == address(0)) {
                revert Panagram_NoRoundWinner();
            }
                s_roundStartTime = block.timestamp;
                s_currentRoundWinner = address(0);
                s_answer = _answer;
        }
        s_currentRound++;
        emit Panagram_NewRoundStarted(_answer);   
    }

    function makeGuess(bytes memory proof) external returns (bool) {
        if (s_currentRound == 0) {
            revert Panagram__FirstPanagramNotSet();
        }
        if (s_lastCorrectGuessRound[msg.sender] == s_currentRound) {
            revert Panagram__AlreadyGuessedCorrectly(s_currentRound, msg.sender);
        }

        bytes32[] memory publicInputs = new bytes32[](1);
        publicInputs[0] = s_answer;
        bool proofResult = s_verifier.verify(proof, publicInputs);
        if (!proofResult) {
            revert Panagram__InvalidProof();
        }

        s_lastCorrectGuessRound[msg.sender] = s_currentRound;
        if (s_currentRoundWinner == address(0)) {
            s_currentRoundWinner = msg.sender;
            _mint(msg.sender, 0, 1, "");
            emit Panagram__WinnerCrowned(msg.sender, s_currentRound);
        } else {
            _mint(msg.sender, 1, 1, "");
            emit Panagram__RunnerUpCrowned(msg.sender, s_currentRound);
        }

        return proofResult;
    }

    function setVerifier(IVerifier _verifier) external onlyOwner{
        s_verifier = _verifier;
        emit Panagram_VerifierUpdated(_verifier);
    }
}