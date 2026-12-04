import { afterEach, expect, it, vi } from "vitest";
import { productDetailInput, productSearchInput } from "../src/domain/purchase";
import { queryProducts } from "./purchase-products";
import { clientEndpoints } from "./client-api/catalog";

afterEach(() => vi.unstubAllGlobals());
it("keeps old search requests compatible without injecting new filters", () => {
  expect(productSearchInput.parse({ channel: "1688", keyword: " shirt " })).toEqual({ channel: "1688", keyword: "shirt", page: 1, page_size: 20, language: "en" });
  for (const sort of ["PRICE_ASC", "PRICE_DESC", "SALE_QTY_ASC", "SALE_QTY_DESC"])
    expect(productSearchInput.parse({ channel: "taobao", keyword: "shirt", sort }).sort).toBe(sort);
  for (const sort_field of ["price", "sales", "credit", "bid", "sale", "monthSold", "rePurchaseRate", "PRICE_DESC"])
    expect(productSearchInput.parse({ channel: "1688", keyword: "shirt", sort_field, sort_order: "desc" }).sort_field).toBe(sort_field);
});
it("forwards every supported filter without converting yuan or dropping false and zero", async () => {
  const input = productSearchInput.parse({ channel: "1688", keyword: "shirt", page: 2, page_size: 10, language: "zh-CN",
    user_id: "search-user", sort_field: "sales", sort_order: "desc", price_start: 0, price_end: 12.34,
    ship_within_hours: 0, experience_score_level: 4, product_attrs: "isOnePsale,new30", filter: "totalEpScoreLv4",
    category_ids: "123,456", category_id: 123, category_id_list: "123,456", product_collection_id: "pool-1",
    sale_filters: [{ sale_type: "sales7", sale_start: "10", sale_end: "100" }, { sale_type: "totalSales" }], keyword_translate: false });
  const fetcher = vi.fn(async () => Response.json({ items: [{ id: "product", title: "Shirt", cost: 1234, seller_secret: "hidden" }], page: 2, page_size: 10, total: 1 }));
  vi.stubGlobal("fetch", fetcher);
  const result = await queryProducts("test-only-token", "search", input);
  expect(fetcher).toHaveBeenCalledOnce();
  const [url, init] = fetcher.mock.calls[0] as unknown as [string, RequestInit];
  expect(url).toBe("https://api.hiobuy.com/v1/products/search");
  expect(JSON.parse(String(init.body))).toEqual({ ...input, response_format: "standard" });
  expect(JSON.stringify(result)).not.toMatch(/seller_secret|hidden|"cost"/);
  expect(result).toMatchObject({ page: 2, pageSize: 10, total: 1 });
});
it("rejects invalid enums, reversed price ranges, wrong types and raw response requests", () => {
  for (const invalid of [{ sort: "random" }, { sort_order: "down" }, { price_start: -1 }, { price_end: "12.34" },
    { price_start: 20, price_end: 10 }, { ship_within_hours: 12 }, { experience_score_level: 5 },
    { keyword_translate: "false" }, { sale_filters: [{ sale_type: "sales90" }] },
    { sale_filters: [{ sale_type: "sales7", sale_start: 10 }] }, { response_format: "upstream" }]) {
    expect(productSearchInput.safeParse({ channel: "1688", keyword: "shirt", ...invalid }).success).toBe(false);
  }
});
it("publishes the same filter validation schema in the client API catalog", () => {
  const endpoint = clientEndpoints.find(e => e.path === "/api/products/search" && e.method === "POST")!;
  expect(endpoint.public).toBe(true);
  expect(endpoint.body).toBe(productSearchInput);
  const parsed = productSearchInput.parse({ channel: "weidian", keyword: "shirt", user_id: "user-1", sort: "PRICE_ASC" });
  expect(parsed.user_id).toBe("user-1");
});

