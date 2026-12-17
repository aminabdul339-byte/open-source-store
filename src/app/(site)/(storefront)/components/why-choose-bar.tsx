"use client";

import { ChevronDown } from "lucide-react";
import { useTranslations } from "next-intl";
import { useEffect, useId, useState } from "react";

const whyAssetPath = "/assets/images/home/why";

const inlinePoints = [
  {
    icon: `${whyAssetPath}/platforms.svg`,
    label: "Direct Purchase from China",
  },
  {
    icon: "/assets/images/home/services/forwarding.png",
    label: "Global Shipping",
  },
] as const;

const highlights = [
  { icon: "storage", label: "90-Day Free Storage" },
  { icon: "qc", label: "Free QC Photos" },
  { icon: "combine", label: "Combined Shipping" },
] as const;

const reasons = [
  {
    icon: "platforms",
    stat: "4 platforms",
    title: "One place to buy",
    description:
      "Search four marketplaces by keyword or link, or use a photo for Taobao, 1688 and Weidian",
    mobileDescription: "Find products across four marketplaces by link or keyword",
  },
  {
    icon: "qc",
    stat: "Free",
    title: "QC photos on arrival",
    mobileTitle: "QC photos",
    description:
      "Every item is inspected at our warehouse, and you get photos before it ships",
    mobileDescription: "Inspected on arrival, photos before it ships",
  },
  {
    icon: "storage",
    stat: "90 days",
    title: "Free storage",
    description:
      "Keep items for up to 120 days while you shop The first 90 days are free",
    mobileDescription: "Up to 120 days; the first 90 are free",
  },
  {
    icon: "combine",
    stat: "1 parcel",
    title: "Combine and save",
    description:
      "Merge orders from different sellers into one parcel and compare routes before you pay",
    mobileDescription: "Merge sellers into one parcel, compare routes",
  },
] as const;

function RotatingHighlights({ activeIndex }: { activeIndex: number }) {
  const t = useTranslations();

  return (
    <div
      aria-hidden="true"
      aria-live="off"
      className="grid min-w-0 grid-cols-[minmax(0,1fr)] overflow-hidden"
    >
      {highlights.map(({ icon, label }, index) => (
        <div
          key={icon}
          className={`col-start-1 row-start-1 flex min-w-0 items-center gap-1.25 motion-safe:transition-[opacity,translate] motion-safe:duration-200 lg:gap-2.5 ${
            index === activeIndex
              ? "opacity-100"
              : "opacity-0 motion-safe:translate-y-1"
          }`}
        >
          <img
            src={`${whyAssetPath}/${icon}.svg`}
            alt=""
            className="size-5 shrink-0 lg:size-8"
          />
          <span className="truncate">{t(label)}</span>
        </div>
      ))}
    </div>
  );
}

