import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants.dart';
import '../../../../model/app_user.dart';
import '../../../../model/payment_method.dart' as backend_method;
import '../../../../model/station.dart' as backend_station;
import '../../../../services/cart.dart' as backend_cart;
import '../../../../services/cloudinary_service.dart';
import '../../../../services/order_service.dart';
import '../../../../services/payment_method_service.dart';
import '../../../../theme/app_colors.dart';
import '../../domain/customer_models.dart';
import '../widgets/customer_widgets.dart';
import 'checkout_price_row.dart';
import 'customer_address_screen.dart';
import 'customer_payment_method_screen.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.cart,
    required this.onOrderPlaced,
    this.user,
    this.station,
  });

  final Map<WaterProduct, int> cart;
  final ValueChanged<CustomerOrder> onOrderPlaced;
  final AppUser? user;
  final backend_station.Station? station;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  late String _address;
  bool _pickup = false; // store pickup instead of home delivery
  String _paymentMethod = 'Cash on delivery';
  backend_method.PaymentMethod? _backendPaymentMethod;
  final _referenceController = TextEditingController();
  String? _receiptPath;
  bool _isSubmitting = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _address = widget.user?.address ?? '';
  }

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  double get _deliveryFee => _pickup ? 0 : (widget.station?.deliveryFee ?? 0);
  double get _subtotal => widget.cart.entries.fold(
    0,
    (total, entry) => total + entry.key.price * entry.value,
  );

  String get _itemSummary => widget.cart.entries
      .map((entry) => '${entry.value} × ${entry.key.name}')
      .join(' · ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CustomerHeader(
              title: 'Checkout',
              subtitle: 'Review your order details',
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
                children: [
                  const SectionHeading(title: 'How do you want it?'),
                  const SizedBox(height: 10),
                  CustomerCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _CheckoutChoice(
                          icon: LucideIcons.house,
                          title: 'Home delivery',
                          subtitle: 'A rider brings it to your address',
                          selected: !_pickup,
                          onTap: () => setState(() => _pickup = false),
                        ),
                        const Divider(height: 1, indent: 58),
                        _CheckoutChoice(
                          icon: LucideIcons.store,
                          title: 'Store pickup',
                          subtitle: 'Pick it up at the station — no delivery fee',
                          selected: _pickup,
                          onTap: () => setState(() => _pickup = true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_pickup) ...[
                    const SectionHeading(title: 'Pickup at'),
                    const SizedBox(height: 10),
                    CustomerCard(
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.store,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.station?.name ?? 'Your station',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  widget.station?.address ?? '',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                  SectionHeading(
                    title: 'Delivery address',
                    actionLabel: 'Edit',
                    onAction: _editAddress,
                  ),
                  const SizedBox(height: 10),
                  CustomerCard(
                    onTap: _editAddress,
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.mapPin,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _address,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const Icon(
                          LucideIcons.chevronRight,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  ],
                  const SizedBox(height: 22),
                  const SectionHeading(title: 'Payment method'),
                  const SizedBox(height: 10),
                  CustomerCard(
                    onTap: _choosePayment,
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.wallet,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pay with',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _paymentMethod,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          LucideIcons.chevronRight,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  const SectionHeading(title: 'Order summary'),
                  const SizedBox(height: 10),
                  CustomerCard(
                    child: Column(
                      children: [
                        ...widget.cart.entries.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${entry.value} × ${entry.key.name}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatPeso(entry.key.price * entry.value),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 18),
                        CheckoutPriceRow(label: 'Subtotal', amount: _subtotal),
                        const SizedBox(height: 8),
                        CheckoutPriceRow(label: 'Delivery fee', amount: _deliveryFee),
                        const SizedBox(height: 12),
                        CheckoutPriceRow(
                          label: 'Total',
                          amount: _subtotal + _deliveryFee,
                          isTotal: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_backendPaymentMethod?.kind == PaymentKind.online) ...[
                    TextField(
                      controller: _referenceController,
                      decoration: const InputDecoration(
                        labelText: 'Payment reference number',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _pickReceipt,
                      icon: const Icon(LucideIcons.upload),
                      label: Text(
                        _receiptPath == null
                            ? 'Attach payment receipt'
                            : 'Receipt selected',
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_formError != null) ...[
                    Text(
                      _formError!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                    const SizedBox(height: 8),
                  ],
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _placeOrder,
                    child: Text(
                      _isSubmitting
                          ? 'Placing order…'
                          : 'Place order · ${formatPeso(_subtotal + _deliveryFee)}',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editAddress() async {
    final address = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => DeliveryAddressScreen(initialAddress: _address),
      ),
    );
    if (address != null && mounted) setState(() => _address = address);
  }

  Future<void> _choosePayment() async {
    if (widget.user == null || widget.station == null) {
      setState(
        () => _formError =
            'Sign in and select a station before choosing a payment method.',
      );
      return;
    }

    if (widget.user != null && widget.station != null) {
      try {
        final methods = await PaymentMethodService(
          stationId: widget.station!.id,
        ).watchActive().first;
        if (!mounted) return;
        if (methods.isEmpty) {
          setState(
            () => _formError =
                'This station has not configured a payment method yet.',
          );
          return;
        }
        final selection = await Navigator.of(context).push<Object?>(
          MaterialPageRoute<Object?>(
            builder: (_) => PaymentMethodScreen(
              initialMethod: _paymentMethod,
              paymentMethods: methods,
            ),
          ),
        );
        if (!mounted) return;
        if (selection is backend_method.PaymentMethod) {
          setState(() {
            _backendPaymentMethod = selection;
            _paymentMethod = selection.name;
            _formError = null;
          });
        }
        return;
      } on FirebaseException {
        if (!mounted) return;
        setState(
          () => _formError = 'Could not load this station’s payment methods. Please try again.',
        );
        return;
      }
    }

  }

  Future<void> _pickReceipt() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    setState(() {
      _receiptPath = file.path;
      _formError = null;
    });
  }

  Future<void> _placeOrder() async {
    if (_isSubmitting) return;
    final user = widget.user;
    final station = widget.station;
    if (Firebase.apps.isNotEmpty && user != null && station == null) {
      setState(
        () => _formError = 'The selected station is unavailable. Please remove these items and choose an active station.',
      );
      return;
    }
    if (user != null && station != null && Firebase.apps.isNotEmpty) {
      final method = _backendPaymentMethod;
      if (method == null) {
        setState(
          () =>
              _formError = 'Choose a payment method configured by the station.',
        );
        return;
      }
      if ((!_pickup && _address.trim().isEmpty) ||
          (user.phone?.trim().isEmpty ?? true)) {
        setState(
          () => _formError = _pickup
              ? 'Add a valid phone number to your profile.'
              : 'Add a valid phone number and delivery address to your profile.',
        );
        return;
      }
      if (method.kind == PaymentKind.online &&
          (_referenceController.text.trim().isEmpty || _receiptPath == null)) {
        setState(
          () => _formError =
              'Enter your payment reference and attach the receipt.',
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
        _formError = null;
      });
      var receiptUrl = '';
      if (method.kind == PaymentKind.online) {
        final cloudinary = CloudinaryService();
        final uploaded = await cloudinary.uploadImage(
          _receiptPath!,
          folder: 'order_receipts',
        );
        if (!mounted) return;
        if (uploaded == null) {
          setState(() {
            _isSubmitting = false;
            _formError = cloudinary.errorMessage;
          });
          return;
        }
        receiptUrl = uploaded;
      }

      final orderService = OrderService();
      final orderId = await orderService.placeOrderWithId(
        station: station,
        user: user,
        items: widget.cart.entries
            .map(
              (entry) =>
                  backend_cart.CartItem(entry.key.toBackend(), entry.value),
            )
            .toList(),
        phone: user.phone!.trim(),
        address: _pickup ? station.address : _address.trim(),
        landmark: _pickup ? '' : (user.landmark ?? ''),
        pickup: _pickup,
        note: '',
        method: method,
        referenceNo: method.kind == PaymentKind.online
            ? _referenceController.text.trim()
            : '',
        receiptUrl: receiptUrl,
      );
      if (!mounted) return;
      if (orderId == null) {
        setState(() {
          _isSubmitting = false;
          _formError =
              orderService.errorMessage ?? 'Could not place your order.';
        });
        return;
      }

      final order = CustomerOrder(
        id: orderId,
        stationId: station.id,
        stationName: station.name,
        number:
            '#H2G-${orderId.substring(0, orderId.length < 6 ? orderId.length : 6).toUpperCase()}',
        createdAt: 'Just now',
        total: _subtotal + _deliveryFee,
        status: 'Pending',
        isPickup: _pickup,
        address: _pickup ? station.address : _address.trim(),
        itemSummary: _itemSummary,
      );
      widget.onOrderPlaced(order);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => OrderConfirmationScreen(order: order),
        ),
      );
      return;
    }

    setState(
      () => _formError =
          'A live customer account and active station are required to place an order.',
    );
  }
}

class _CheckoutChoice extends StatelessWidget {
  const _CheckoutChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
      trailing: Icon(
        selected ? LucideIcons.circleCheck : LucideIcons.circle,
        color: selected ? AppColors.primary : AppColors.textSecondary,
      ),
    );
  }
}
