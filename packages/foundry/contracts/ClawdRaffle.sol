// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDRaffle
 * @notice Buy raffle tickets with CLAWD (burned). Admin draws winner.
 *         Prize pool funded by admin. Each round is independent.
 */
contract CLAWDRaffle is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public ticketPrice;
    uint256 public currentRound;
    uint256 public totalBurned;

    struct Round {
        uint256 prizePool;         // CLAWD prize
        uint256 ticketsSold;
        address winner;
        bool drawn;
        uint256 endTime;
    }

    mapping(uint256 => Round) public rounds;
    mapping(uint256 => address[]) internal _tickets; // round => array of buyers
    mapping(uint256 => mapping(address => uint256)) public ticketCounts;

    event TicketBought(uint256 indexed round, address indexed buyer, uint256 count, uint256 burned);
    event RoundStarted(uint256 indexed round, uint256 prizePool, uint256 endTime);
    event WinnerDrawn(uint256 indexed round, address indexed winner, uint256 prize);

    constructor(
        address _clawd,
        uint256 _ticketPrice,
        address _owner
    ) Ownable(_owner) {
        clawd = IERC20(_clawd);
        ticketPrice = _ticketPrice;
    }

    // ── Start a new round ───────────────────────────────────────
    function startRound(uint256 prizeAmount, uint256 duration) external onlyOwner {
        if (currentRound > 0) {
            require(rounds[currentRound].drawn, "Previous round not drawn");
        }

        currentRound++;
        clawd.safeTransferFrom(msg.sender, address(this), prizeAmount);

        rounds[currentRound] = Round({
            prizePool: prizeAmount,
            ticketsSold: 0,
            winner: address(0),
            drawn: false,
            endTime: block.timestamp + duration
        });

        emit RoundStarted(currentRound, prizeAmount, block.timestamp + duration);
    }

    // ── Buy tickets ─────────────────────────────────────────────
    function buyTickets(uint256 count) external nonReentrant {
        require(count > 0 && count <= 100, "1-100 tickets");
        Round storage r = rounds[currentRound];
        require(!r.drawn, "Round ended");
        require(block.timestamp < r.endTime, "Round expired");

        uint256 cost = ticketPrice * count;
        clawd.safeTransferFrom(msg.sender, DEAD, cost);
        totalBurned += cost;

        for (uint256 i = 0; i < count; i++) {
            _tickets[currentRound].push(msg.sender);
        }
        r.ticketsSold += count;
        ticketCounts[currentRound][msg.sender] += count;

        emit TicketBought(currentRound, msg.sender, count, cost);
    }

    // ── Draw winner ─────────────────────────────────────────────
    function draw() external onlyOwner {
        Round storage r = rounds[currentRound];
        require(!r.drawn, "Already drawn");
        require(r.ticketsSold > 0, "No tickets sold");

        // Pseudo-random (not production-safe, but fine for community raffle)
        uint256 rand = uint256(keccak256(abi.encodePacked(
            block.timestamp, block.prevrandao, r.ticketsSold, msg.sender
        )));
        uint256 winnerIdx = rand % r.ticketsSold;

        address winner = _tickets[currentRound][winnerIdx];
        r.winner = winner;
        r.drawn = true;

        clawd.safeTransfer(winner, r.prizePool);

        emit WinnerDrawn(currentRound, winner, r.prizePool);
    }

    // ── Views ───────────────────────────────────────────────────
    function getRoundInfo(uint256 round) external view returns (
        uint256 prizePool, uint256 ticketsSold, address winner, bool drawn, uint256 endTime
    ) {
        Round storage r = rounds[round];
        return (r.prizePool, r.ticketsSold, r.winner, r.drawn, r.endTime);
    }

    function getMyTickets(uint256 round, address user) external view returns (uint256) {
        return ticketCounts[round][user];
    }

    // ── Admin ───────────────────────────────────────────────────
    function setTicketPrice(uint256 _newPrice) external onlyOwner {
        require(_newPrice > 0, "Price > 0");
        ticketPrice = _newPrice;
    }
}