export function WhyChooseBar() {
  const t = useTranslations();
  const [expanded, setExpanded] = useState(false);
  const [activeHighlightIndex, setActiveHighlightIndex] = useState(0);
  const [hovered, setHovered] = useState(false);
  const [focusWithin, setFocusWithin] = useState(false);
  const paused = hovered || focusWithin;
  const detailsId = useId();

  useEffect(() => {
    const motion = window.matchMedia("(prefers-reduced-motion: reduce)");
    let rotation: number | undefined;

    const startRotation = () => {
      if (!paused && !motion.matches) {
        rotation = window.setInterval(() => {
          setActiveHighlightIndex((index) => (index + 1) % highlights.length);
        }, 3000);
      }
    };

    const handleMotionChange = () => {
      window.clearInterval(rotation);
      if (motion.matches) {
        setActiveHighlightIndex(0);
      } else {
        startRotation();
      }
    };

    startRotation();
    motion.addEventListener("change", handleMotionChange);
    return () => {
      window.clearInterval(rotation);
      motion.removeEventListener("change", handleMotionChange);
    };
  }, [paused]);

  return (
    <section className="rounded-[18px] border border-[#39304F] bg-[linear-gradient(110deg,#1C1730_0%,#11111B_68%,#171326_100%)] text-white shadow-[0_16px_40px_rgba(0,0,0,0.22)]">
      <div
        className="relative flex min-h-16 items-center gap-2.5 ps-4 pe-2.5 lg:min-h-[76px] lg:gap-3 lg:ps-6 lg:pe-4 xl:gap-[18px]"
        onPointerEnter={(event) => {
          if (event.pointerType !== "touch") setHovered(true);
        }}
        onPointerLeave={(event) => {
          if (event.pointerType !== "touch") setHovered(false);
        }}
        onFocus={() => setFocusWithin(true)}
        onBlur={(event) => {
          if (!event.currentTarget.contains(event.relatedTarget)) {
            setFocusWithin(false);
          }
        }}
      >
        <div aria-hidden="true" className="flex size-10 shrink-0 items-center justify-center gap-1 rounded-xl border border-[#57427F] bg-[#8B5CF6]/10 lg:size-12">
          <span className="h-5 w-1.5 -rotate-[32deg] rounded-full bg-[#B69AFB]" />
          <span className="h-5 w-1.5 -rotate-[32deg] rounded-full bg-[#8B5CF6]" />
        </div>
        <div className="min-w-0 flex-1 lg:flex-none">
          <h2 className="text-base leading-tight font-extrabold lg:max-w-44 lg:text-lg xl:max-w-none xl:text-[23px] xl:tracking-[-0.01em]">
            Why AVENLO?
          </h2>
          <div className="mt-0.5 text-[11.5px] font-semibold text-[#C4B5FD] lg:hidden">
            <RotatingHighlights activeIndex={activeHighlightIndex} />
          </div>
        </div>
        <ul role="list" className="sr-only">
          {highlights.map(({ label }) => (
            <li key={label}>{t(label)}</li>
          ))}
        </ul>
        <ul className="hidden min-w-0 items-center gap-3 text-xs leading-tight font-semibold text-[#D1D1D6] lg:flex xl:ms-1.5 xl:gap-[22px] xl:text-sm">
          {inlinePoints.map(({ icon, label }) => (
            <li key={icon} className="flex items-center gap-2">
              <img src={icon} alt="" className="size-[30px] shrink-0" />
              {t(label)}
            </li>
          ))}
        </ul>
        <div className="ms-auto hidden min-w-0 items-center gap-2.5 rounded-full bg-white/10 py-1.5 ps-1.5 pe-3.5 text-[13px] leading-tight font-bold text-[#C4B5FD] lg:flex">
          <RotatingHighlights activeIndex={activeHighlightIndex} />
          <span
            aria-hidden="true"
            className="ms-0.5 flex shrink-0 items-center gap-[3px]"
          >
            {highlights.map(({ icon }, index) => (
              <span
                key={icon}
                className={`h-1 rounded-full motion-safe:transition-[width,background-color] motion-safe:duration-200 ${
                  index === activeHighlightIndex
                    ? "w-2.5 bg-current"
                    : "w-1 bg-white/30"
                }`}
              />
            ))}
          </span>
        </div>
        <button
          type="button"
          aria-controls={detailsId}
          aria-expanded={expanded}
          aria-label="Show AVENLO details"
          onClick={() => setExpanded((open) => !open)}
          className="flex size-10 shrink-0 items-center justify-center rounded-full bg-white/10 transition-colors hover:bg-white/20 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white lg:size-9"
        >
          <ChevronDown
            aria-hidden="true"
            className={`size-4 motion-safe:transition-transform ${expanded ? "rotate-180" : ""}`}
            strokeWidth={2.6}
          />
        </button>
      </div>

      <div
        id={detailsId}
        inert={!expanded}
        className={`grid motion-safe:transition-[grid-template-rows] motion-safe:duration-300 ${expanded ? "grid-rows-[1fr]" : "grid-rows-[0fr]"}`}
      >
        <div className="min-h-0 overflow-hidden">
          <ul className="mx-3 grid grid-cols-2 gap-2.5 border-t border-white/10 py-3 lg:mx-[18px] lg:grid-cols-4 lg:gap-3.5 lg:py-[18px]">
            {reasons.map((reason) => (
              <li
                key={reason.icon}
                className="relative flex flex-col gap-1 rounded-[14px] bg-white/[0.07] p-3 pt-3.5 lg:gap-1.5 lg:rounded-2xl lg:px-5 lg:pt-5 lg:pb-[22px]"
              >
                <img
                  src={`${whyAssetPath}/${reason.icon}.svg`}
                  alt=""
                  className="absolute end-2 top-2.5 size-9 lg:end-3.5 lg:top-3.5 lg:size-[52px]"
                />
                <span className="min-h-7 pe-8 text-xl leading-[1.1] font-extrabold tracking-[-0.02em] text-[#C4B5FD] lg:pe-12 lg:text-[26px]">
                  {t(reason.stat)}
                </span>
                <h3 className="mt-0.5 pe-8 text-[13px] font-bold text-white lg:mt-1 lg:pe-12 lg:text-[15px]">
                  {"mobileTitle" in reason ? (
                    <>
                      <span className="lg:hidden">{t(reason.mobileTitle)}</span>
                      <span className="hidden lg:inline">
                        {t(reason.title)}
                      </span>
                    </>
                  ) : (
                    t(reason.title)
                  )}
                </h3>
                <p className="text-[11.5px] leading-normal text-[#D1D1D6] lg:text-[13px] lg:leading-[1.6]">
                  <span className="lg:hidden">
                    {t(reason.mobileDescription)}
                  </span>
                  <span className="hidden lg:inline">
                    {t(reason.description)}
                  </span>
                </p>
              </li>
            ))}
          </ul>
        </div>
      </div>
    </section>
  );
}
