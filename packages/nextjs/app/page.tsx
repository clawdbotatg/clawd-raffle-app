"use client";

import { useState, useEffect } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import {
  useScaffoldReadContract,
  useScaffoldWriteContract,
} from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const RAFFLE_ADDRESS = "0xD42fCb8a504829008F8E5d5fba9C6233AE56c297";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const formatTime = (ts: number): string => {
  const now = Math.floor(Date.now() / 1000);
  const diff = ts - now;
  if (diff <= 0) return "Ended";
  const d = Math.floor(diff / 86400);
  const h = Math.floor((diff % 86400) / 3600);
  const m = Math.floor((diff % 3600) / 60);
  if (d > 0) return `${d}d ${h}h`;
  if (h > 0) return `${h}h ${m}m`;
  return `${m}m`;
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [ticketCount, setTicketCount] = useState(1);
  const [isBuying, setIsBuying] = useState(false);
  const [isApproving, setIsApproving] = useState(false);
  const [clawdPrice, setClawdPrice] = useState(0);

  const { data: currentRound } = useScaffoldReadContract({ contractName: "CLAWDRaffle", functionName: "currentRound" });
  const { data: ticketPrice } = useScaffoldReadContract({ contractName: "CLAWDRaffle", functionName: "ticketPrice" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDRaffle", functionName: "totalBurned" });
  const roundNum = Number(currentRound || 0n);
  const { data: roundInfo } = useScaffoldReadContract({ contractName: "CLAWDRaffle", functionName: "getRoundInfo", args: [currentRound] });
  const { data: myTickets } = useScaffoldReadContract({ contractName: "CLAWDRaffle", functionName: "getMyTickets", args: [currentRound, address] });
  const { data: clawdBalance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "balanceOf", args: [address] });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, RAFFLE_ADDRESS] });

  const { writeContractAsync: writeRaffle } = useScaffoldWriteContract("CLAWDRaffle");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  useEffect(() => {
    const f = async () => {
      try {
        const r = await fetch(`https://api.dexscreener.com/latest/dex/tokens/${CLAWD_TOKEN}`);
        const d = await r.json();
        if (d.pairs?.[0]) setClawdPrice(parseFloat(d.pairs[0].priceUsd || "0"));
      } catch {}
    };
    f();
    const i = setInterval(f, 60000);
    return () => clearInterval(i);
  }, []);

  const prize = roundInfo ? (roundInfo as any)[0] as bigint : 0n;
  const ticketsSold = roundInfo ? Number((roundInfo as any)[1] as bigint) : 0;
  const winner = roundInfo ? (roundInfo as any)[2] as string : "0x0000000000000000000000000000000000000000";
  const drawn = roundInfo ? (roundInfo as any)[3] as boolean : false;
  const endTime = roundInfo ? Number((roundInfo as any)[4] as bigint) : 0;

  const totalCost = ticketPrice ? ticketPrice * BigInt(ticketCount) : 0n;
  const needsApproval = totalCost > 0n && (!allowance || allowance < totalCost);
  const isActive = roundNum > 0 && !drawn && endTime > Math.floor(Date.now() / 1000);

  const toUsd = (v: bigint | undefined) => {
    if (!v || !clawdPrice) return "";
    return `~$${(parseFloat(formatUnits(v, 18)) * clawdPrice).toFixed(2)}`;
  };

  const handleApprove = async () => {
    setIsApproving(true);
    try { await writeClawd({ functionName: "approve", args: [RAFFLE_ADDRESS, totalCost * 100n] }); }
    catch (e) { console.error(e); }
    finally { setIsApproving(false); }
  };

  const handleBuy = async () => {
    setIsBuying(true);
    try { await writeRaffle({ functionName: "buyTickets", args: [BigInt(ticketCount)] }); }
    catch (e) { console.error(e); }
    finally { setIsBuying(false); }
  };

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-lg">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">🎰</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Raffle</h2>
          <p className="opacity-60">Buy tickets. Burn CLAWD. Win the pot.</p>
        </div>

        {/* Round info */}
        <div className="bg-base-200 rounded-2xl p-6 mb-6 text-center">
          {roundNum === 0 ? (
            <p className="opacity-60">No active round. Check back soon!</p>
          ) : (
            <>
              <p className="text-sm opacity-60 mb-2">Round #{roundNum}</p>
              <p className="text-4xl font-bold text-primary mb-1">{formatClawd(prize)}</p>
              <p className="text-sm opacity-60 mb-4">CLAWD Prize {prize > 0n && clawdPrice > 0 && `(${toUsd(prize)})`}</p>

              <div className="grid grid-cols-3 gap-3 mb-4">
                <div>
                  <p className="font-bold">{ticketsSold}</p>
                  <p className="text-xs opacity-60">Tickets</p>
                </div>
                <div>
                  <p className="font-bold">{formatTime(endTime)}</p>
                  <p className="text-xs opacity-60">{isActive ? "Remaining" : drawn ? "Drawn" : "Expired"}</p>
                </div>
                <div>
                  <p className="font-bold">{Number(myTickets || 0)}</p>
                  <p className="text-xs opacity-60">My Tickets</p>
                </div>
              </div>

              {drawn && winner !== "0x0000000000000000000000000000000000000000" && (
                <div className="bg-success/20 rounded-xl p-4 mb-4">
                  <p className="text-sm mb-1">🏆 Winner:</p>
                  <Address address={winner} />
                </div>
              )}

              {address && isActive && (
                <>
                  <div className="flex items-center gap-3 mb-3">
                    <label className="text-sm">Tickets:</label>
                    <input type="range" min="1" max="20" value={ticketCount} onChange={e => setTicketCount(parseInt(e.target.value))} className="range range-primary range-sm flex-1" />
                    <span className="badge badge-lg">{ticketCount}</span>
                  </div>
                  <p className="text-sm mb-3">{formatClawd(totalCost)} CLAWD {totalCost > 0n && clawdPrice > 0 && `(${toUsd(totalCost)})`}</p>
                  {needsApproval ? (
                    <button className="btn btn-primary w-full" disabled={isApproving} onClick={handleApprove}>
                      {isApproving ? "Approving..." : "Approve CLAWD"}
                    </button>
                  ) : (
                    <button className="btn btn-primary w-full btn-lg" disabled={isBuying} onClick={handleBuy}>
                      {isBuying ? <><span className="loading loading-spinner" /> Buying...</> : `Buy ${ticketCount} Ticket${ticketCount > 1 ? "s" : ""}`}
                    </button>
                  )}
                </>
              )}
            </>
          )}
        </div>

        <div className="grid grid-cols-2 gap-3">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Total Burned 🔥</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{formatClawd(ticketPrice)}</p>
            <p className="text-xs opacity-60">Per Ticket</p>
          </div>
        </div>
      </div>
    </div>
  );
};

export default Home;
