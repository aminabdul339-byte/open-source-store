import { z } from "zod";

export const imageSearchChannel = z.enum(["1688", "taobao", "weidian"]);
export const purchaseChannel = z.enum([...imageSearchChannel.options, "poizon"]);

export const POIZON_MAX_LINES = 1;
export const POIZON_MAX_QUANTITY = 5;
export const POIZON_SEARCH_LIMIT = 1000;
export const POIZON_ORDER_LIMIT_MESSAGE = "Dewu (POIZON) orders allow one SKU and up to 5 units";
export const purchaseMaxQuantity = (channel: string | number | undefined) => channel === "poizon" ? POIZON_MAX_QUANTITY : 999;

export const standardPurchasePlatforms = {
  "1688": "1688",
  taobao: "Taobao",
  weidian: "Weidian",
  poizon: "Poizon",
} as const satisfies Record<z.infer<typeof purchaseChannel>, string>;
