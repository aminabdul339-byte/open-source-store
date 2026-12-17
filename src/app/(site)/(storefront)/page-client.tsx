"use client";
import HeroLink from "next/link";
import { useTranslations } from "next-intl";
import {
  ArrowRight,
  Camera,
  ChevronRight,
  Megaphone,
  Search as SearchIcon,
} from "lucide-react";
import { useProductSearch } from "@/lib/hooks/use-product-search";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Spinner } from "@/components/ui/spinner";
import { default as BellIcon } from "@/assets/images/home/bell.svg";
import { LocalizedLink } from "@/components/localized-link";
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
} from "@/components/ui/dialog";
import { LOCALE_HTML_LANG } from "@/lib/locale";
import {
  getProcurementAnnouncement,
  getProcurementAnnouncements,
} from "@/lib/procurement/client";
import type { ProcurementAnnouncement } from "@/lib/procurement/types";
import { useLocaleStore } from "@/stores/locale-store";
import {
  useCallback,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";
import { HorizontalScroll } from "@/components/ui/horizontal-scroll";
import { purchaseProductHref } from "@/lib/procurement/purchase";
import { usePriceConvert } from "@/lib/store/common";
import { Skeleton } from "@/components/ui/skeleton";
import { WhyChooseBar } from "./components/why-choose-bar";
import { useCategoryProductFeed } from "./hooks/use-category-product-feed";
interface PromotionImage {
  image: string;
  alt: string;
  link?: string;
}
const heroPlatforms = [
  ["Taobao", "taobao"],
  ["1688", "1688"],
  ["Weidian", "weidian"],
  ["Dewu (POIZON)", "poizon"],
] as const;
const productGrid =
  "grid grid-cols-2 gap-x-3 gap-y-4 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-4 lg:gap-5";
const AnnouncementDETAIL_BASE_PATH = "/help-center/info";
const AnnouncementINDEX_ANNOUNCEMENT_SEEN_UNIQUE_ID_KEY =
  "announcement-bar2-index-seen-unique-id";
function announcementReadSeenIndexAnnouncementUniqueId(): string | null {
  if (typeof window === "undefined") return null;
  try {
    return localStorage.getItem(
      AnnouncementINDEX_ANNOUNCEMENT_SEEN_UNIQUE_ID_KEY,
    );
  } catch {
    return null;
  }
}
function announcementSaveSeenIndexAnnouncementUniqueId(uniqueId: string) {
  if (typeof window === "undefined" || !uniqueId) return;
  try {
    localStorage.setItem(
      AnnouncementINDEX_ANNOUNCEMENT_SEEN_UNIQUE_ID_KEY,
      uniqueId,
    );
  } catch {
    // ignore quota / private mode
  }
}
type AnnouncementIndexAnnouncement = ProcurementAnnouncement;
interface AnnouncementAnnouncementBar2Props {
  backgroundColor?: string;
  textColor?: string;
  iconSource?: "builtIn" | "custom";
  builtInIcon?: "legacy" | "notice";
  customIcon?: string;
  paddingLeft?: number;
  paddingRight?: number;
  /** 自动切换间隔（秒，编辑器）；存盘值 ≥1000 时仍按历史毫秒解析 */
  autoPlayInterval?: number;
  /** 每页条数 */
  perPage?: number;
}
function announcementStripHtmlToText(html: string): string {
  if (!html) return "";
  return html
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}
type AnnouncementAnnouncementSlide = {
  id: string;
  line: string;
  href?: string;
};
function AnnouncementIndexAnnouncementDialog({
  announcement,
  open,
  onOpenChange,
}: {
  announcement: AnnouncementIndexAnnouncement | null;
  open: boolean;
  onOpenChange: (open: boolean) => void;
}) {
  if (!announcement) return null;
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent
        onOpenAutoFocus={(e) => e.preventDefault()}
        className="flex max-h-[88dvh] w-[calc(100vw-2rem)] max-w-[640px] flex-col gap-0 overflow-hidden rounded-3xl border-0 bg-white p-0 shadow-[0_24px_64px_rgba(16,24,40,0.2)] [&>button]:end-4 [&>button]:top-4 [&>button]:z-20 [&>button]:rounded-full [&>button]:bg-white/15 [&>button]:p-2 [&>button]:text-white [&>button]:opacity-100 [&>button]:transition-colors [&>button]:hover:bg-white/25 [&>button>svg]:size-5"
      >
        <div
          className="relative flex h-20 shrink-0 items-center justify-center overflow-hidden sm:h-25"
          style={{
            backgroundColor: "var(--primary)",
            backgroundImage:
              "radial-gradient(circle at 18% -30%, rgba(255,255,255,0.38), transparent 52%), linear-gradient(118deg, color-mix(in srgb, var(--primary) 88%, white), var(--primary) 46%, color-mix(in srgb, var(--primary) 76%, #111827))",
          }}
        >
          <div className="pointer-events-none absolute -end-14 -top-20 size-44 rounded-full bg-white/10 blur-2xl" />
          <div className="pointer-events-none absolute inset-x-0 bottom-0 h-px bg-white/20" />
          <BellIcon
            className="relative size-15 text-white sm:size-20"
            aria-hidden="true"
          />
        </div>
        <div className="flex-1 overflow-y-auto px-6 py-7 sm:px-8 sm:py-8">
          <div className="mb-6">
            <DialogHeader className="mt-2 gap-0 p-0 text-start">
              <DialogTitle className="text-lg font-bold text-[#333] sm:text-xl">
                {announcement.title || ""}
              </DialogTitle>
            </DialogHeader>
            <div
              className="mt-5 h-1 w-10 rounded-full"
              style={{ backgroundColor: "var(--primary)" }}
            />
          </div>
          {announcement.content ? (
            <p className="text-sm whitespace-pre-wrap text-[#374151] md:text-base">
              {announcement.content}
            </p>
          ) : null}
        </div>
      </DialogContent>
    </Dialog>
  );
}
function AnnouncementBuiltInAnnouncementIcon({
  icon,
}: {
  icon: AnnouncementAnnouncementBar2Props["builtInIcon"];
}) {
  if (icon === "notice") {
    return (
      <svg
        aria-hidden="true"
        className="text-primary h-6 w-6 shrink-0"
        viewBox="0 0 24 24"
      >
        <use href="/assets/images/home/notice.svg#notice-icon" />
      </svg>
    );
  }
  return <Megaphone className="text-primary h-6 w-6 shrink-0" />;
}
function AnnouncementAnnouncementIcon({
  source,
  builtInIcon,
  customIcon,
}: {
  source: AnnouncementAnnouncementBar2Props["iconSource"];
  builtInIcon: AnnouncementAnnouncementBar2Props["builtInIcon"];
  customIcon: string;
}) {
  if (source === "custom" && customIcon) {
    return (
      <img
        alt=""
        className="h-6 w-6 shrink-0 object-contain"
        src={customIcon}
      />
    );
  }
  return <AnnouncementBuiltInAnnouncementIcon icon={builtInIcon} />;
}
const AnnouncementAnnouncementBar2Defaults: Partial<AnnouncementAnnouncementBar2Props> =
  {
    textColor: "#333333",
    backgroundColor: "#FFFFFF",
    autoPlayInterval: 5,
    perPage: 20,
    iconSource: "builtIn",
    builtInIcon: "legacy",
    customIcon: "",
    paddingLeft: 12,
    paddingRight: 12,
  };
