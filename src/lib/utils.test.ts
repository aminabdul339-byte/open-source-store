import { describe, expect, it } from "vitest";

import { cn, getExternalGoodsProductPathPlatform, isExternalGoods, parseGoodsExternalUrl, parserExternalGoodsLink } from "@/lib/utils";
import { procurementChannel } from "@/lib/procurement/catalog";
import { resolveProductRequest } from "@/lib/product-request";

describe("cn", () => {
  it("merges conflicting utilities and conditional classes", () => {
    expect(cn("px-2 text-sm", { "font-bold": true }, false, "px-4")).toBe(
      "text-sm font-bold px-4",
    );
  });
});

describe("Dewu product links", () => {
  it.each(["poizon.com", "m.poizonresell.com", "dewu.com", "dw4.co"])("recognizes %s and forwards unknown IDs as URLs", (host) => {
    const url = `https://${host}/short?sku=ignored`;
    const text = `Check these shoes ${url}`;
    expect(isExternalGoods(text)).toBe(true);
    expect(parserExternalGoodsLink(text)).toBe(url);
    expect(parseGoodsExternalUrl(url)).toEqual({ num_iid: "", api_type: "poizon" });
    const path = `/product/${getExternalGoodsProductPathPlatform(url)}/${encodeURIComponent(url)}`;
    expect(resolveProductRequest(path)).toEqual({ platform: "poizon", keyword: url });
    expect(procurementChannel(resolveProductRequest(path).platform)).toBe("poizon");
  });
  it("recognizes a dwSpuId and normalizes bare short links", () => {
    expect(parseGoodsExternalUrl("https://dewu.com/product?dwSpuId=spu-123"))
      .toEqual({ num_iid: "spu-123", api_type: "poizon" });
    expect(isExternalGoods("dw4.co/short")).toBe(true);
    expect(parserExternalGoodsLink("dw4.co/short")).toBe("https://dw4.co/short");
  });
  it.each(["notdewu.com", "dewu.com.evil.com", "poizon.com@evil.com", "notdw4.co"])("rejects the look-alike host %s", (host) => {
    const url = `https://${host}/product?dwSpuId=123`;
    expect(parseGoodsExternalUrl(url)).toBeNull();
    expect(isExternalGoods(url)).toBe(false);
  });
});
