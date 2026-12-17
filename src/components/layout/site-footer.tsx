import Link from "next/link";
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
        { label: t.raw("Returns and Refunds"), url: "/blog/returns-and-refunds" },
      ],
    },
    {
      title: t.raw("Payment"),
      links: [
        { label: t.raw("Top up"), url: "/blog/topup" },
        { label: t.raw("International Credit Card"), url: "/blog/international-credit-card" },
      ],
    },
    {
      title: t.raw("Delivery"),
      links: [
        { label: t.raw("Charges"), url: "/blog/charges" },
        { label: t.raw("Packaging"), url: "/blog/packaging" },
        { label: t.raw("Customs and Taxation"), url: "/blog/customs-and-taxation" },
      ],
    },
  ];
  const paymentImages = [
    { image: "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193352651-57vy5k.png", alt: t.raw("Paypal") },
    { image: "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193411597-zpvd3u.png", alt: t.raw("Visa") },
    { image: "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193428501-nrwvq9.png", alt: t.raw("matercard") },
    { image: "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193460528-xetyjp.png", alt: t.raw("DHL") },
    { image: "https://api-dev.hiobuy.net/uploads/c321a72a-dcb3-446a-a327-0f307dcf96e3/1782193478609-bk1g7z.png", alt: t.raw("Post") },
  ];

  return (
    <footer className="hidden border-t border-[#29263D] bg-[#0B0A12] px-2 py-6 text-white md:px-0 md:py-12 lg:block">
      <div className="site-container">
        <div className="mb-8 grid grid-cols-2 gap-6 md:grid-cols-[repeat(4,minmax(0,1fr))_240px] lg:gap-8">
          {columns.map((column) => (
            <div key={column.title}>
              <h3 className="mb-4 text-base font-bold text-[#F4F1FC] lg:text-lg">{column.title}</h3>
              <ul className="space-y-2">
                {column.links.map((link) => (
                  <li key={link.url}>
                    <Link href={link.url} className="text-sm text-[#AAA4BD] transition-colors hover:text-[#C4B5FD] hover:underline lg:text-base">
                      {link.label}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
          <div>
            <h3 className="mb-4 text-base font-bold tracking-[0.16em] text-[#F4F1FC] lg:text-lg">AVENLO</h3>
            <p className="max-w-[230px] text-sm leading-relaxed text-[#AAA4BD]">
              A considered way to shop across borders. Discover, purchase and bring your orders together in one place.
            </p>
            <div className="mt-4 h-px w-12 bg-[#8B5CF6]" />
          </div>
        </div>
        <div className="border-t border-[#302B49] pt-5">
          <div className="flex flex-wrap items-end justify-between gap-4 text-sm">
            <div className="flex flex-wrap items-center gap-2">
              {paymentImages.map((item) => (
                <span key={item.image}>
                  <img src={item.image} alt={item.alt} className="h-10 w-auto object-contain" />
                </span>
              ))}
            </div>
            <div className="text-xs text-[#77718F]">© {new Date().getFullYear()} AVENLO. All rights reserved.</div>
          </div>
        </div>
      </div>
    </footer>
  );
}
