import { useQueries } from "@tanstack/react-query";
import { api } from "@/lib/api";
import type { ChainAccountView, ChainNetwork } from "@/lib/types";

export const chainNetworks: ChainNetwork[] = ["ETHEREUM", "POLYGON", "SEPOLIA", "AMOY"];

export const networkNames: Record<ChainNetwork, string> = {
  ETHEREUM: "Ethereum",
  POLYGON: "Polygon",
  SEPOLIA: "Sepolia",
  AMOY: "Polygon Amoy",
};

export function useChainAccounts() {
  return useQueries({
    queries: chainNetworks.map((network) => ({
      queryKey: ["chain-account", network],
      queryFn: () => api.chainAccount(network),
    })),
  });
}

export function verifiedAccount(accounts: { data?: ChainAccountView }[]) {
  for (const account of accounts) {
    if (account.data?.account?.status === "VERIFIED") {
      return account.data.account;
    }
  }

  return null;
}
