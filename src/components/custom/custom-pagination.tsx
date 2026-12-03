import type { FC } from "react";
import { useTranslations } from "next-intl";
import { ChevronLeft, ChevronRight } from "lucide-react";
import { Button } from "@/components/ui/button";
import {
  Pagination,
  PaginationContent,
  PaginationEllipsis,
  PaginationItem,
} from "@/components/ui/pagination";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { cn } from "@/lib/utils";

interface CustomPaginationProps {
  total: number;
  currentPage: number;
  totalPages: number;
  pageSize: number;
  pageSizeOptions?: readonly number[];
  onPageChange: (page: number, size: number) => void;
}
const DEFAULT_PAGE_SIZE_OPTIONS = [5, 10, 20, 50, 100];

/** First, last and the pages around the current one; at most seven slots. */
function pageSlots(current: number, total: number) {
  if (total <= 7) return Array.from({ length: total }, (_, i) => i + 1);
  if (current <= 4) return [1, 2, 3, 4, 5, "end", total] as const;
  if (current >= total - 3)
    return [
      1,
      "start",
      ...Array.from({ length: 5 }, (_, i) => total - 4 + i),
    ] as const;
  return [1, "start", current - 1, current, current + 1, "end", total] as const;
}

/** Record count, page-size select and page buttons shared by member lists. */
export const CustomPagination: FC<CustomPaginationProps> = ({
  total,
  currentPage,
  totalPages,
  pageSize,
  pageSizeOptions = DEFAULT_PAGE_SIZE_OPTIONS,
  onPageChange,
}) => {
  const t = useTranslations();
  // Nothing to page through: hide the bar entirely for empty lists.
  if (total <= 0) return null;
  const stepClass =
    "size-9 rounded-lg border-gray-200 bg-white text-gray-600 shadow-none disabled:opacity-40 rtl:[&_svg]:rotate-180";

  return (
    <div className="mt-4 flex flex-wrap items-center justify-center gap-x-6 gap-y-3 sm:justify-between">
      <p className="text-sm whitespace-nowrap text-gray-500 tabular-nums">
        {t("Total {total} records, Page {currentPage} / {totalPages}", {
          total,
          currentPage,
          totalPages,
        })}
      </p>
      <div className="flex flex-wrap items-center justify-center gap-x-5 gap-y-3">
        {pageSizeOptions.length > 0 && (
          <div className="flex items-center gap-2 text-sm whitespace-nowrap text-gray-500">
            <span>{t("Per page")}</span>
            <Select
              value={String(pageSize)}
              onValueChange={(value) => onPageChange(1, Number(value))}
            >
              <SelectTrigger
                size="sm"
                aria-label={t("Per page")}
                className="w-19 rounded-lg border-gray-200 bg-white text-gray-900 tabular-nums"
              >
                <SelectValue />
              </SelectTrigger>
              <SelectContent position="popper" align="end" className="min-w-19">
                {pageSizeOptions.map((size) => (
                  <SelectItem
                    key={size}
                    value={String(size)}
                    className="cursor-pointer tabular-nums"
                  >
                    {size}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            <span>{t("items")}</span>
          </div>
        )}
        {totalPages > 1 && (
          <Pagination className="mx-0 w-auto">
            <PaginationContent>
              <PaginationItem>
                <Button
                  type="button"
                  variant="outline"
                  size="icon-sm"
                  className={stepClass}
                  aria-label={t("Previous")}
                  disabled={currentPage <= 1}
                  onClick={() => onPageChange(currentPage - 1, pageSize)}
                >
                  <ChevronLeft />
                </Button>
              </PaginationItem>
              {pageSlots(currentPage, totalPages).map((slot) => (
                <PaginationItem
                  key={slot}
                  // Phones keep only the arrows; the count line shows the page.
                  className="hidden sm:block"
                >
                  {typeof slot === "string" ? (
                    <PaginationEllipsis className="text-gray-400" />
                  ) : (
                    <Button
                      type="button"
                      variant="ghost"
                      size="sm"
                      aria-current={slot === currentPage ? "page" : undefined}
                      onClick={() => {
                        if (slot !== currentPage) onPageChange(slot, pageSize);
                      }}
                      className={cn(
                        "min-w-9 rounded-lg px-2 tabular-nums",
                        slot === currentPage
                          ? "bg-primary hover:bg-primary/90 text-white hover:text-white"
                          : "text-gray-600",
                      )}
                    >
                      {slot}
                    </Button>
                  )}
                </PaginationItem>
              ))}
              <PaginationItem>
                <Button
                  type="button"
                  variant="outline"
                  size="icon-sm"
                  className={stepClass}
                  aria-label={t("Next")}
                  disabled={currentPage >= totalPages}
                  onClick={() => onPageChange(currentPage + 1, pageSize)}
                >
                  <ChevronRight />
                </Button>
              </PaginationItem>
            </PaginationContent>
          </Pagination>
        )}
      </div>
    </div>
  );
};
