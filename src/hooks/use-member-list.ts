"use client";

import {
  useCallback,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
} from "react";
import { useIsMobile } from "@/hooks/use-mobile";
import { useProcurementResource } from "@/hooks/use-procurement-resource";
import { useProcurementSessionStore } from "@/lib/procurement/session-store";

type PageQuery = { page: number; pageSize: number };
type Page<T> = { items: T[]; total: number; page: number; pageSize: number };
type Snapshot = {
  url: string;
  query: PageQuery;
  pages: number;
  scrollY: number;
  session: number;
};

// Memory only: a full reload starts over, and nothing is written to storage.
const snapshots = new Map<string, Snapshot>();
let nextSnapshotId = 0;
const historyKey = "memberList";

const currentUrl = () => window.location.pathname + window.location.search;

function historySnapshotId() {
  const id: unknown = window.history.state?.[historyKey];
  return typeof id === "string" ? id : undefined;
}

/** Mark this history entry, so only going back or forward to it restores the list. */
function markHistoryEntry() {
  const existing = historySnapshotId();
  if (existing) return existing;
  const id = `${Date.now()}-${nextSnapshotId++}`;
  // The native method: the router's wrapper would treat this as a navigation.
  History.prototype.replaceState.call(
    window.history,
    { ...window.history.state, [historyKey]: id },
    "",
  );
  return id;
}

function takeSnapshot() {
  if (typeof window === "undefined") return;
  const id = historySnapshotId();
  const snapshot = id ? snapshots.get(id) : undefined;
  const session = useProcurementSessionStore.getState().clientStateVersion;
  return snapshot?.session === session && snapshot.url === currentUrl()
    ? snapshot
    : undefined;
}

function uniqueById<T extends { id: string }>(items: T[]) {
  return [...new Map(items.map((item) => [item.id, item])).values()];
}

/** Desktop pages, mobile scroll-to-load, and position restore after going back. */
export function useMemberList<
  Q extends PageQuery,
  T extends { id: string },
  P extends Page<T>,
>(load: (query: Q) => Promise<P & Page<T>>, initialQuery: () => Q) {
  const isMobile = useIsMobile();
  const session = useProcurementSessionStore(
    (state) => state.clientStateVersion,
  );
  const [restored] = useState(takeSnapshot);
  const [request, setRequest] = useState(() => ({
    query: (restored?.query as Q | undefined) ?? initialQuery(),
    pages: restored?.pages ?? 1,
  }));
  const { query } = request;

  const loadInitial = useCallback(
    async (key: { query: Q; pages: number }) => {
      const results = await Promise.all(
        Array.from({ length: key.pages }, (_, index) =>
          load({ ...key.query, page: key.query.page + index }),
        ),
      );
      return {
        ...results[0],
        items: uniqueById(results.flatMap((result) => result.items)),
      };
    },
    [load],
  );
  const resource = useProcurementResource(loadInitial, request);
  const first = resource.data;

  // Extra pages belong to the exact first-page result they continue.
  const [extra, setExtra] = useState<{
    base: typeof first;
    items: T[];
    pages: number;
    loading: boolean;
    error?: Error;
  }>();
  const current = first && extra?.base === first ? extra : undefined;
  const pages = request.pages + (current?.pages ?? 0);
  const total = first?.total ?? 0;
  const hasMore =
    isMobile && !!first && (query.page - 1 + pages) * query.pageSize < total;
  const loadingMore = !!current?.loading;
  const moreError = current?.error;

  const loadMore = useCallback(async () => {
    if (!first || !hasMore || loadingMore) return;
    const base = first;
    const previous = {
      base,
      items: current?.items ?? [],
      pages: current?.pages ?? 0,
    };
    const apply = (next: NonNullable<typeof extra>) =>
      setExtra((value) => (value?.base === base ? next : value));
    setExtra({ ...previous, loading: true });
    try {
      const next = await load({ ...query, page: query.page + pages });
      apply({
        base,
        items: [...previous.items, ...next.items],
        pages: previous.pages + 1,
        loading: false,
      });
    } catch (error) {
      apply({
        ...previous,
        loading: false,
        error: error instanceof Error ? error : new Error(String(error)),
      });
    }
  }, [first, hasMore, loadingMore, current, load, query, pages]);

  const sentinelRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const sentinel = sentinelRef.current;
    if (!sentinel || !hasMore || loadingMore || moreError) return;
    const observer = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        observer.disconnect();
        void loadMore();
      },
      { rootMargin: "200px" },
    );
    observer.observe(sentinel);
    return () => observer.disconnect();
  }, [hasMore, loadingMore, moreError, loadMore]);

  const setQuery = useCallback(
    (next: Q) => {
      setRequest({ query: next, pages: 1 });
      // A new filter on mobile starts from the first card.
      if (isMobile) window.scrollTo({ top: 0, behavior: "instant" });
    },
    [isMobile],
  );

  const snapshotId = useRef<string>(undefined);
  const latest = useRef({ query, pages, session, loaded: false });
  useLayoutEffect(() => {
    latest.current = { query, pages, session, loaded: !!first };
  });
  useLayoutEffect(() => {
    const url = currentUrl();
    let scrollY = window.scrollY;
    const onScroll = () => {
      // Ignore the router's own scroll reset once it has left this page.
      if (currentUrl() === url) scrollY = window.scrollY;
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => {
      window.removeEventListener("scroll", onScroll);
      const { loaded, ...state } = latest.current;
      if (loaded && snapshotId.current)
        snapshots.set(snapshotId.current, { ...state, url, scrollY });
    };
  }, []);

  const pendingScroll = useRef(restored?.scrollY);
  const ready = !!first;
  useEffect(() => {
    // Data has arrived, so the router has already committed this page's entry.
    if (ready) snapshotId.current ??= markHistoryEntry();
  }, [ready]);
  useEffect(() => {
    if (!ready || pendingScroll.current === undefined) return;
    const top = pendingScroll.current;
    // Wait one frame so the restored cards are laid out.
    const frame = requestAnimationFrame(() => {
      pendingScroll.current = undefined;
      window.scrollTo({ top, behavior: "instant" });
    });
    return () => cancelAnimationFrame(frame);
  }, [ready]);

  // Desktop shows one page even after back-navigation restored several.
  const items = first
    ? isMobile
      ? uniqueById([...first.items, ...(current?.items ?? [])])
      : first.items.slice(0, query.pageSize)
    : [];

  return {
    ...resource,
    items,
    total,
    query,
    setQuery,
    hasMore,
    loadingMore,
    moreError,
    loadMore,
    sentinelRef,
  };
}