const ANNOUNCEMENT_BAR_LIMIT = 10;
const ANNOUNCEMENT_BAR_CONFIG = {
  ...AnnouncementAnnouncementBar2Defaults,
  textColor: "#333333",
  backgroundColor: "#FFE3E3",
  autoPlayInterval: 5,
  perPage: ANNOUNCEMENT_BAR_LIMIT,
  iconSource: "builtIn" as const,
  builtInIcon: "notice" as const,
  customIcon: "",
  paddingLeft: 0,
  paddingRight: 0,
};
interface CarouselImageCarouselListItem {
  image: string;
  alt: string;
  link?: string;
}
function carouselGetSingleItemScrollAmount(viewport: HTMLDivElement) {
  const first = viewport.querySelector<HTMLElement>(
    "[data-image-carousel-item]",
  );
  const second = first?.nextElementSibling as HTMLElement | null;
  if (first && second) return Math.abs(second.offsetLeft - first.offsetLeft);
  return first?.offsetWidth || Math.max(viewport.clientWidth * 0.8, 240);
}
function CategoriesCategorySkeletons() {
  const translateUi = useTranslations();
  return (
    <div
      className="flex gap-2 overflow-hidden pb-0.5"
      aria-label={translateUi.raw("Loading categories")}
    >
      {[92, 78, 88, 96, 82, 90, 76].map((width, index) => (
        <Skeleton
          key={index}
          className="h-[34px] shrink-0 rounded-full lg:h-9"
          style={{ width }}
        />
      ))}
    </div>
  );
}
function CategoriesProductSkeletons({ count = 12 }: { count?: number }) {
  return (
    <div className={productGrid}>
      {Array.from({ length: count }).map((_, index) => (
        <div key={index} className="min-w-0">
          <Skeleton className="aspect-square w-full rounded-[14px]" />
          <Skeleton className="mt-2 h-2.5 w-full" />
          <Skeleton className="mt-1 h-2.5 w-3/4" />
          <Skeleton className="mt-2 h-3 w-1/2" />
        </div>
      ))}
    </div>
  );
}
export default function HomePageClient({
  services,
  promotions,
}: {
  services: ReactNode;
  promotions: PromotionImage[];
}) {
  // 首页搜索
  const heroT = useTranslations();
  const {
    fileInputRef: heroFileInputRef,
    searchKeyword: heroSearchKeyword,
    setSearchKeyword: heroSetSearchKeyword,
    handleSearch: heroHandleSearch,
    handleImageUpload: heroHandleImageUpload,
    handleFileChange: heroHandleFileChange,
    imageUploading: heroImageUploading,
  } = useProductSearch();
  // 公告
  const {
    backgroundColor: announcementBackgroundColor,
    textColor: announcementTextColor,
    autoPlayInterval: announcementAutoPlayInterval,
    perPage: announcementPerPage,
    iconSource: announcementIconSource,
    builtInIcon: announcementBuiltInIcon,
    customIcon: announcementCustomIcon,
    paddingLeft: announcementPaddingLeft,
    paddingRight: announcementPaddingRight,
  }: {
    backgroundColor: string;
    textColor: string;
    autoPlayInterval: number;
    perPage: number;
    iconSource: AnnouncementAnnouncementBar2Props["iconSource"];
    builtInIcon: AnnouncementAnnouncementBar2Props["builtInIcon"];
    customIcon: string;
    paddingLeft: number;
    paddingRight: number;
  } = ANNOUNCEMENT_BAR_CONFIG;
  const announcementTranslateUi = useTranslations();
  const language = useLocaleStore((state) => LOCALE_HTML_LANG[state.locale]);
  const [announcementItems, announcementSetItems] = useState<
    ProcurementAnnouncement[]
  >([]);
  const [announcementSlidePosition, announcementSetIndex] = useState(0);
  const [announcementIndexAnnouncement, announcementSetIndexAnnouncement] =
    useState<AnnouncementIndexAnnouncement | null>(null);
  const [
    announcementIndexAnnouncementOpen,
    announcementSetIndexAnnouncementOpen,
  ] = useState(false);
  useEffect(() => {
    let active = true;
    (async () => {
      try {
        const announcements = await getProcurementAnnouncements(
          1,
          announcementPerPage,
          language,
        );
        if (!active) return;
        announcementSetItems(announcements.slice(0, ANNOUNCEMENT_BAR_LIMIT));
        const pinned = announcements.find((item) => item.pinned);
        if (!pinned) return;
        const seenUniqueId = announcementReadSeenIndexAnnouncementUniqueId();
        if (seenUniqueId && seenUniqueId === pinned.id) return;
        const popup = pinned.content
          ? pinned
          : await getProcurementAnnouncement(pinned.id, language);
        if (!active) return;
        announcementSetIndexAnnouncement(popup);
        announcementSetIndexAnnouncementOpen(true);
      } catch (error) {
        if (active) announcementSetItems([]);
        console.error("Failed to load announcements:", error);
      }
    })();
    return () => {
      active = false;
    };
  }, [announcementPerPage, language]);
  const announcementHandleIndexAnnouncementOpenChange = useCallback(
    (open: boolean) => {
      announcementSetIndexAnnouncementOpen(open);
      if (!open && announcementIndexAnnouncement) {
        announcementSaveSeenIndexAnnouncementUniqueId(
          announcementIndexAnnouncement.id,
        );
      }
    },
    [announcementIndexAnnouncement],
  );
  const announcementSlides: AnnouncementAnnouncementSlide[] = useMemo(() => {
    return announcementItems.slice(0, ANNOUNCEMENT_BAR_LIMIT).map((item) => ({
      id: String(item.id),
      line: announcementStripHtmlToText(String(item.title ?? "")),
      href: `${AnnouncementDETAIL_BASE_PATH}?type=notice&id=${item.id}`,
    }));
  }, [announcementItems]);
  const announcementIndex =
    announcementSlides.length === 0
      ? 0
      : announcementSlidePosition % announcementSlides.length;
  const announcementIntervalMs =
    announcementAutoPlayInterval >= 1000
      ? announcementAutoPlayInterval
      : announcementAutoPlayInterval * 1000;
  useEffect(() => {
    if (announcementSlides.length <= 1) return;
    const t = window.setInterval(() => {
      announcementSetIndex((i) => (i + 1) % announcementSlides.length);
    }, announcementIntervalMs);
    return () => clearInterval(t);
  }, [announcementSlides.length, announcementIntervalMs]);
  const announcementCurrentSlide = announcementSlides[announcementIndex];
  const announcementCurrentHref = announcementCurrentSlide?.href;
  // 推广轮播
  const carouselItems = promotions;
  // 分类商品
  const categoriesTranslateUi = useTranslations();
  const categoriesSeeMoreText = categoriesTranslateUi.raw("View More");
  const categoriesFeed = useCategoryProductFeed(20);
  const categoriesPriceConvert = usePriceConvert();
  const categoriesCategoryContent = categoriesFeed.categoriesLoading ? (
    <CategoriesCategorySkeletons />
  ) : (
    <HorizontalScroll
      scrollAmount={200}
      contentClassName="min-w-max gap-2 px-1 pb-0.5"
      arrowClassName="size-6 border border-[#302B49] bg-[#171522] hover:bg-[#242137] [&_svg]:size-3.5 [&_svg]:text-[#E8E4F5]"
    >
      {categoriesFeed.categories.map((category) => {
        const active = categoriesFeed.currentCategory === category.id;
        return (
          <button
            type="button"
            key={category.id}
            onClick={() => categoriesFeed.setCurrentCategory(category.id)}
            aria-pressed={active}
            className={`inline-flex h-[34px] shrink-0 items-center rounded-full border-[1.5px] px-3.5 text-[13px] transition-colors focus-visible:outline-2 lg:h-9 lg:px-4 ${
              active
                ? "border-[#8B5CF6] bg-[#8B5CF6] font-bold text-white"
                : "border-[#343047] bg-[#171522] font-medium text-[#D8D4E8] hover:bg-[#242137]"
            }`}
          >
            {category.name}
          </button>
        );
      })}
    </HorizontalScroll>
  );
  const heroContent = (
    <section className="home-search-hero relative overflow-hidden text-white">
      <div className="site-container relative grid grid-cols-1 items-center gap-10 pt-[26px] pb-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,0.85fr)] lg:py-14">
        <div className="flex w-full min-w-0 flex-col gap-2.5 lg:gap-[18px]">
          <span className="border-primary/35 inline-flex items-center gap-1.5 self-start rounded-full border bg-[#171522]/90 py-1 ps-1.25 pe-2.5 text-[11px] font-semibold lg:gap-2 lg:py-1.5 lg:ps-2 lg:pe-3.5 lg:text-[13px]">
            <span className="bg-primary rounded-full px-1.5 py-px text-[10px] font-bold text-white lg:px-2 lg:py-0.5 lg:text-[11px]">
              {heroT("Agent")}
            </span>
            <span className="lg:hidden">
              {heroT("Taobao · 1688 · Weidian · Dewu (POIZON)")}
            </span>
            <span className="hidden lg:inline">
              {heroT("Buy from Taobao, 1688, Weidian & Dewu (POIZON)")}
            </span>
          </span>
          <h1 className="text-[30px] leading-[1.08] font-extrabold tracking-[-0.025em] lg:text-[60px] lg:leading-[1.06]">
            {heroT("Shop the World")}
            <br />
            <span className="text-primary">{heroT("Start Here")}</span>
          </h1>
          <p className="text-sm text-[#B8B5C9] lg:text-[17px] lg:leading-[1.55]">
            {heroT("Buy from China & worldwide delivery")}
          </p>
          <form
            className="focus-within:ring-primary/35 mt-2 flex h-[52px] w-full items-center gap-1.5 rounded-full border border-[#37334F] bg-[#171522] ps-4 pe-1.25 shadow-[0_14px_34px_rgba(0,0,0,0.35),0_0_0_1px_rgba(139,92,246,0.12)] focus-within:ring-2 lg:mt-1.5 lg:h-[60px] lg:max-w-[640px] lg:gap-2 lg:ps-6 lg:pe-1.5"
            onSubmit={(event) => {
              event.preventDefault();
              heroHandleSearch(heroSearchKeyword);
            }}
          >
            <input
              ref={heroFileInputRef}
              type="file"
              accept="image/*"
              className="hidden"
              onChange={heroHandleFileChange}
            />
            <SearchIcon
              className="hidden size-5 shrink-0 text-[#8D89A3] lg:block"
              aria-hidden="true"
            />
            <Input
              className="h-full min-w-0 flex-1 rounded-none border-0 bg-transparent p-0 text-sm text-white shadow-none placeholder:text-[#8D89A3] focus-visible:border-transparent focus-visible:ring-0 focus-visible:ring-offset-0 lg:text-[15px]"
              aria-label={heroT("Enter product name/link")}
              placeholder={heroT("Enter product name/link")}
              value={heroSearchKeyword}
              onChange={(event) => heroSetSearchKeyword(event.target.value)}
            />
            <Button
              type="button"
              variant="ghost"
              size="icon"
              className="size-[42px] shrink-0 rounded-full bg-[#242137] text-[#D8D4E8] hover:bg-[#302B49] lg:size-11 [&_svg]:size-[18px] lg:[&_svg]:size-5"
              aria-label={heroT("Upload image to search")}
              onClick={heroHandleImageUpload}
              disabled={heroImageUploading}
            >
              {heroImageUploading ? <Spinner /> : <Camera aria-hidden="true" />}
            </Button>
            <Button
              type="submit"
              aria-label={heroT("Search")}
              className="size-[42px] shrink-0 rounded-full p-0 text-[15px] font-bold lg:h-12 lg:w-auto lg:px-8"
            >
              <SearchIcon
                className="size-[18px] lg:hidden"
                aria-hidden="true"
              />
              <span className="hidden lg:inline">{heroT("Search")}</span>
            </Button>
          </form>
          <div className="mt-1 flex flex-wrap items-center gap-3 text-xs text-[#D8D4E8] lg:gap-[18px] lg:text-[13px]">
            <ul className="flex flex-wrap items-center gap-3 lg:gap-[18px]">
              {heroPlatforms.map(([platform, icon]) => (
                <li
                  key={platform}
                  className="inline-flex items-center gap-[7px] font-semibold"
                >
                  <img
                    width={24}
                    height={24}
                    alt={heroT(platform)}
                    src={`/assets/images/home/${icon}.png`}
                    className="size-6 lg:size-[22px]"
                  />
                  <span aria-hidden="true" className="hidden lg:inline">
                    {heroT(platform)}
                  </span>
                </li>
              ))}
            </ul>
            <span
              aria-hidden="true"
              className="bg-primary/18 h-3.5 w-px lg:h-4"
            />
            <HeroLink
              href="/freight-estimation"
              className="text-primary inline-flex items-center gap-1.5 rounded font-bold underline-offset-4 hover:underline focus-visible:outline-2"
            >
              {heroT("Freight Estimator")}
              <ArrowRight className="size-3.5 shrink-0" aria-hidden="true" />
            </HeroLink>
          </div>
        </div>
        {/* Same box as the previous banner.png: right column, max 380px tall, centred. */}
        <div className="hidden justify-center lg:flex">
          <img
            width={650}
            height={521}
            alt={heroT("Start Here")}
            src="/assets/images/home/hero-illustration.webp"
            className="h-auto max-h-[380px] w-auto max-w-full object-contain"
            fetchPriority="high"
          />
        </div>
      </div>
    </section>
  );
  const announcementContent =
    announcementSlides.length === 0
      ? null
      : (() => {
          return (
            <div>
              <AnnouncementIndexAnnouncementDialog
                announcement={announcementIndexAnnouncement}
                open={announcementIndexAnnouncementOpen}
                onOpenChange={announcementHandleIndexAnnouncementOpenChange}
              />
              <div
                className="relative w-full overflow-hidden rounded-md py-2 text-sm"
                style={{
                  backgroundColor: announcementBackgroundColor,
                  paddingInlineStart: announcementPaddingLeft,
                  paddingInlineEnd: announcementPaddingRight,
                }}
              >
                <div
                  className="relative z-10 flex items-center justify-between gap-2 md:gap-0"
                  style={{ color: announcementTextColor }}
                >
                  <div className="flex min-w-0 flex-1 items-center gap-2">
                    <AnnouncementAnnouncementIcon
                      source={announcementIconSource}
                      builtInIcon={announcementBuiltInIcon}
                      customIcon={announcementCustomIcon}
                    />
                    <div className="h-5 min-w-0 flex-1 overflow-hidden">
                      <div
                        className="flex flex-col transition-transform duration-500 ease-out motion-reduce:transition-none"
                        style={{
                          transform: `translateY(calc(-${announcementIndex} * 1.25rem))`,
                        }}
                      >
                        {announcementSlides.map((slide) => (
                          <div
                            key={slide.id}
                            className="flex h-5 max-h-5 min-h-5 shrink-0 items-center"
                          >
                            {slide.href ? (
                              <LocalizedLink
                                href={slide.href}
                                className="block w-full min-w-0 truncate transition-opacity hover:opacity-90"
                                aria-label={slide.line}
                              >
                                {slide.line}
                              </LocalizedLink>
                            ) : (
                              <span className="block w-full min-w-0 truncate">
                                {slide.line}
                              </span>
                            )}
                          </div>
                        ))}
                      </div>
                    </div>
                  </div>
                  {announcementCurrentHref ? (
                    <LocalizedLink
                      href={announcementCurrentHref}
                      className="shrink-0 rounded p-0.5 transition-opacity hover:opacity-80"
                      aria-label={announcementTranslateUi.raw(
                        "View announcement",
                      )}
                    >
                      <ChevronRight className="h-4 w-4" />
                    </LocalizedLink>
                  ) : (
                    <span className="shrink-0 opacity-50" aria-hidden>
                      <ChevronRight className="h-4 w-4" />
                    </span>
                  )}
                </div>
              </div>
            </div>
          );
        })();
  const carouselContent = (() => {
    return (
      <HorizontalScroll
        autoScroll
        autoScrollInterval={3500}
        pauseAutoScrollOnHover
        scrollAmount={carouselGetSingleItemScrollAmount}
        contentClassName="items-stretch gap-2.5 lg:gap-4"
        arrowClassName="size-8 bg-white shadow-[0_4px_12px_rgba(0,0,0,0.15)] hover:bg-[#F5F5F7] lg:size-9 [&_svg]:text-[#1D1D1F]"
      >
        {carouselItems.map((item, index) => {
          const image = (
            <img
              src={item.image}
              alt={item.alt}
              className="h-full w-full object-cover"
            />
          );
          return (
            <div
              className="aspect-[330/137] w-[250px] shrink-0 overflow-hidden rounded-[16px] bg-white lg:w-[calc((100%-48px)/4)]"
              data-image-carousel-item
              key={`${item.image}-${index}`}
            >
              {item.link ? (
                <HeroLink
                  className="block size-full focus-visible:outline-2 focus-visible:-outline-offset-2"
                  href={item.link}
                >
                  {image}
                </HeroLink>
              ) : (
                image
              )}
            </div>
          );
        })}
      </HorizontalScroll>
    );
  })();
  const categoriesContent = (() => {
    return (
      <section className="min-w-0 rounded-[18px] border border-[#29263D] bg-[#11111B] px-3 pt-4 pb-5 text-white lg:px-6 lg:pt-[22px] lg:pb-7">
        {categoriesCategoryContent}

        <div className="mt-4 lg:mt-5">
          {categoriesFeed.categoriesLoading || categoriesFeed.loading ? (
            <CategoriesProductSkeletons count={10} />
          ) : (
            <div className={productGrid}>
              {categoriesFeed.items.map((product) => {
                const { imageUrl, title, id, price } = product;
                const card = (
                  <article className="flex min-w-0 flex-col gap-2 rounded-[14px] border border-[#29263D] bg-[#171522] p-2.5 transition-all duration-200 hover:-translate-y-0.5 hover:border-[#7250B5] hover:shadow-[0_12px_30px_rgba(0,0,0,0.28)] lg:gap-2.5 lg:p-3">
                    <div className="aspect-square overflow-hidden rounded-[10px] bg-[#242137]">
                      {imageUrl ? (
                        <img
                          src={imageUrl}
                          alt={title}
                          className="size-full object-cover transition-transform duration-250 motion-safe:group-hover:scale-[1.04]"
                          referrerPolicy="no-referrer"
                        />
                      ) : (
                        <div className="flex h-full items-center justify-center text-[10px] text-[#8D89A3]">
                          {categoriesTranslateUi.raw("No image available")}
                        </div>
                      )}
                    </div>
                    <h3 className="line-clamp-2 text-[12.5px] leading-[1.45] text-[#E7E3F1] lg:text-[13px]">
                      {title}
                    </h3>
                    {price !== undefined && (
                      <div className="text-primary -mt-0.5 text-base font-bold lg:text-[17px]">
                        <bdi dir="ltr">
                          {categoriesPriceConvert(price, {
                            useSymbol: true,
                            needFormat: true,
                          })}
                        </bdi>
                      </div>
                    )}
                  </article>
                );
                return (
                  <HeroLink
                    key={id}
                    href={purchaseProductHref("1688", String(id), title)}
                    className="group block min-w-0 rounded-[14px] focus-visible:outline-2 focus-visible:outline-offset-2"
                  >
                    {card}
                  </HeroLink>
                );
              })}
            </div>
          )}
        </div>

        {categoriesFeed.hasMore && (
          <div className="mt-5 flex justify-center lg:mt-7">
            <button
              type="button"
              onClick={categoriesFeed.loadMore}
              disabled={categoriesFeed.loadingMore}
              className="relative rounded-full border-[1.5px] border-[#8B5CF6] px-9 py-[11px] text-sm font-semibold text-[#EDE9FE] transition-colors hover:bg-[#211B35] focus-visible:outline-2 focus-visible:outline-offset-2 disabled:opacity-50"
            >
              {categoriesFeed.loadingMore ? (
                <>
                  <span className="invisible">{categoriesSeeMoreText}</span>
                  <Spinner
                    aria-label={categoriesTranslateUi.raw("Load more products")}
                    className="absolute start-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 rtl:translate-x-1/2"
                  />
                </>
              ) : (
                categoriesSeeMoreText
              )}
            </button>
          </div>
        )}
      </section>
    );
  })();
  return (
    <>
      {heroContent}
      {announcementContent ? (
        <section className="bg-[#11111B] m-[0px] rounded-[0px] p-[0px]">
          <div className="site-container">{announcementContent}</div>
        </section>
      ) : null}
      <div className="site-container flex flex-col gap-3.5 pt-[30px] pb-8 text-white lg:gap-5 lg:pt-12 lg:pb-12">
        <WhyChooseBar />
        {carouselContent}
        {(categoriesFeed.categoriesLoading ||
          categoriesFeed.categories.length > 0) &&
          categoriesContent}
        {services}
      </div>
    </>
  );
}
