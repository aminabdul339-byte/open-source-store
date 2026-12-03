import { and, count, desc, eq, inArray, or, sql } from "drizzle-orm";
import { customerShipmentFilterRules, HIOBUY_SHIPMENT_LIFECYCLE } from "../src/domain/status";
import type { Database } from "./db/client";
import { shipments } from "./db/schema";

const linked = sql`COALESCE(${shipments.hiobuyShipmentId}, '') != ''`;
const remote = sql<string>`UPPER(TRIM(COALESCE(${shipments.upstreamStatus}, '')))`;

function customerShipmentWhere(userId: string, filter: string, query: string) {
  const q = query.trim().toLowerCase();
  const statusWhere = !filter || filter === "all" ? undefined : or(
    sql`0`,
    ...customerShipmentFilterRules(filter).map((rule) => and(
      rule.remote === null
        ? sql`NOT (${linked} AND ${inArray(remote, [...HIOBUY_SHIPMENT_LIFECYCLE])})`
        : sql`(${linked} AND ${remote} = ${rule.remote})`,
      inArray(shipments.status, rule.statuses),
    )),
  );
  // instr matches literally: '%' and '_' are not wildcards.
  const searchWhere = q ? sql`instr(LOWER(${shipments.publicId} || ' ' || COALESCE(${shipments.trackingNumber}, '')), ${q}) > 0` : undefined;
  return and(eq(shipments.userId, userId), statusWhere, searchWhere);
}

/** Ids of one page of a customer's shipments, newest update first, with the filtered total. */
export async function customerShipmentPage(db: Database, userId: string, filter: string, query: string, page: number, pageSize: number) {
  const where = customerShipmentWhere(userId, filter, query);
  const [totals, rows] = await Promise.all([
    db.select({ n: count() }).from(shipments).where(where),
    db.select({ id: shipments.id }).from(shipments).where(where)
      .orderBy(desc(shipments.updatedAt), desc(shipments.id)).limit(pageSize).offset((page - 1) * pageSize),
  ]);
  return { ids: rows.map((row) => row.id), total: totals[0].n };
}