it("supports Poizon keyword search with page paging and rejects unsupported filters", async () => {
  const search = { channel: "poizon", keyword: "Sneakers", page: 34, page_size: 30 };
  const input = productSearchInput.parse(search);
  for (const filters of [
    { sort: "PRICE_ASC" }, { sort_field: "price" }, { sort_order: "asc" },
    { price_start: 0 }, { price_end: 10 }, { user_id: "user" },
    { ship_within_hours: 0 }, { experience_score_level: 1 }, { product_attrs: "isOnePsale" },
    { filter: "new7" }, { category_ids: "1" }, { category_id: 1 }, { category_id_list: "1" },
    { product_collection_id: "pool" }, { sale_filters: [] }, { keyword_translate: false },
  ]) {
    expect(productSearchInput.safeParse({ ...search, ...filters }).success).toBe(false);
  }
  expect(productSearchInput.safeParse({ ...search, page: 35 }).success).toBe(false);
  const fetcher = vi.fn(async (_url: string, _init: RequestInit) => Response.json({
    items: Array.from({ length: 30 }, (_, id) => ({ id: `spu-${id}`, title: "Shoes" })),
    page: 34, page_size: 30, total: 1234,
  }));
  vi.stubGlobal("fetch", fetcher);
  expect(await queryProducts("test-only-token", "search", input)).toMatchObject({
    items: Array.from({ length: 10 }, (_, id) => ({ id: `spu-${id}`, channel: "poizon" })),
    page: 34, pageSize: 30, total: 1000,
  });
  expect(JSON.parse(String(fetcher.mock.calls[0][1].body))).toEqual({ ...input, response_format: "standard" });
});

it("follows the Poizon cursor past 1,000 items and returns the next cursor", async () => {
  expect(productSearchInput.safeParse({ channel: "1688", keyword: "shirt", start_id: "1" }).success).toBe(false);
  const input = productSearchInput.parse({ channel: "poizon", keyword: "Sneakers", page: 60, page_size: 30, start_id: "126871129" });
  const fetcher = vi.fn(async (_url: string, _init: RequestInit) => Response.json({
    items: Array.from({ length: 30 }, (_, id) => ({ id: `spu-${id}`, title: "Shoes" })),
    page: 60, page_size: 30, total: 334313, has_next: true, next_cursor: "126871362",
  }));
  vi.stubGlobal("fetch", fetcher);
  const result = await queryProducts("test-only-token", "search", input);
  expect(result).toMatchObject({ page: 60, pageSize: 30, total: 334313, nextCursor: "126871362" });
  expect("items" in result && result.items).toHaveLength(30);
  expect(JSON.parse(String(fetcher.mock.calls[0][1].body))).toMatchObject({ start_id: "126871129" });
  fetcher.mockImplementationOnce(async () => Response.json({ items: [{ id: "last", title: "Shoes" }], page: 1, page_size: 30, total: 1, next_cursor: null }));
  expect(await queryProducts("test-only-token", "search", input)).toMatchObject({ nextCursor: null });
});

it("round-trips Poizon product and SKU IDs from short-link parse into detail", async () => {
  const product = { channel: "poizon", id: "dw-spu-1", title: "Shoes", variants: [{ sku_id: "dw-sku-2" }] };
  const fetcher = vi.fn(async (_url: string, _init: RequestInit) => Response.json({ product }));
  vi.stubGlobal("fetch", fetcher);
  const url = "https://dw4.co/short";
  const parsed = await queryProducts("test-only-token", "parse", { url, language: "en" });
  expect(parsed).toMatchObject({ product: { channel: "poizon", id: "dw-spu-1", variants: [{ skuId: "dw-sku-2" }] } });
  expect(JSON.parse(String(fetcher.mock.calls[0][1].body))).toEqual({ url, language: "en", response_format: "standard" });
  if (!("product" in parsed) || !parsed.product) throw new Error("Expected a parsed product");
  const detail = productDetailInput.parse({ channel: parsed.product.channel, id: parsed.product.id });
  expect(await queryProducts("test-only-token", "detail", detail)).toEqual(parsed);
  expect(JSON.parse(String(fetcher.mock.calls[1][1].body))).toEqual({ channel: "poizon", id: "dw-spu-1", language: "en", response_format: "standard" });
});
