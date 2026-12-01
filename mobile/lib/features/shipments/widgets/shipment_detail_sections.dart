import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/currency/exchange_rates.dart';
import '../../../core/currency/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/scale.dart';
import '../../../shared/widgets/tracking_timeline_event.dart';
import '../../forwarding/widgets/forwarding_photo.dart';
import '../../purchase_orders/widgets/order_actions.dart';
import '../data/shipment_format.dart';
import '../data/shipment_models.dart';
import 'parcel_widgets.dart';
import 'shipment_icons.dart';
import 'shipment_pay_widgets.dart';

const _sectionRadius = 12.0;

class _Section extends StatelessWidget {
  const _Section({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(_sectionRadius),
    ),
    child: child,
  );
}

TextStyle _label() =>
    TextStyle(fontSize: 13.sp, color: AppColors.textSecondary);
TextStyle _value() => TextStyle(fontSize: 13.sp, color: AppColors.text);

Widget _copyButton(WidgetRef ref, String text, String label) => Semantics(
  button: true,
  label: label,
  excludeSemantics: true,
  onTap: () => copyOrderText(ref, text),
  child: GestureDetector(
    onTap: () => copyOrderText(ref, text),
    behavior: HitTestBehavior.opaque,
    child: SizedBox(
      width: 28,
      height: 28,
      child: Center(
        child: SvgPicture.string(copyMutedSvg, width: 16.w, height: 16.w),
      ),
    ),
  ),
);

/// Canvas "logistics tracking + address".
class ShipmentTrackingSection extends ConsumerStatefulWidget {
  const ShipmentTrackingSection({
    super.key,
    required this.shipment,
    required this.events,
    required this.eventsLoading,
  });

  final ShipmentDetailView shipment;
  final List<TrackingEvent> events;
  final bool eventsLoading;

  @override
  ConsumerState<ShipmentTrackingSection> createState() =>
      _ShipmentTrackingSectionState();
}

