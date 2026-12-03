"use client";

import { ChevronLeft } from "lucide-react";
import { useTranslations } from "next-intl";
import Image from "next/image";
import { useRouter } from "next/navigation";
import type { ReactNode } from "react";

const bannerBenefits = [
  ["Global Shipping", "forwarding.png"],
  ["90-Day Free Storage", "storage.png"],
  ["Free QC Photos", "qc.png"],
  ["Combined Shipping", "packing.png"],
] as const;

/** Shared illustration and form frame selected by this template. */
export default function AuthRouteLayout({ children }: { children: ReactNode }) {
  const router = useRouter();
  const t = useTranslations();
  return (
    <main className="min-w-0 flex-1">
      <div className="flex min-h-screen">
        <aside className="hidden flex-col bg-[linear-gradient(160deg,#fff3df,#ffd9a6)] px-8 pt-[clamp(1.5rem,5.333svh,3rem)] pb-[clamp(1.25rem,4.444svh,2.5rem)] text-[#1d1d1f] lg:sticky lg:top-0 lg:flex lg:h-svh lg:min-h-[560px] lg:w-1/2 lg:min-w-0 lg:shrink-0 lg:self-start xl:px-[clamp(2rem,3.333vw,3rem)]">
          <button
            type="button"
            aria-label={t("Back")}
            onClick={() => router.back()}
            className="grid size-11 shrink-0 place-items-center self-start rounded-full bg-white/70 transition-colors hover:bg-white"
          >
            <ChevronLeft aria-hidden="true" className="size-5" />
          </button>
          <div className="mt-[clamp(1rem,3.555svh,2rem)] shrink-0 text-start">
            <h2 className="text-[clamp(1.75rem,min(3.9vw,6.222svh),3.5rem)] leading-[1.18] font-extrabold text-balance">
              {t.rich("Shop China, Delivered Worldwide", {
                line: () => <br />,
                accent: (word) => <span className="text-[#CF0C02]">{word}</span>,
              })}
            </h2>
          </div>
          <div className="mt-[clamp(0.5rem,1.777svh,1rem)] mb-[clamp(0.75rem,2.666svh,1.5rem)] flex min-h-0 flex-1 justify-center">
            <Image
              src="/assets/images/login/auth-mascot.webp"
              alt=""
              width={1402}
              height={1122}
              unoptimized
              className="size-full max-w-[clamp(20rem,36.4vw,40.625rem)] object-contain"
            />
          </div>
          <ul className="grid shrink-0 grid-cols-4 items-start gap-1 text-center text-[clamp(0.8125rem,1.888svh,1.0625rem)] leading-tight font-bold xl:gap-2">
            {bannerBenefits.map(([label, icon]) => (
              <li key={label} className="min-w-0 hyphens-auto wrap-break-word">
                <Image
                  src={`/assets/images/home/services/${icon}`}
                  alt=""
                  width={64}
                  height={64}
                  unoptimized
                  className="mx-auto mb-1.5 size-[clamp(3rem,7.111svh,4rem)] object-contain"
                />
                {t(label)}
              </li>
            ))}
          </ul>
        </aside>
        <div className="relative z-10 flex w-full items-center justify-center bg-white p-2 md:p-12 lg:w-1/2 lg:min-w-0 lg:shrink-0">
          <div className="w-full max-w-md">{children}</div>
        </div>
      </div>
    </main>
  );
}
