import { RouteLoading } from "@/components/route-loading";
import HomePageClient from "./page-client";
import { LocalizedLink } from "@/components/localized-link";
import { MobileNavigation } from "@/components/layout/mobile-navigation";
import { getTranslations } from "next-intl/server";
import { Suspense } from "react";

const serviceAssetPath = "/assets/images/home/services";
const services = [
  {
    icon: "purchasing",
    title: "Professional Purchasing",
    description:
      "Shop 1688, Taobao, Weidian and Dewu (POIZON) in one place DIY orders supported",
    mobileDescription: "1688, Taobao, Weidian and Dewu (POIZON) DIY orders supported",
  },
  {
    icon: "forwarding",
    title: "Forwarding Service",
    description: "Send items to our warehouse; we combine them and ship safely",
    mobileDescription: "Send items to our warehouse; we combine and ship them",
  },
  {
    icon: "qc",
    title: "Free QC & Inspection",
    description: "We check quality on arrival and send you inspection photos",
    mobileDescription: "Quality checked on arrival, with photos",
  },
  {
    icon: "storage",
    title: "Storage Service",
    description: "Up to 120 days of storage, the first 90 days free",
    mobileDescription: "Up to 120 days; the first 90 days free",
  },
  {
    icon: "packing",
    title: "Packing & Reinforcement",
    description:
      "Packaging sized to your items, with extra protection when needed",
    mobileDescription: "Sized to your items, extra protection when needed",
  },
  {
    icon: "aftersales",
    title: "Full After-Sales",
    description: "Track storage, inspection and shipping progress in real time",
    mobileDescription: "Track storage, QC and shipping in real time",
  },
] as const;

export default async function Page() {
  const t = await getTranslations();
  return (
    <Suspense fallback={<RouteLoading />}>
      <>
        <main className="min-w-0 flex-1 bg-[#09090F]">
          <HomePageClient
            services={
              <section className="grid min-w-0 gap-3 rounded-[16px] border border-[#29263D] bg-[#11111B] p-3.5 text-white lg:grid-cols-[380px_minmax(0,1fr)] lg:gap-5 lg:rounded-[20px] lg:p-6">
                <div className="relative isolate flex flex-col gap-2 overflow-hidden rounded-[14px] border border-[#46346A] bg-[radial-gradient(circle_at_top_right,#32204F_0%,#171522_62%,#11111B_100%)] px-4 py-[18px] lg:gap-3.5 lg:rounded-[18px] lg:px-[30px] lg:py-8">
                  <span className="text-[#B69AFB] text-[11px] font-extrabold tracking-[0.12em] uppercase lg:text-xs">
                    {t("Our Service")}
                  </span>
                  <h2 className="max-w-[270px] text-[21px] leading-[1.2] font-extrabold tracking-[-0.02em] lg:max-w-none lg:text-[30px] lg:leading-[1.15]">
                    {t("From purchase to your door, handled in one place")}
                  </h2>
                  <p className="max-w-[280px] text-[12.5px] leading-[1.55] text-[#B8B5C9] lg:max-w-none lg:text-[14.5px] lg:leading-[1.6]">
                    <span className="lg:hidden">
                      {t("We buy, check, store, pack and ship for you")}
                    </span>
                    <span className="hidden lg:inline">
                      {t(
                        "We buy, check, store, pack and ship for you, so ordering from China feels like shopping at home",
                      )}
                    </span>
                  </p>
                  <div className="mt-1.5 flex flex-wrap items-start gap-2 lg:mt-auto lg:gap-2.5 lg:pt-[18px]">
                    <LocalizedLink
                      href="/blog/guide"
                      className="bg-primary hover:bg-primary/90 rounded-full px-3.5 py-[9px] text-[12.5px] font-bold text-white focus-visible:outline-2 focus-visible:outline-offset-2 lg:px-5 lg:py-[11px] lg:text-sm"
                    >
                      {t("Beginner's Guide")}
                    </LocalizedLink>
                    <LocalizedLink
                      href="/blog/service-fees"
                      className="rounded-full bg-[#242137] px-3.5 py-[9px] text-[12.5px] font-bold text-[#EDE9FE] ring-1 ring-[#39334F] hover:bg-[#302B49] focus-visible:outline-2 focus-visible:outline-offset-2 lg:px-5 lg:py-[11px] lg:text-sm"
                    >
                      {t("Service & Fees")}
                    </LocalizedLink>
                  </div>
                  <img
                    src={serviceAssetPath + "/storage.png"}
                    alt=""
                    className="pointer-events-none absolute -end-[18px] top-1 -z-10 size-[84px] opacity-18 lg:-end-[26px] lg:top-1.5 lg:size-[120px]"
                  />
                </div>
                <ul className="grid grid-cols-2 gap-2.5 lg:grid-cols-3 lg:gap-3.5">
                  {services.map(
                    (
                      { icon, title, description, mobileDescription },
                      index,
                    ) => (
                      <li
                        key={icon}
                        className="relative flex flex-col gap-1 rounded-[14px] border border-[#29263D] bg-[#171522] px-3 pt-3 pb-3.5 hover:border-[#7250B5] hover:shadow-[0_12px_28px_rgba(0,0,0,0.24)] motion-safe:transition-[transform,box-shadow,border-color] motion-safe:hover:-translate-y-[3px] lg:gap-2 lg:rounded-[18px] lg:px-5 lg:pt-5 lg:pb-[22px]"
                      >
                        <span
                          aria-hidden="true"
                          className="absolute end-3 top-2.5 text-[11px] font-bold text-[#77718F] lg:end-[18px] lg:top-4 lg:text-[13px]"
                        >
                          {String(index + 1).padStart(2, "0")}
                        </span>
                        <img
                          src={`${serviceAssetPath}/${icon}.png`}
                          alt=""
                          className="-ms-1 -mt-1 mb-0.5 size-14 lg:-ms-1.5 lg:-mt-1.5 lg:size-[72px]"
                        />
                        <h3 className="text-[13.5px] leading-[1.3] font-bold lg:text-base">
                          {t(title)}
                        </h3>
                        <p className="text-[11.5px] leading-normal text-[#B8B5C9] lg:text-[13.5px] lg:leading-[1.6]">
                          <span className="lg:hidden">
                            {t(mobileDescription)}
                          </span>
                          <span className="hidden lg:inline">
                            {t(description)}
                          </span>
                        </p>
                      </li>
                    ),
                  )}
                </ul>
              </section>
            }
            promotions={[
              {
                image:
                  "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782187054611-i78ig9.png",
                alt: t.raw("New user guide"),
                link: "/help-center/article/beginners-guide-how-to-buy-products-from-china-with-our-website",
              },
              {
                image:
                  "https://api.hiobuy.net/uploads/be8da146-b57e-41f2-83d0-60b5b664010e/1782805496564-2yzfvb.png",
                alt: t.raw("Jion"),
              },
              {
                image:
                  "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782187116504-0j9732.png",
                alt: t.raw("global"),
              },
              {
                image: "/assets/images/home/freight-estimation.png",
                alt: t.raw("Freight Estimation"),
                link: "/freight-estimation",
              },
            ]}
          />
        </main>
        <MobileNavigation />
      </>
    </Suspense>
  );
}
