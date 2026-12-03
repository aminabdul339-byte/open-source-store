import { and, count, eq, gte, inArray, sql } from "drizzle-orm";
import { ADMIN_SHIPMENT_FILTERS, PACKAGE_FILTERS, adminShipmentMatches, adminShipmentStatus, getPackageDisplayStatus, type CustomerShipmentStatus, type PackageState } from "../src/domain/status";
import type { Database } from "./db/client";
import { assistantKnowledge, assistantUnanswered, bankTransfers, charges, claims, packages, shipments, user, vasRequests, walletTransactions, wallets } from "./db/schema";

const day = 24 * 60 * 60 * 1000;

/**
 * Store-wide totals. The database groups rows by their stored status fields, and the shared display
 * rules run once per group, so no detail rows are loaded and no rule is repeated in SQL.
 */
export async function adminOverview(db: Database, now: number) {
  const since30 = now - 30 * day;
  const received = sql<boolean>`COALESCE(${packages.receivedAt}, 0) != 0`.mapWith(Boolean);
  const linked = sql<boolean>`COALESCE(${shipments.hiobuyShipmentId}, '') != ''`.mapWith(Boolean);
  const due = sql<number>`SUM(CASE WHEN ${charges.status} = 'DUE' THEN ${charges.amountFen} ELSE 0 END)`;
  const paid = sql<number>`SUM(CASE WHEN ${charges.status} = 'PAID' THEN ${charges.amountFen} ELSE 0 END)`;
  const toPay = db
    .select({ amount: sql<number>`COALESCE(NULLIF(${due}, 0), ${paid})`.as("amount") })
    .from(charges)
    .innerJoin(shipments, eq(shipments.id, charges.shipmentId))
    .where(eq(shipments.status, "TO_PAY"))
    .groupBy(charges.shipmentId)
    .as("to_pay");
  const [users, packageGroups, services, shipmentGroups, toPayRows, balances, transactions, openClaims, openQuestions, published, pendingTopups] = await Promise.all([
    db.select({ total: count(), recent: sql<number>`COALESCE(SUM(${gte(user.createdAt, new Date(now - 7 * day))}), 0)` }).from(user),
    db.select({ packageStatus: packages.packageStatus, conditionStatus: packages.conditionStatus, received, n: count() }).from(packages).groupBy(packages.packageStatus, packages.conditionStatus, received),
    db.select({ n: sql<number>`COUNT(DISTINCT ${vasRequests.packageId})` }).from(vasRequests).innerJoin(packages, eq(packages.id, vasRequests.packageId)).where(inArray(vasRequests.status, ["REQUESTED", "PROCESSING"])),
    db.select({ status: shipments.status, upstreamStatus: shipments.upstreamStatus, paymentStatus: shipments.hiobuyPaymentStatus, linked, n: count() }).from(shipments).groupBy(shipments.status, shipments.upstreamStatus, shipments.hiobuyPaymentStatus, linked),
    db.select({ total: sql<number>`COALESCE(SUM(${toPay.amount}), 0)` }).from(toPay),
    db.select({ total: sql<number>`COALESCE(SUM(${wallets.balanceFen}), 0)` }).from(wallets),
    db.select({ type: walletTransactions.type, total: sql<number>`SUM(${walletTransactions.amountFen})` }).from(walletTransactions)
      .where(and(inArray(walletTransactions.type, ["TOP_UP", "SHIPMENT_PAYMENT"]), gte(walletTransactions.createdAt, since30))).groupBy(walletTransactions.type),
    db.select({ n: count() }).from(claims).where(eq(claims.status, "PENDING")),
    db.select({ n: count() }).from(assistantUnanswered).where(eq(assistantUnanswered.status, "open")),
    db.select({ n: count() }).from(assistantKnowledge).where(eq(assistantKnowledge.status, "published")),
    db.select({ n: count() }).from(bankTransfers).where(eq(bankTransfers.status, "pending")),
  ]);

  const pkgs = packageGroups.map((group) => ({ ...group, key: getPackageDisplayStatus({ packageStatus: group.packageStatus } as PackageState).key }));
  const ships = shipmentGroups.map((group) => {
    const status = group.status as CustomerShipmentStatus;
    const hiobuyStatus = group.linked ? group.upstreamStatus : null;
    return { ...group, status, hiobuyStatus, view: adminShipmentStatus({ hiobuyShipmentId: group.linked ? "linked" : null, upstreamStatus: hiobuyStatus, localStatus: status }) };
  });
  const sum = <T extends { n: number }>(groups: T[], match: (group: T) => boolean = () => true) => groups.reduce((total, group) => total + (match(group) ? group.n : 0), 0);
  const transactionTotal = (type: string) => transactions.find((row) => row.type === type)?.total ?? 0;

  return {
    users: { total: users[0].total, newLast7Days: users[0].recent },
    packages: {
      total: sum(pkgs),
      byStatus: PACKAGE_FILTERS.filter((item) => item.key !== "all" && item.key !== "exception").map((item) => ({ key: item.key, label: item.label, count: sum(pkgs, (group) => group.key === item.key) })),
      inWarehouse: sum(pkgs, (group) => group.received && !["shipped", "delivered", "discarded", "archived"].includes(group.key)),
    },
    shipments: {
      total: sum(ships),
      byStatus: ADMIN_SHIPMENT_FILTERS.filter((item) => item.key !== "all").map((item) => ({ key: item.key, label: item.label, count: sum(ships, (group) => adminShipmentMatches(group.view, item.key)) })),
      toPayFen: toPayRows[0].total,
    },
    wallet: {
      balanceFen: balances[0].total,
      topUpsLast30DaysFen: transactionTotal("TOP_UP"),
      paymentsLast30DaysFen: -transactionTotal("SHIPMENT_PAYMENT"),
    },
    queues: {
      toReceive: sum(pkgs, (group) => group.key === "pending"),
      servicesOpen: services[0].n,
      waitingOnCustomer: sum(pkgs, (group) => group.conditionStatus === "EXCEPTION"),
      toPack: sum(ships, (group) => group.view.key === "pending" || group.view.key === "local"),
      toDispatch: sum(ships, (group) => group.view.key === "wait_ship"),
      inTransit: sum(ships, (group) => group.view.key === "shipped"),
      unclaimed: openClaims[0].n,
      unansweredQuestions: openQuestions[0].n,
      publishedAnswers: published[0].n,
      pendingTopups: pendingTopups[0].n,
      hiobuyPaymentsPending: sum(ships, (item) => item.linked && item.hiobuyStatus === "WAIT_PAYMENT" && item.paymentStatus !== "PAID" && (item.status === "READY_TO_SHIP" || item.status === "SHIPPED" || item.status === "IN_TRANSIT" || item.status === "DELIVERED")),
    },
  };
}
