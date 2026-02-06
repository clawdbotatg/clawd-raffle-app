// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/CLAWDRaffle.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD", "CLAWD") {
        _mint(msg.sender, 100_000_000_000 * 1e18);
    }
}

contract CLAWDRaffleTest is Test {
    CLAWDRaffle public raffle;
    MockCLAWD public clawd;

    address public owner = address(0xBEEF);
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);
    address public carol = address(0xCA201);

    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant TICKET_PRICE = 10_000 * 1e18;
    uint256 constant PRIZE = 1_000_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        raffle = new CLAWDRaffle(address(clawd), TICKET_PRICE, owner);

        clawd.transfer(alice, 10_000_000 * 1e18);
        clawd.transfer(bob, 10_000_000 * 1e18);
        clawd.transfer(carol, 10_000_000 * 1e18);
        clawd.transfer(owner, 100_000_000 * 1e18);

        vm.prank(alice); clawd.approve(address(raffle), type(uint256).max);
        vm.prank(bob); clawd.approve(address(raffle), type(uint256).max);
        vm.prank(carol); clawd.approve(address(raffle), type(uint256).max);
        vm.prank(owner); clawd.approve(address(raffle), type(uint256).max);
    }

    function _startRound() internal {
        vm.prank(owner);
        raffle.startRound(PRIZE, 7 days);
    }

    function test_InitialState() public view {
        assertEq(raffle.currentRound(), 0);
        assertEq(raffle.ticketPrice(), TICKET_PRICE);
    }

    function test_StartRound() public {
        _startRound();
        assertEq(raffle.currentRound(), 1);
        (uint256 prize, uint256 tickets, address winner, bool drawn, uint256 endTime) = raffle.getRoundInfo(1);
        assertEq(prize, PRIZE);
        assertEq(tickets, 0);
        assertEq(winner, address(0));
        assertFalse(drawn);
        assertGt(endTime, block.timestamp);
    }

    function test_BuyTickets() public {
        _startRound();

        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice);
        raffle.buyTickets(5);

        (, uint256 tickets,,,) = raffle.getRoundInfo(1);
        assertEq(tickets, 5);
        assertEq(raffle.getMyTickets(1, alice), 5);
        assertEq(clawd.balanceOf(DEAD), deadBefore + TICKET_PRICE * 5);
    }

    function test_Draw() public {
        _startRound();

        vm.prank(alice);
        raffle.buyTickets(3);
        vm.prank(bob);
        raffle.buyTickets(2);

        // Draw
        vm.prank(owner);
        raffle.draw();

        (,, address winner, bool drawn,) = raffle.getRoundInfo(1);
        assertTrue(drawn);
        assertTrue(winner == alice || winner == bob);
    }

    function test_WinnerGetsPrize() public {
        _startRound();

        vm.prank(alice);
        raffle.buyTickets(1);

        uint256 aliceBefore = clawd.balanceOf(alice);
        vm.prank(owner);
        raffle.draw();

        // Alice is sole ticket holder, must win
        assertEq(clawd.balanceOf(alice), aliceBefore + PRIZE);
    }

    function test_RevertBuyAfterDraw() public {
        _startRound();
        vm.prank(alice);
        raffle.buyTickets(1);

        vm.prank(owner);
        raffle.draw();

        vm.prank(bob);
        vm.expectRevert("Round ended");
        raffle.buyTickets(1);
    }

    function test_RevertBuyAfterExpiry() public {
        _startRound();
        vm.warp(block.timestamp + 8 days);

        vm.prank(alice);
        vm.expectRevert("Round expired");
        raffle.buyTickets(1);
    }

    function test_RevertDrawNoTickets() public {
        _startRound();
        vm.prank(owner);
        vm.expectRevert("No tickets sold");
        raffle.draw();
    }

    function test_RevertTooManyTickets() public {
        _startRound();
        vm.prank(alice);
        vm.expectRevert("1-100 tickets");
        raffle.buyTickets(101);
    }

    function test_MultipleRounds() public {
        _startRound();
        vm.prank(alice);
        raffle.buyTickets(1);
        vm.prank(owner);
        raffle.draw();

        // Start round 2
        vm.prank(owner);
        raffle.startRound(PRIZE, 3 days);
        assertEq(raffle.currentRound(), 2);
    }

    function test_TotalBurned() public {
        _startRound();
        vm.prank(alice);
        raffle.buyTickets(10);

        assertEq(raffle.totalBurned(), TICKET_PRICE * 10);
    }
}
