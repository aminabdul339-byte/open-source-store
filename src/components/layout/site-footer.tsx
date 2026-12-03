import Link from "next/link";
import { FaGithub } from "react-icons/fa6";
import { getTranslations } from "next-intl/server";

export async function SiteFooter() {
  const t = await getTranslations();
  const columns = [
    {
      title: t.raw("Customer Service"),
      links: [
        { label: t.raw("Help Center"), url: "/help-center" },
        { label: t.raw("Contact Us"), url: "/blog/contact" },
      ],
    },
    {
      title: t.raw("Shopping Agent Guide"),
      links: [
        { label: t.raw("Beginner's Guide"), url: "/blog/guide" },
        { label: t.raw("Service & Fees"), url: "/blog/service-fees" },
        {
          label: t.raw("Returns and Refunds"),
          url: "/blog/returns-and-refunds",
        },
      ],
    },
    {
      title: t.raw("Payment"),
      links: [
        { label: t.raw("Top up"), url: "/blog/topup" },
        {
          label: t.raw("International Credit Card"),
          url: "/blog/international-credit-card",
        },
      ],
    },
    {
      title: t.raw("Delivery"),
      links: [
        { label: t.raw("Charges"), url: "/blog/charges" },
        { label: t.raw("Packaging"), url: "/blog/packaging" },
        {
          label: t.raw("Customs and Taxation"),
          url: "/blog/customs-and-taxation",
        },
      ],
    },
  ];
  const images = [
    {
      image:
        "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193352651-57vy5k.png",
      alt: t.raw("Paypal"),
      url: "",
    },
    {
      image:
        "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193411597-zpvd3u.png",
      alt: t.raw("Visa"),
      url: "",
    },
    {
      image:
        "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193428501-nrwvq9.png",
      alt: t.raw("matercard"),
      url: "",
    },
    {
      image:
        "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193460528-xetyjp.png",
      alt: t.raw("DHL"),
      url: "",
    },
    {
      image:
        "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193478609-bk1g7z.png",
      alt: t.raw("Post"),
      url: "",
    },
  ];
  return (
    <footer className="hidden bg-[#111827] px-2 py-6 text-white md:px-0 md:py-12 lg:block">
      <div className="site-container">
        <div>
          <div className="mb-8 hidden grid-cols-[repeat(4,minmax(0,1fr))_240px] gap-6 md:grid lg:gap-8">
            {columns.map((column) => (
              <div key={column.title}>
                <h3 className="mb-4 text-base font-bold lg:text-lg">
                  {column.title}
                </h3>
                <ul className="space-y-2">
                  {column.links.map((link) => (
                    <li key={link.url}>
                      <Link
                        href={link.url}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="text-sm text-[#ACBCD9] hover:underline lg:text-base"
                      >
                        {link.label}
                      </Link>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
            <div>
              <h3 className="mb-4 text-base font-bold lg:text-lg">
                {t("App & Open Source")}
              </h3>
              <p className="mb-3.5 text-sm leading-normal text-[#ACBCD9]">
                {t("Shop, track parcels and get updates on your phone")}
              </p>
              {/* Swap this badge for Apple's official badge artwork when available. */}
              <div className="flex w-fit min-w-[176px] flex-col gap-2.5">
                <a
                  href="https://apps.apple.com/us/app/hiobuy/id1629807090"
                  target="_blank"
                  rel="noopener noreferrer"
                  aria-label={t("Download on the App Store")}
                  className="flex min-h-12 items-center gap-2.5 rounded-[10px] border border-[#A6A6A6] bg-black ps-3 pe-4 text-white focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white"
                >
                  <svg
                    className="size-[26px] shrink-0"
                    viewBox="0 0 24 24"
                    fill="currentColor"
                    aria-hidden="true"
                  >
                    <path d="M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701" />
                  </svg>
                  <span className="flex flex-col leading-[1.1]">
                    <span className="text-[10.5px] tracking-[0.02em]">
                      {t("Download on the")}
                    </span>
                    <span className="text-[19px] font-semibold tracking-[-0.01em]">
                      {t("App Store")}
                    </span>
                  </span>
                </a>
                <a
                  href="https://github.com/hiobuy/open-source-store"
                  target="_blank"
                  rel="noopener noreferrer"
                  aria-label={t("Open source on GitHub")}
                  className="flex min-h-12 items-center gap-2.5 rounded-[10px] border border-[#ACBCD9]/60 ps-3 pe-4 text-white transition-colors hover:bg-white/10 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white"
                >
                  <FaGithub
                    aria-hidden="true"
                    className="size-[26px] shrink-0"
                  />
                  <span className="flex flex-col leading-[1.1]">
                    <span className="text-[10.5px] tracking-[0.02em]">
                      {t("Open source on")}
                    </span>
                    <span className="text-[19px] font-semibold tracking-[-0.01em]">
                      GitHub
                    </span>
                  </span>
                </a>
              </div>
            </div>
          </div>
          <div className="mb-6 border-t border-white opacity-30" />
          <div className="flex flex-wrap items-end justify-between gap-4 text-sm">
            <div>
              <div className="flex flex-wrap items-center gap-1.5">
                {images.map((item) => (
                  <span key={item.image}>
                    <img
                      src={item.image}
                      alt={item.alt}
                      className="h-12 w-auto object-contain"
                    />
                  </span>
                ))}
              </div>
              <div className="mt-2 opacity-80">{t.raw("@2024 XXXX Limit")}</div>
            </div>
          </div>
        </div>
      </div>
    </footer>
  );
}
