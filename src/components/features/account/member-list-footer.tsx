"use client";

import type { RefObject } from "react";
import { useTranslations } from "next-intl";
import { LogisticsLoadState } from "@/components/features/logistics/procurement-logistics";
import { Spinner } from "@/components/ui/spinner";

/** Mobile end of a scroll-to-load list: loading, retry, or end text. */
export function MemberListFooter({
  hasMore,
  loadingMore,
  moreError,
  loadMore,
  sentinelRef,
}: {
  hasMore: boolean;
  loadingMore: boolean;
  moreError?: Error;
  loadMore: () => Promise<void>;
  sentinelRef: RefObject<HTMLDivElement | null>;
}) {
  const t = useTranslations();
  return (
    <div className="md:hidden">
      {hasMore && <div ref={sentinelRef} className="h-px" />}
      {moreError && (
        <div className="px-4 text-center">
          <LogisticsLoadState
            loading={false}
            error={moreError}
            reload={() => void loadMore()}
          />
        </div>
      )}
      {loadingMore && (
        <div className="flex justify-center py-4">
          <Spinner />
        </div>
      )}
      {!hasMore && (
        <div className="py-4 text-center text-sm text-gray-500">
          {t("No more data")}
        </div>
      )}
    </div>
  );
}