class _ShipmentTrackingSectionState
    extends ConsumerState<ShipmentTrackingSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final shipment = widget.shipment;
    final tracking = shipment.trackingNumber ?? '';
    final events = widget.events;
    final shown = _expanded ? events : events.take(1).toList();
    final destination = shipment.destination;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10.w,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.w,
            children: [
              Text('International tracking no:'.tr(), style: _label()),
              Text(
                tracking.isEmpty ? '—' : tracking,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
              if (tracking.isNotEmpty)
                _copyButton(ref, tracking, 'Copy tracking number'.tr()),
            ],
          ),
          if (tracking.isNotEmpty && widget.eventsLoading)
            Text(
              'Loading…'.tr(),
              style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
            )
          else if (events.isNotEmpty)
            _Timeline(
              events: shown,
              locale: locale,
              showLine: shown.length > 1,
              toggle: events.length > 1
                  ? _TimelineToggle(
                      expanded: _expanded,
                      onTap: () => setState(() => _expanded = !_expanded),
                    )
                  : null,
            ),
          const Divider(height: 1, thickness: 1, color: AppColors.divider),
          if (destination != null) _DestinationBox(destination: destination),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.events,
    required this.locale,
    required this.showLine,
    required this.toggle,
  });

  final List<TrackingEvent> events;
  final String locale;
  final bool showLine;
  final Widget? toggle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4),
    child: Stack(
      children: [
        if (showLine)
          PositionedDirectional(
            start: TrackingTimelineEvent.connectorStart,
            top: 8,
            bottom: 8,
            child: Container(width: 2, color: AppColors.divider),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < events.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == events.length - 1 && toggle == null ? 0 : 24.w,
                ),
                child: _TimelineEvent(
                  event: events[i],
                  latest: i == 0,
                  locale: locale,
                ),
              ),
            ?toggle,
          ],
        ),
      ],
    ),
  );
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.event,
    required this.latest,
    required this.locale,
  });

  final TrackingEvent event;
  final bool latest;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final text = [
      event.title,
      event.location,
    ].where((part) => part.isNotEmpty).join(' · ');
    return TrackingTimelineEvent(
      latest: latest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: latest ? FontWeight.w500 : FontWeight.w400,
              color: latest ? AppColors.primary : AppColors.muted,
            ),
          ),
          Text(
            formatTrackingTime(event.at, locale),
            style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _TimelineToggle extends StatelessWidget {
  const _TimelineToggle({required this.expanded, required this.onTap});

  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: expanded,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsetsDirectional.only(start: 28.w, top: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4.w,
          children: [
            Flexible(
              child: Text(
                expanded ? 'Fold up'.tr() : 'View more logistics details'.tr(),
                style: TextStyle(fontSize: 13.sp, color: AppColors.muted),
              ),
            ),
            RotatedBox(
              quarterTurns: expanded ? 2 : 0,
              child: SvgPicture.string(
                chevronDownSvg('#6B7078'),
                width: 16.w,
                height: 16.w,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DestinationBox extends StatelessWidget {
  const _DestinationBox({required this.destination});

  final ShipmentDestination destination;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.w),
    decoration: BoxDecoration(
      color: const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12.w,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: SvgPicture.string(pinRedSvg, width: 20.w, height: 20.w),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8.w,
                children: [
                  Text(
                    destination.name.isEmpty ? '—' : destination.name,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  if (destination.phone.isNotEmpty)
                    Text(
                      '+${destination.phone}',
                      textDirection: TextDirection.ltr,
                      style: _label(),
                    ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in destination.lines)
                    Text(
                      line,
                      style: TextStyle(
                        fontSize: 13.sp,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Canvas "packages in this shipment": per parcel its number, goods, weight,
/// dimension, attributes and QC photos.
class ShipmentParcelsSection extends ConsumerWidget {
  const ShipmentParcelsSection({super.key, required this.parcels});

  final List<ShipmentDetailParcel> parcels;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Section(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16.w,
      children: [
        for (var i = 0; i < parcels.length; i++)
          Container(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 16.w),
            decoration: BoxDecoration(
              border: i == 0
                  ? null
                  : const Border(
                      top: BorderSide(color: AppColors.borderHairline),
                    ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12.w,
              children: [
                ParcelNumber(
                  number: parcels[i].number,
                  fontSize: 13,
                  weight: FontWeight.w600,
                  iconSize: 13,
                ),
                ParcelGoodsList(
                  goods: parcels[i].goods,
                  emptyLabel: 'Transfer parcel'.tr(),
                  imageSize: 64,
                  gap: 8,
                  nameSize: 13,
                  showSpec: true,
                ),
                ParcelFactsRow(
                  weight: formatParcelWeight(parcels[i].weightGrams),
                  dimension: formatDimensionCm(
                    parcels[i].lengthMm,
                    parcels[i].widthMm,
                    parcels[i].heightMm,
                  ),
                  valueSize: 13,
                  columnGap: 16,
                ),
                ParcelAttributes(
                  attributes: parcels[i].attributes,
                  filled: true,
                ),
                if (parcels[i].photoUrls.isNotEmpty)
                  _QcPhotos(urls: parcels[i].photoUrls),
              ],
            ),
          ),
      ],
    ),
  );
}

class _QcPhotos extends ConsumerWidget {
  const _QcPhotos({required this.urls});

  final List<String> urls;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    width: double.infinity,
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      spacing: 8.w,
      children: [
        Text(
          'Standard QC'.tr(),
          style: TextStyle(fontSize: 11.5.sp, color: AppColors.muted),
        ),
        Expanded(
          child: SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: urls.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (context, index) => ForwardingPhoto(
                url: urls[index],
                side: 40,
                onTap: () => previewForwardingPhotos(context, ref, urls, index),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Canvas "shipment summary".
class ShipmentSummarySection extends ConsumerStatefulWidget {
  const ShipmentSummarySection({super.key, required this.shipment});

  final ShipmentDetailView shipment;

  @override
  ConsumerState<ShipmentSummarySection> createState() =>
      _ShipmentSummarySectionState();
}

class _ShipmentSummarySectionState
    extends ConsumerState<ShipmentSummarySection> {
  bool _boxesOpen = false;

  @override
  Widget build(BuildContext context) {
    final shipment = widget.shipment;
    final boxes = shipment.boxes;
    Widget row(String label, Widget value) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8.w,
      children: [
        Text(label, style: _label()),
        Flexible(child: value),
      ],
    );
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12.w,
        children: [
          row(
            'Parcel NO:'.tr(),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8.w,
              children: [
                Flexible(child: Text(shipment.number, style: _value())),
                _copyButton(ref, shipment.number, 'Copy parcel number'.tr()),
              ],
            ),
          ),
          row(
            'Create time:'.tr(),
            Text(formatShipmentTime(shipment.createdAt), style: _value()),
          ),
          row(
            'Shipping method:'.tr(),
            Text(
              shipment.methodName ?? '—',
              textAlign: TextAlign.end,
              style: _value(),
            ),
          ),
          row(
            'weight:'.tr(),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4.w,
              children: [
                Text(
                  formatShipmentWeight(shipment.weightGrams),
                  style: _value(),
                ),
                if (boxes.isNotEmpty)
                  Semantics(
                    button: true,
                    expanded: _boxesOpen,
                    label: _boxesOpen
                        ? 'Collapse box list'.tr()
                        : 'Expand box list'.tr(),
                    excludeSemantics: true,
                    onTap: () => setState(() => _boxesOpen = !_boxesOpen),
                    child: GestureDetector(
                      onTap: () => setState(() => _boxesOpen = !_boxesOpen),
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: Center(
                          child: RotatedBox(
                            quarterTurns: _boxesOpen ? 2 : 0,
                            child: SvgPicture.string(
                              chevronDownSvg('#6B7078'),
                              width: 16.w,
                              height: 16.w,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (boxes.isNotEmpty && _boxesOpen)
            Container(
              padding: EdgeInsetsDirectional.only(start: 8.w),
              decoration: const BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: Color(0xFFF3F4F6), width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16.w,
                children: [
                  for (final box in boxes)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          '${box.code.isEmpty ? '—' : box.code}:',
                          style: _value(),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'weight:'.tr()),
                              TextSpan(
                                text:
                                    ' ${formatShipmentWeight(box.weightGrams)}',
                              ),
                            ],
                          ),
                          style: _value(),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: 'dimension:'.tr()),
                              TextSpan(
                                text:
                                    ' ${formatDimensionCm(box.lengthMm, box.widthMm, box.heightMm, missing: '-')}',
                              ),
                            ],
                          ),
                          style: _value(),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if (boxes.isEmpty)
            row(
              'Dimensional:'.tr(),
              Text(
                formatDimensionCm(
                  shipment.lengthMm,
                  shipment.widthMm,
                  shipment.heightMm,
                  missing: '-',
                ),
                textAlign: TextAlign.end,
                style: _value(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Canvas "payment": only for a shipment that is waiting for payment.
class ShipmentPaymentSection extends ConsumerStatefulWidget {
  const ShipmentPaymentSection({
    super.key,
    required this.shipment,
    required this.onPay,
    required this.paying,
  });

  final ShipmentDetailView shipment;
  final VoidCallback? onPay;
  final bool paying;

  @override
  ConsumerState<ShipmentPaymentSection> createState() =>
      _ShipmentPaymentSectionState();
}

class _ShipmentPaymentSectionState
    extends ConsumerState<ShipmentPaymentSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final shipment = widget.shipment;
    final onPay = widget.paying ? null : widget.onPay;
    final CurrencyRate? rate = ref.watch(displayCurrencyProvider);
    final currency = shipment.currency;
    final total = currency == null || currency.isEmpty
        ? formatMinor(shipment.totalFen)
        : shipmentAmountLabel(shipment.totalFen, currency, rate);
    Widget row(String label, String value) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: _label()),
        Text(value, style: _value()),
      ],
    );
    return _Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12.w,
        children: [
          row('Payment time:'.tr(), '—'),
          row('Payment Method:'.tr(), '—'),
          Semantics(
            button: true,
            expanded: _open,
            child: GestureDetector(
              onTap: () => setState(() => _open = !_open),
              behavior: HitTestBehavior.opaque,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Freight:'.tr(), style: _label()),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8.w,
                      children: [
                        Flexible(
                          child: Text(
                            total,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        RotatedBox(
                          quarterTurns: _open ? 0 : 2,
                          child: SvgPicture.string(
                            chevronUpSvg('#CF0C02'),
                            width: 16.w,
                            height: 16.w,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: EdgeInsetsDirectional.only(start: 8.w),
              child: Column(
                spacing: 4,
                children: [
                  row('Freight:'.tr(), '—'),
                  row('Value-added services:'.tr(), '—'),
                ],
              ),
            ),
          Container(
            padding: EdgeInsets.only(top: 12.w),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Semantics(
                button: true,
                enabled: onPay != null,
                label: 'Pay'.tr(),
                excludeSemantics: true,
                onTap: onPay,
                child: Material(
                  color: onPay == null
                      ? AppColors.primaryDisabled
                      : AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onPay,
                    child: Container(
                      height: 40,
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      alignment: Alignment.center,
                      child: widget.paying
                          ? SizedBox.square(
                              dimension: 18.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : Text(
                              'Pay'.tr(),
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w500,
                                color: AppColors.onPrimary,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
