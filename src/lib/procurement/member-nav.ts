"use client";

import { create } from "zustand";
import { getProcurementNav } from "./client";
import { useProcurementSessionStore } from "./session-store";

interface MemberNavState {
  /** Owner of the counts; ignore them when it is not the signed-in user. */
  userId?: string;
  warehouseParcels: number;
  unpaidShipments: number;
  refresh: () => void;
}

let requestId = 0;

/** Menu counts shared by the header menus and the member sidebar. */
export const useMemberNav = create<MemberNavState>((set) => ({
  warehouseParcels: 0,
  unpaidShipments: 0,
  refresh: () => {
    const id = ++requestId;
    const userId = useProcurementSessionStore.getState().user?.id;
    if (!userId) return;
    void getProcurementNav().then(
      ({ warehouseParcels, unpaidShipments }) => {
        if (id === requestId)
          set({ userId, warehouseParcels, unpaidShipments });
      },
      (error: unknown) => {
        if (id === requestId)
          console.error("Failed to fetch member navigation counts:", error);
      },
    );
  },
}));
