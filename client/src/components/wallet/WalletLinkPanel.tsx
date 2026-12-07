import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { useMutation, useQueryClient } from "@tanstack/react-query";
import { LoadingBlock } from "@/components/feedback/StatePanel";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Field, Select } from "@/components/ui/input";
import { api, isApiError } from "@/lib/api";
import { chainNetworks, networkNames, useChainAccounts, verifiedAccount } from "@/lib/chainLink";
import type { ChainNetwork } from "@/lib/types";
import { ensureChain, requestWalletAccount, signLinkMessage, WalletConnectError } from "@/lib/wallet";
import { discoverWallets, type DiscoveredWallet } from "@/lib/wallets";

export function WalletLinkPanel({ onLinked }: { onLinked?: () => void }) {
  const queryClient = useQueryClient();
  const accounts = useChainAccounts();
  const linked = verifiedAccount(accounts);
  const [network, setNetwork] = useState<ChainNetwork>(linked?.network ?? "ETHEREUM");
  const [wallets, setWallets] = useState<DiscoveredWallet[]>([]);
  const [looking, setLooking] = useState(true);
  const [linkingId, setLinkingId] = useState<string | null>(null);
  const [linkError, setLinkError] = useState<string | null>(null);
  const disconnect = useMutation({
    mutationFn: () => api.chainDisconnect(linked?.network ?? network),
    onSuccess: async (saved) => {
      queryClient.setQueryData(["chain-account", saved.account?.network ?? network], saved);
    },
  });

  useEffect(() => {
    if (linked?.network) {
      setNetwork(linked.network);
    }
  }, [linked?.network]);

  useEffect(() => {
    let cancelled = false;

    void discoverWallets().then((found) => {
      if (!cancelled) {
        setWallets(found);
        setLooking(false);
      }
    });

    return () => {
      cancelled = true;
    };
  }, []);

  async function refreshWallets() {
    setLooking(true);
    setLinkError(null);
    const found = await discoverWallets();
    setWallets(found);
    setLooking(false);
  }

  async function connectWallet(selected: DiscoveredWallet) {
    setLinkError(null);
    setLinkingId(selected.uuid);

    try {
      const { provider, address } = await requestWalletAccount(selected.provider);
      const challenge = await api.chainChallenge({ network, address });
      await ensureChain(provider, challenge.chainId);
      const signature = await signLinkMessage(provider, address, challenge.message);
      const saved = await api.chainVerify({ challengeId: challenge.challengeId, signature });
      queryClient.setQueryData(["chain-account", network], saved);
      onLinked?.();
    } catch (error) {
      if (error instanceof WalletConnectError || isApiError(error)) {
        setLinkError(error.message);
      } else {
        setLinkError("The wallet could not be linked.");
      }
    } finally {
      setLinkingId(null);
    }
  }

  const current = accounts.find((item) => item.data?.account?.network === network)?.data?.account ?? null;

  return (
    <Card>
      <CardHeader>
        <CardTitle className="font-serif text-2xl">External wallet</CardTitle>
        <CardDescription>
          Choose a browser wallet and sign the GoldX message. The signature proves control of an address. The gold price does not use it.
        </CardDescription>
      </CardHeader>
      <CardContent className="space-y-4">
        <Field label="Network" htmlFor="wallet-network" hint="The wallet must switch to this network before the signature.">
          <Select id="wallet-network" value={network} onChange={(event) => setNetwork(event.target.value as ChainNetwork)}>
            {chainNetworks.map((item) => (
              <option key={item} value={item}>
                {networkNames[item]}
              </option>
            ))}
          </Select>
        </Field>
        {looking ? <LoadingBlock label="Looking for wallets" /> : null}
        {!looking && wallets.length === 0 ? (
          <div className="rounded-lg border border-dashed border-border px-4 py-5 text-sm leading-6 text-muted-foreground">
            No browser wallet was found. Install a wallet that injects window.ethereum, then look again.
          </div>
        ) : null}
        <div className="space-y-3">
          {wallets.map((choice) => (
            <button
              key={choice.uuid}
              type="button"
              className="flex w-full items-center gap-3 rounded-lg border border-border bg-card px-3 py-3 text-left transition hover:bg-accent disabled:opacity-50"
              onClick={() => void connectWallet(choice)}
              disabled={linkingId !== null}
            >
              {choice.icon ? (
                <img src={choice.icon} alt="" className="h-10 w-10 rounded-md" />
              ) : (
                <span className="flex h-10 w-10 items-center justify-center rounded-md bg-gold font-serif text-sidebar">
                  {choice.name.slice(0, 1)}
                </span>
              )}
              <span className="min-w-0 flex-1">
                <span className="block font-medium">{choice.name}</span>
                <span className="block text-xs text-muted-foreground">
                  {linkingId === choice.uuid ? "Waiting for the wallet" : `Sign on ${networkNames[network]}`}
                </span>
              </span>
            </button>
          ))}
        </div>
        {linkError ? <p className="text-sm text-destructive">{linkError}</p> : null}
        {current && current.status !== "REVOKED" ? (
          <div className="space-y-2 text-sm">
            <p className="flex flex-wrap items-center gap-2">
              <Badge tone={current.status}>{current.status}</Badge>
              <span className="text-muted-foreground">{networkNames[current.network]}</span>
            </p>
            <p className="num break-all text-muted-foreground">{current.address}</p>
          </div>
        ) : null}
        <div className="flex flex-wrap gap-3">
          <Button type="button" variant="outline" onClick={() => void refreshWallets()} disabled={looking || linkingId !== null}>
            Look again
          </Button>
          {linked ? (
            <Button asChild>
              <Link to="/market">Open market</Link>
            </Button>
          ) : null}
          {linked ? (
            <Button type="button" variant="outline" onClick={() => disconnect.mutate()} disabled={disconnect.isPending}>
              {disconnect.isPending ? "Disconnecting" : "Disconnect wallet"}
            </Button>
          ) : null}
        </div>
        {disconnect.isError ? (
          <p className="text-sm text-destructive">
            {isApiError(disconnect.error) ? disconnect.error.message : "The wallet could not be disconnected."}
          </p>
        ) : null}
      </CardContent>
    </Card>
  );
}
